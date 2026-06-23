class RecognitionResult {
  final bool found;
  final int? personId;
  final String name;
  final double percent;

  RecognitionResult({
    required this.found,
    required this.name,
    required this.percent,
    this.personId,
  });

  factory RecognitionResult.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final person = data is Map<String, dynamic> ? data : null;
    final rawPercent = json['percent'];

    return RecognitionResult(
      found: person != null,
      personId: person?['id'] as int?,
      name: person?['name'] as String? ?? 'ไม่พบข้อมูลในระบบ',
      percent: rawPercent is num ? rawPercent.toDouble() : 0.0,
    );
  }

  double get similarity => (percent / 100).clamp(0.0, 1.0);

  int get similarityPercent => percent.round();
}
