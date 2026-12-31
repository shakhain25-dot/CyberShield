class HealthResponse {
  final String status;
  final int transactionModelsLoaded;
  final bool phishingModelLoaded;

  const HealthResponse({
    required this.status,
    required this.transactionModelsLoaded,
    required this.phishingModelLoaded,
  });

  factory HealthResponse.fromJson(Map<String, dynamic> json) {
    return HealthResponse(
      status: json['status'] as String,
      transactionModelsLoaded: (json['transaction_models_loaded'] as num).toInt(),
      phishingModelLoaded: json['phishing_model_loaded'] as bool,
    );
  }
}
