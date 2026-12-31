import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/health_response.dart';
import '../models/phishing_request.dart';
import '../models/phishing_response.dart';
import '../models/transaction_request.dart';
import '../models/transaction_response.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() {
    if (statusCode != null) {
      return 'ApiException($statusCode): $message';
    }
    return 'ApiException: $message';
  }
}

class ApiService {
  static const Duration requestTimeout = Duration(seconds: 15);
  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  final http.Client? client;

  const ApiService({this.client});

  Uri _buildUri(String path) {
    final base = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    return Uri.parse('$base$path');
  }

  Future<HealthResponse> getHealth() async {
    final json = await _sendRequest(
      () {
        final uri = _buildUri('/health');
        final httpClient = client;
        return httpClient != null
            ? httpClient.get(uri, headers: _headers)
            : http.get(uri, headers: _headers);
      },
    );
    return _parseModel(() => HealthResponse.fromJson(json));
  }

  Future<PhishingResponse> predictPhishing(PhishingRequest request) async {
    final json = await _sendRequest(
      () {
        final uri = _buildUri('/predict/phishing');
        final body = jsonEncode(request.toJson());
        final httpClient = client;
        return httpClient != null
            ? httpClient.post(uri, headers: _headers, body: body)
            : http.post(uri, headers: _headers, body: body);
      },
    );
    return _parseModel(() => PhishingResponse.fromJson(json));
  }

  Future<TransactionResponse> predictTransaction(
    TransactionRequest request,
  ) async {
    final json = await _sendRequest(
      () {
        final uri = _buildUri('/predict/transaction');
        final body = jsonEncode(request.toJson());
        final httpClient = client;
        return httpClient != null
            ? httpClient.post(uri, headers: _headers, body: body)
            : http.post(uri, headers: _headers, body: body);
      },
    );
    return _parseModel(() => TransactionResponse.fromJson(json));
  }

  Future<Map<String, dynamic>> _sendRequest(
    Future<http.Response> Function() requestFn,
  ) async {
    late final http.Response response;

    try {
      response = await requestFn().timeout(requestTimeout);
    } on TimeoutException {
      throw const ApiException(
        'Request timed out after 15 seconds. Check that the CyberShield AI backend is running.',
      );
    } on http.ClientException catch (error) {
      throw ApiException(
        'Unable to reach the backend server: ${error.message}',
      );
    } catch (error) {
      throw ApiException('Network request failed: $error');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _extractErrorMessage(response),
        statusCode: response.statusCode,
      );
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object response.');
      }
      return decoded;
    } on FormatException catch (error) {
      throw ApiException(
        'Invalid JSON received from server: ${error.message}',
        statusCode: response.statusCode,
      );
    }
  }

  T _parseModel<T>(T Function() parser) {
    try {
      return parser();
    } catch (error) {
      throw ApiException('Unexpected response format from server: $error');
    }
  }

  String _extractErrorMessage(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> && decoded['detail'] != null) {
        return decoded['detail'].toString();
      }
    } on FormatException {
      // Fall back to raw response body or status code below.
    }

    final trimmed = response.body.trim();
    if (trimmed.isNotEmpty) {
      return 'Server error (${response.statusCode}): $trimmed';
    }
    return 'Server error (${response.statusCode}).';
  }
}
