import 'package:flutter/material.dart';
import '../models/recognition_result.dart';

class ResultCard extends StatelessWidget {
  final RecognitionResult result;
  final VoidCallback onDismiss;
  final Color primary;
  final Color primaryDark;
  final Color textMain;
  final Color textSub;

  const ResultCard({
    super.key,
    required this.result,
    required this.onDismiss,
    required this.primary,
    required this.primaryDark,
    required this.textMain,
    required this.textSub,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = result.found
        ? _confidenceColor(result.similarity)
        : const Color(0xFF9E9E9E);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.07),
              blurRadius: 16,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(children: [
        // ── Header strip ──────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            color: accent.withOpacity(0.08),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Row(children: [
            Text(
              'ผลลัพธ์การตรวจสอบ',
              style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  letterSpacing: 0.2),
            ),
            const Spacer(),
            GestureDetector(
              onTap: onDismiss,
              child: Icon(Icons.close_rounded, color: accent, size: 18),
            ),
          ]),
        ),

        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Avatar
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: accent.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                    color: accent.withOpacity(0.4), width: 2),
              ),
              child: Icon(Icons.person_rounded, color: accent, size: 28),
            ),
            const SizedBox(width: 14),

            // Info
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name
                    Row(children: [
                      Text('ชื่อ: ',
                          style: TextStyle(
                              color: textSub,
                              fontSize: 13,
                              fontWeight: FontWeight.w500)),
                      Expanded(
                        child: Text(
                          result.name,
                          style: TextStyle(
                              color: textMain,
                              fontSize: 14,
                              fontWeight: FontWeight.w800),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ]),
                    const SizedBox(height: 6),

                    // Similarity bar
                    Row(children: [
                      Text('ความเหมือน: ',
                          style: TextStyle(
                              color: textSub,
                              fontSize: 13,
                              fontWeight: FontWeight.w500)),
                      Text(
                        '${result.similarityPercent}%',
                        style: TextStyle(
                            color: accent,
                            fontSize: 14,
                            fontWeight: FontWeight.w800),
                      ),
                    ]),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: result.similarity),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => LinearProgressIndicator(
                          value: v,
                          minHeight: 7,
                          backgroundColor: const Color(0xFFEEEEEE),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Status badge
                    Row(children: [
                      Text('สถานะ: ',
                          style: TextStyle(
                              color: textSub,
                              fontSize: 13,
                              fontWeight: FontWeight.w500)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: accent.withOpacity(0.35)),
                        ),
                        child: Text(
                          result.found
                              ? 'พบในระบบ'
                              : 'ไม่พบในระบบ',
                          style: TextStyle(
                              color: accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ]),
                  ]),
            ),
          ]),
        ),
      ]),
    );
  }

  Color _confidenceColor(double s) {
    if (s >= 0.85) return const Color(0xFF2E7D32);
    if (s >= 0.70) return const Color(0xFFE65100);
    return const Color(0xFFC62828);
  }
}
