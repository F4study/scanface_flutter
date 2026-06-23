import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../models/recognition_result.dart';
import '../services/recognition_service.dart';
import '../widgets/result_card.dart';

class CameraTab extends StatefulWidget {
  final List<CameraDescription> cameras;
  final Color primary;
  final Color primaryDark;
  final Color bgColor;
  final Color textMain;
  final Color textSub;

  const CameraTab({
    super.key,
    required this.cameras,
    required this.primary,
    required this.primaryDark,
    required this.bgColor,
    required this.textMain,
    required this.textSub,
  });

  @override
  State<CameraTab> createState() => _CameraTabState();
}

class _CameraTabState extends State<CameraTab>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  CameraController? _controller;
  int _currentCameraIndex = 0;
  bool _isInitializing = false;
  bool _isTakingPhoto = false;
  bool _isLoading = false;
  bool _flashOn = false;

  Uint8List? _capturedBytes;
  RecognitionResult? _result;
  String? _errorMessage;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.cameras.isNotEmpty) _initCamera(0);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      c.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera(_currentCameraIndex);
    }
  }

  Future<void> _initCamera(int idx) async {
    if (widget.cameras.isEmpty) return;
    setState(() => _isInitializing = true);
    await _controller?.dispose();

    final ctrl = CameraController(
      widget.cameras[idx],
      ResolutionPreset.high,
      enableAudio: false,
    );

    try {
      await ctrl.initialize();
      if (!mounted) return;
      setState(() {
        _controller = ctrl;
        _isInitializing = false;
        _capturedBytes = null;
        _result = null;
        _errorMessage = null;
        _flashOn = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'ไม่สามารถเข้าถึงกล้องได้';
      });
    }
  }

  Future<void> _flipCamera() async {
    if (widget.cameras.length < 2) return;
    _currentCameraIndex = (_currentCameraIndex + 1) % widget.cameras.length;
    await _initCamera(_currentCameraIndex);
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    final nextFlashState = !_flashOn;
    setState(() => _flashOn = nextFlashState);

    try {
      await controller.setFlashMode(
        nextFlashState ? FlashMode.torch : FlashMode.off,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _flashOn = false;
        _errorMessage = 'อุปกรณ์นี้ไม่รองรับแฟลช';
      });
    }
  }

  Future<void> _takePicture() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isTakingPhoto) {
      return;
    }

    setState(() {
      _isTakingPhoto = true;
      _result = null;
      _errorMessage = null;
    });

    try {
      final XFile file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _capturedBytes = bytes;
        _isTakingPhoto = false;
      });
      await _runRecognition();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isTakingPhoto = false;
        _errorMessage = 'ถ่ายรูปไม่สำเร็จ';
      });
    }
  }

  Future<void> _runRecognition() async {
    if (_capturedBytes == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await RecognitionService.recognizeFromBytes(
        _capturedBytes!,
        'cam_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _isLoading = false;
      });
    } on RecognitionException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'วิเคราะห์รูปภาพไม่สำเร็จ';
        _isLoading = false;
      });
    }
  }

  void _retake() {
    setState(() {
      _capturedBytes = null;
      _result = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (widget.cameras.isEmpty) {
      return Center(
        child: Text(
          'ไม่พบกล้องบนอุปกรณ์',
          style: TextStyle(color: widget.textSub),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final bottomInset = MediaQuery.of(context).padding.bottom;
        final controlsBottom = 16.0 + bottomInset;
        final resultBottom =
            (_capturedBytes != null ? 86.0 : 98.0) + bottomInset;

        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildViewport(),
              if (_errorMessage != null)
                Positioned(
                  left: 16,
                  right: 16,
                  top: 12,
                  child: _buildErrorBanner(),
                ),
              if (_result != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: resultBottom,
                  child: ResultCard(
                    result: _result!,
                    onDismiss: () => setState(() => _result = null),
                    primary: widget.primary,
                    primaryDark: widget.primaryDark,
                    textMain: widget.textMain,
                    textSub: widget.textSub,
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: controlsBottom,
                child: _buildControls(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildViewport() {
    return DecoratedBox(
      decoration: const BoxDecoration(color: Colors.black),
      child: _buildViewportContent(),
    );
  }

  Widget _buildViewportContent() {
    if (_capturedBytes != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(
            _capturedBytes!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
          if (_isLoading)
            Container(
              color: Colors.black45,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: widget.primary,
                      strokeWidth: 2.5,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'กำลังวิเคราะห์...',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    if (_isInitializing || _controller == null) {
      return Container(
        color: const Color(0xFF1A0A0A),
        child: Center(
          child: CircularProgressIndicator(
            color: widget.primary,
            strokeWidth: 2,
          ),
        ),
      );
    }

    if (!_controller!.value.isInitialized) {
      return const ColoredBox(color: Colors.black);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        _buildCameraPreview(),
        Positioned(
          top: 20,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _currentCameraIndex == 0 ? 'กล้องหลัง' : 'กล้องหน้า',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCameraPreview() {
    final controller = _controller;
    final previewSize = controller?.value.previewSize;

    if (controller == null || previewSize == null) {
      return const ColoredBox(color: Colors.black);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isPortrait =
            MediaQuery.of(context).orientation == Orientation.portrait;
        final previewWidth = isPortrait
            ? previewSize.height
            : previewSize.width;
        final previewHeight = isPortrait
            ? previewSize.width
            : previewSize.height;

        return FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: previewWidth,
            height: previewHeight,
            child: CameraPreview(controller),
          ),
        );
      },
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: widget.primary.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: widget.primary, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(color: widget.primary, fontSize: 13),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    if (_capturedBytes != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _retake,
            icon: const Icon(Icons.replay_rounded, size: 18),
            label: const Text(
              'ถ่ายใหม่',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: widget.primary,
              side: BorderSide(color: widget.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _squareControlButton(
            icon: _flashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
            color: _flashOn
                ? const Color(0xFFFFD54F)
                : Colors.grey.withValues(alpha: 0.7),
            borderColor: (_flashOn ? const Color(0xFFFFD54F) : Colors.grey)
                .withValues(alpha: 0.4),
            onTap: _toggleFlash,
          ),
          const SizedBox(width: 20),
          GestureDetector(
            onTap: _isTakingPhoto ? null : _takePicture,
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: widget.primary, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: widget.primary.withValues(alpha: 0.3),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: _isTakingPhoto
                  ? Padding(
                      padding: const EdgeInsets.all(17),
                      child: CircularProgressIndicator(
                        color: widget.primary,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Center(
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.primary,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 20),
          _squareControlButton(
            icon: Icons.flip_camera_ios_rounded,
            color: widget.cameras.length >= 2
                ? widget.primary
                : widget.primary.withValues(alpha: 0.3),
            borderColor: widget.primary.withValues(alpha: 0.2),
            onTap: widget.cameras.length >= 2 ? _flipCamera : null,
          ),
        ],
      ),
    );
  }

  Widget _squareControlButton({
    required IconData icon,
    required Color color,
    required Color borderColor,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }
}
