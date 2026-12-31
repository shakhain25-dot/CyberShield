class TransactionModelResult {
  final double fraudProbability;
  final double threshold;
  final String prediction;

  const TransactionModelResult({
    required this.fraudProbability,
    required this.threshold,
    required this.prediction,
  });

  factory TransactionModelResult.fromJson(Map<String, dynamic> json) {
    return TransactionModelResult(
      fraudProbability: (json['fraud_probability'] as num).toDouble(),
      threshold: (json['threshold'] as num).toDouble(),
      prediction: json['prediction'] as String,
    );
  }
}

class TransactionResponse {
  static const String decisionTreeKey = 'Decision Tree';
  static const String randomForestKey = 'Random Forest';
  static const String xgboostKey = 'XGBoost';

  final String module;
  final Map<String, TransactionModelResult> results;
  final String note;

  const TransactionResponse({
    required this.module,
    required this.results,
    required this.note,
  });

  TransactionModelResult? get decisionTree => results[decisionTreeKey];
  TransactionModelResult? get randomForest => results[randomForestKey];
  TransactionModelResult? get xgboost => results[xgboostKey];

  factory TransactionResponse.fromJson(Map<String, dynamic> json) {
    final rawResults = json['results'] as Map<String, dynamic>;
    final parsedResults = <String, TransactionModelResult>{};

    for (final entry in rawResults.entries) {
      parsedResults[entry.key] = TransactionModelResult.fromJson(
        entry.value as Map<String, dynamic>,
      );
    }

    return TransactionResponse(
      module: json['module'] as String,
      results: parsedResults,
      note: json['note'] as String,
    );
  }
}
