import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'upload_tab.dart';
import 'camera_tab.dart';

class HomeScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const HomeScreen({super.key, required this.cameras});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentIndex = 0;

  // ─── Navy blue palette ──────────────────────────────────────────────────
  static const Color bgColor = Color(0xFFF5F7FB); // ฟ้าอ่อน
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color primary = Color(0xFF1A3A52); // กรมท่า
  static const Color primaryDark = Color(0xFF0F1F2E); // กรมท่าเข้ม
  static const Color textMain = Color(0xFF1A1A1A);
  static const Color textSub = Color(0xFF5A6B7D);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index != _currentIndex) {
        setState(() => _currentIndex = _tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────────────────
            _buildHeader(),
            // ── Tab Bar ─────────────────────────────────────────────────────
            _buildTabBar(),
            const SizedBox(height: 6),
            // ── Content ─────────────────────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  UploadTab(
                    primary: primary,
                    primaryDark: primaryDark,
                    bgColor: bgColor,
                    cardBg: cardBg,
                    textMain: textMain,
                    textSub: textSub,
                  ),
                  CameraTab(
                    cameras: widget.cameras,
                    primary: primary,
                    primaryDark: primaryDark,
                    bgColor: bgColor,
                    textMain: textMain,
                    textSub: textSub,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [primary, primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.face_retouching_natural_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'FaceID Verify',
                style: TextStyle(
                  color: textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
              Text(
                'ระบบตรวจจับอัตลักษณ์บุคคล',
                style: TextStyle(color: textSub, fontSize: 10),
              ),
            ],
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F0F8),
          borderRadius: BorderRadius.circular(30),
        ),
        padding: const EdgeInsets.all(4),
        child: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            gradient: const LinearGradient(colors: [primary, primaryDark]),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: primary.withOpacity(0.35),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: Colors.white,
          unselectedLabelColor: primaryDark,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
          tabs: [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.upload_file_rounded,
                    size: 15,
                    color: _currentIndex == 0 ? Colors.white : primaryDark,
                  ),
                  const SizedBox(width: 6),
                  const Text('แนบไฟล์'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.camera_alt_rounded,
                    size: 15,
                    color: _currentIndex == 1 ? Colors.white : primaryDark,
                  ),
                  const SizedBox(width: 6),
                  const Text('กล้องถ่ายรูป'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
