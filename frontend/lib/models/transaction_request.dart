class TransactionRequest {
  final int step;
  final double amount;
  final double oldbalanceOrg;
  final double newbalanceOrig;
  final double oldbalanceDest;
  final double newbalanceDest;
  final String type;

  const TransactionRequest({
    required this.step,
    required this.amount,
    required this.oldbalanceOrg,
    required this.newbalanceOrig,
    required this.oldbalanceDest,
    required this.newbalanceDest,
    required this.type,
  });

  Map<String, dynamic> toJson() {
    return {
      'step': step,
      'amount': amount,
      'oldbalanceOrg': oldbalanceOrg,
      'newbalanceOrig': newbalanceOrig,
      'oldbalanceDest': oldbalanceDest,
      'newbalanceDest': newbalanceDest,
      'type': type,
    };
  }
}
