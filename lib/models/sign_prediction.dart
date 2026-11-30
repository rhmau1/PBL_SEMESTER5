class SignPrediction {
  const SignPrediction({
    required this.label,
    required this.confidence,
    required this.scores,
    this.agreement,
  });

  final String label;
  final double? confidence;
  final List<double> scores;
  final bool? agreement;

  static const minimumConfidence = 0.50;

  bool get accepted => agreement ?? (confidence ?? 0) >= minimumConfidence;

  String get confidenceText =>
      confidence == null ? '—' : '${(confidence! * 100).toStringAsFixed(1)}%';
}
