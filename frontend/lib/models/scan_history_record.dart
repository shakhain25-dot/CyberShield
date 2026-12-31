import 'dart:convert';

import 'phishing_request.dart';
import 'phishing_response.dart';
import 'transaction_request.dart';
import 'transaction_response.dart';

enum ScanType {
  phishing,
  transaction;

  String get storageValue => name;

  String get label {
    switch (this) {
      case ScanType.phishing:
        return 'Phishing';
      case ScanType.transaction:
        return 'Transaction';
    }
  }

  static ScanType fromStorageValue(String value) {
    switch (value.toLowerCase()) {
      case 'phishing':
        return ScanType.phishing;
      case 'transaction':
        return ScanType.transaction;
      default:
        throw FormatException('Unknown scan type: $value');
    }
  }
}

class ScanHistoryRecord {
  final String id;
  final ScanType scanType;
  final DateTime timestamp;
  final String prediction;
  final Map<String, dynamic> inputData;
  final Map<String, dynamic> responseData;

  const ScanHistoryRecord({
    required this.id,
    required this.scanType,
    required this.timestamp,
    required this.prediction,
    required this.inputData,
    required this.responseData,
  });

  factory ScanHistoryRecord.fromPhishing({
    required String id,
    required PhishingRequest request,
    required PhishingResponse response,
    DateTime? timestamp,
  }) {
    return ScanHistoryRecord(
      id: id,
      scanType: ScanType.phishing,
      timestamp: timestamp ?? DateTime.now(),
      prediction: response.prediction,
      inputData: Map<String, dynamic>.from(request.toJson()),
      responseData: {
        'module': response.module,
        'url': response.url,
        'phishing_probability': response.phishingProbability,
        'threshold': response.threshold,
        'prediction': response.prediction,
        'note': response.note,
      },
    );
  }

  factory ScanHistoryRecord.fromTransaction({
    required String id,
    required TransactionRequest request,
    required TransactionResponse response,
    DateTime? timestamp,
  }) {
    final serializedResults = <String, dynamic>{};
    for (final entry in response.results.entries) {
      serializedResults[entry.key] = {
        'fraud_probability': entry.value.fraudProbability,
        'threshold': entry.value.threshold,
        'prediction': entry.value.prediction,
      };
    }

    final overallPrediction = response.results.values.any(
      (result) => result.prediction.toUpperCase() == 'FRAUD',
    )
        ? 'FRAUD'
        : 'NORMAL';

    return ScanHistoryRecord(
      id: id,
      scanType: ScanType.transaction,
      timestamp: timestamp ?? DateTime.now(),
      prediction: overallPrediction,
      inputData: Map<String, dynamic>.from(request.toJson()),
      responseData: {
        'module': response.module,
        'results': serializedResults,
        'note': response.note,
      },
    );
  }

  bool get isSafePrediction {
    final normalized = prediction.toUpperCase();
    return normalized == 'NORMAL' || normalized == 'LEGITIMATE';
  }

  String get displaySubtitle {
    if (scanType == ScanType.phishing) {
      final url = inputData['url']?.toString() ??
          responseData['url']?.toString() ??
          '';
      return url.isNotEmpty ? url : 'URL scan';
    }

    final type = inputData['type']?.toString() ?? 'Unknown';
    final amount = _formatNumber(inputData['amount']);
    final step = inputData['step']?.toString() ?? '-';
    return '$type • Amount: $amount • Step: $step';
  }

  PhishingResponse? get phishingResponse {
    if (scanType != ScanType.phishing) return null;
    try {
      return PhishingResponse.fromJson(responseData);
    } catch (_) {
      return null;
    }
  }

  TransactionResponse? get transactionResponse {
    if (scanType != ScanType.transaction) return null;
    try {
      return TransactionResponse.fromJson(responseData);
    } catch (_) {
      return null;
    }
  }

  String get transactionSummaryLine {
    if (scanType != ScanType.transaction) return '';
    final step = inputData['step']?.toString() ?? '-';
    final type = inputData['type']?.toString() ?? '-';
    final amount = _formatNumber(inputData['amount']);
    return 'Step $step • $type • $amount';
  }

  bool matchesQuery(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return true;

    final buffer = StringBuffer()
      ..write(scanType.label.toLowerCase())
      ..write(' ')
      ..write(prediction.toLowerCase())
      ..write(' ')
      ..write(jsonEncode(inputData).toLowerCase())
      ..write(' ')
      ..write(jsonEncode(responseData).toLowerCase());

    return buffer.toString().contains(query);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'scan_type': scanType.storageValue,
      'timestamp': timestamp.toIso8601String(),
      'prediction': prediction,
      'input_data': inputData,
      'response_data': responseData,
    };
  }

  factory ScanHistoryRecord.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final scanTypeRaw = json['scan_type'];
    final timestampRaw = json['timestamp'];
    final prediction = json['prediction'];
    final inputData = json['input_data'];
    final responseData = json['response_data'];

    if (id is! String || id.isEmpty) {
      throw const FormatException('Invalid or missing record id.');
    }
    if (scanTypeRaw is! String) {
      throw const FormatException('Invalid or missing scan_type.');
    }
    if (timestampRaw is! String) {
      throw const FormatException('Invalid or missing timestamp.');
    }
    if (prediction is! String || prediction.isEmpty) {
      throw const FormatException('Invalid or missing prediction.');
    }
    if (inputData is! Map<String, dynamic>) {
      throw const FormatException('Invalid or missing input_data.');
    }
    if (responseData is! Map<String, dynamic>) {
      throw const FormatException('Invalid or missing response_data.');
    }

    return ScanHistoryRecord(
      id: id,
      scanType: ScanType.fromStorageValue(scanTypeRaw),
      timestamp: DateTime.parse(timestampRaw),
      prediction: prediction,
      inputData: Map<String, dynamic>.from(inputData),
      responseData: Map<String, dynamic>.from(responseData),
    );
  }

  static String encodeList(List<ScanHistoryRecord> records) {
    final serialized = records.map((record) => record.toJson()).toList();
    return jsonEncode(serialized);
  }

  static List<ScanHistoryRecord> decodeList(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List<dynamic>) {
      throw const FormatException('Scan history root must be a JSON array.');
    }

    final records = <ScanHistoryRecord>[];
    for (final item in decoded) {
      if (item is Map<String, dynamic>) {
        try {
          records.add(ScanHistoryRecord.fromJson(item));
        } catch (_) {
          // Skip individual corrupted entries without losing valid history.
        }
      }
    }

    return records;
  }

  static String _formatNumber(dynamic value) {
    if (value is num) {
      return value.toStringAsFixed(2);
    }
    return value?.toString() ?? '-';
  }
}
