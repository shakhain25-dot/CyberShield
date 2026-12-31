class PhishingResponse {
  final String module;
  final String url;
  final double phishingProbability;
  final double threshold;
  final String prediction;
  final String note;

  const PhishingResponse({
    required this.module,
    required this.url,
    required this.phishingProbability,
    required this.threshold,
    required this.prediction,
    required this.note,
  });

  factory PhishingResponse.fromJson(Map<String, dynamic> json) {
    return PhishingResponse(
      module: json['module'] as String,
      url: json['url'] as String,
      phishingProbability: (json['phishing_probability'] as num).toDouble(),
      threshold: (json['threshold'] as num).toDouble(),
      prediction: json['prediction'] as String,
      note: json['note'] as String,
    );
  }
}
