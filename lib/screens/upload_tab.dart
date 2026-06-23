import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/recognition_result.dart';
import '../services/recognition_service.dart';
import '../widgets/result_card.dart';

class UploadTab extends StatefulWidget {
  final Color primary;
  final Color primaryDark;
  final Color bgColor;
  final Color cardBg;
  final Color textMain;
  final Color textSub;

  const UploadTab({
    super.key,
    required this.primary,
    required this.primaryDark,
    required this.bgColor,
    required this.cardBg,
    required this.textMain,
    required this.textSub,
  });

  @override
  State<UploadTab> createState() => _UploadTabState();
}

class _UploadTabState extends State<UploadTab>
    with AutomaticKeepAliveClientMixin {
  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  bool _isLoading = false;
  RecognitionResult? _result;
  String? _errorMessage;
  final ImagePicker _picker = ImagePicker();

  @override
  bool get wantKeepAlive => true;

  Future<void> _pickImage() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
        maxWidth: 1280,
        maxHeight: 1280,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageName = picked.name;
        _result = null;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() => _errorMessage = 'ไม่สามารถเลือกรูปภาพได้');
    }
  }

  Future<void> _runRecognition() async {
    final imageBytes = _selectedImageBytes;
    if (imageBytes == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _result = null;
    });
    try {
      final result = await RecognitionService.recognizeFromBytes(
        imageBytes,
        _selectedImageName ?? 'upload.jpg',
      );
      setState(() {
        _result = result;
        _isLoading = false;
      });
    } on RecognitionException catch (e) {
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Drop zone ────────────────────────────────────────────────────
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              height: _selectedImageBytes == null ? 160 : 260,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _selectedImageBytes != null
                      ? widget.primary.withValues(alpha: 0.4)
                      : const Color(0xFFDDBBBB),
                  width: 1.5,
                  // dashed feel via a simple solid + subtle bg
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: _selectedImageBytes == null
                  ? _buildEmptyPicker()
                  : _buildFramedImage(),
            ),
          ),

          // ── Error ────────────────────────────────────────────────────────
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            _buildError(),
          ],

          // ── Analyze button ───────────────────────────────────────────────
          if (_selectedImageBytes != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _runRecognition,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.search_rounded, size: 20),
                label: Text(
                  _isLoading ? 'กำลังตรวจสอบ...' : 'ตรวจสอบ',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: widget.primary.withValues(
                    alpha: 0.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 2,
                  shadowColor: widget.primary.withValues(alpha: 0.4),
                ),
              ),
            ),
          ],

          // ── Result ───────────────────────────────────────────────────────
          if (_result != null) ...[
            const SizedBox(height: 14),
            ResultCard(
              result: _result!,
              onDismiss: () => setState(() => _result = null),
              primary: widget.primary,
              primaryDark: widget.primaryDark,
              textMain: widget.textMain,
              textSub: widget.textSub,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyPicker() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.image_rounded,
          size: 48,
          color: widget.primary.withValues(alpha: 0.4),
        ),
        const SizedBox(height: 10),
        Text(
          'คลิกเพื่อเลือกภาพ',
          style: TextStyle(
            color: widget.textMain,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'หรือ ลากไฟล์มาวางที่นี่',
          style: TextStyle(color: widget.textSub, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          'รองรับไฟล์ JPG, PNG (ไม่เกิน 10MB)',
          style: TextStyle(
            color: widget.textSub.withValues(alpha: 0.6),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildFramedImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(
            _selectedImageBytes!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
          Positioned(
            left: 12,
            top: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.48),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'ภาพที่เลือก',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          Positioned(
            right: 10,
            top: 10,
            child: GestureDetector(
              onTap: () => setState(() {
                _selectedImageBytes = null;
                _selectedImageName = null;
                _result = null;
                _errorMessage = null;
              }),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.delete_rounded,
                  color: widget.primary,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: widget.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: widget.primary, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(color: widget.primary, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
