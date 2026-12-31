import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/phishing_request.dart';
import '../models/phishing_response.dart';
import '../models/scan_history_record.dart';
import '../services/api_service.dart';
import '../services/scan_history_service.dart';

class PhishingDetectionScreen extends StatefulWidget {
  final ApiService apiService;
  final ScanHistoryService? historyService;

  const PhishingDetectionScreen({
    super.key,
    this.apiService = const ApiService(),
    this.historyService,
  });

  @override
  State<PhishingDetectionScreen> createState() =>
      _PhishingDetectionScreenState();
}

class _PhishingDetectionScreenState extends State<PhishingDetectionScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _urlController = TextEditingController();

  bool _isScanning = false;
  PhishingResponse? _result;
  String? _errorMessage;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  String? _validateUrl(String? value) {
    final trimmed = value?.trim() ?? '';

    if (trimmed.isEmpty) {
      return 'Please enter a URL to scan.';
    }

    if (trimmed.length > 4096) {
      return 'URL must be 4096 characters or fewer.';
    }

    if (RegExp(r'\s').hasMatch(trimmed)) {
      return 'URL cannot contain spaces.';
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return 'Enter a valid URL starting with http:// or https:// (e.g., https://example.com).';
    }

    return null;
  }

  Future<void> _scanUrl() async {
    if (_isScanning) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final url = _urlController.text.trim();

    setState(() {
      _isScanning = true;
      _errorMessage = null;
      _result = null;
    });

    try {
      final request = PhishingRequest(url: url);
      final response = await widget.apiService.predictPhishing(request);

      final historyService = widget.historyService;
      if (historyService != null) {
        try {
          await historyService.addRecord(
            ScanHistoryRecord.fromPhishing(
              id: historyService.generateId(),
              request: request,
              response: response,
            ),
          );
        } catch (_) {
          // Do not block displaying a successful prediction if local save fails.
        }
      }

      if (!mounted) return;
      setState(() {
        _result = response;
        _isScanning = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isScanning = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'An unexpected error occurred: $error';
        _isScanning = false;
      });
    }
  }

  void _clearForm() {
    if (_isScanning) return;
    _urlController.clear();
    setState(() {
      _result = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(26),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1250),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Deep Learning URL Analysis',
                style: TextStyle(color: AppColors.muted, fontSize: 14),
              ),
              const SizedBox(height: 8),
              const Text(
                'Phishing Detection',
                style: TextStyle(fontSize: 29, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Submit a URL to evaluate phishing risk using the trained PyTorch CNN model.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 25),
              PanelCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeading(title: 'Scan URL'),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _urlController,
                        enabled: !_isScanning,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.done,
                        autocorrect: false,
                        enableSuggestions: false,
                        onFieldSubmitted: (_) => _scanUrl(),
                        validator: _validateUrl,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'https://example.com/login',
                          hintStyle: const TextStyle(color: AppColors.muted),
                          prefixIcon: const Icon(
                            Icons.link_rounded,
                            color: AppColors.green,
                          ),
                          suffixIcon: _urlController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear URL',
                                  onPressed: _isScanning ? null : _clearForm,
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    color: AppColors.muted,
                                    size: 20,
                                  ),
                                ),
                          filled: true,
                          fillColor: AppColors.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.green,
                              width: 1.5,
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.red),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.red,
                              width: 1.5,
                            ),
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _isScanning ? null : _scanUrl,
                            icon: _isScanning
                                ? const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.background,
                                    ),
                                  )
                                : const Icon(Icons.security_rounded, size: 18),
                            label: Text(
                              _isScanning ? 'Scanning...' : 'Scan URL',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.green,
                              foregroundColor: AppColors.background,
                              disabledBackgroundColor: AppColors.green
                                  .withValues(alpha: 0.45),
                              disabledForegroundColor: AppColors.background,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          if (_result != null || _errorMessage != null)
                            TextButton.icon(
                              onPressed: _isScanning ? null : _clearForm,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Clear'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (_isScanning) ...[
                const SizedBox(height: 20),
                const PanelCard(
                  child: Row(
                    children: [
                      SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.green,
                        ),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Analyzing URL with the Phishing CNN model...',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!_isScanning && _errorMessage != null) ...[
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    color: AppColors.red.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.red.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.red,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Scan Failed',
                              style: TextStyle(
                                color: AppColors.red,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!_isScanning && _result != null) ...[
                const SizedBox(height: 25),
                const SectionHeading(title: 'Scan Result'),
                const SizedBox(height: 14),
                _PhishingResultCard(result: _result!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PhishingResultCard extends StatelessWidget {
  final PhishingResponse result;

  const _PhishingResultCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final isLegitimate = result.prediction.toUpperCase() == 'LEGITIMATE';
    final statusColor = isLegitimate ? AppColors.green : AppColors.red;
    final statusIcon = isLegitimate
        ? Icons.verified_user_rounded
        : Icons.gpp_bad_rounded;

    final clampedProbability = result.phishingProbability.clamp(0.0, 1.0);
    final probabilityPercent =
        '${(result.phishingProbability * 100).toStringAsFixed(2)}%';
    final thresholdPercent = '${(result.threshold * 100).toStringAsFixed(2)}%';

    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 46,
                    width: 46,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(statusIcon, color: statusColor, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Prediction',
                        style: TextStyle(color: AppColors.muted, fontSize: 11),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        result.prediction,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withValues(alpha: 0.35)),
                ),
                child: Text(
                  isLegitimate ? 'LOW RISK' : 'HIGH RISK',
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.border, height: 28),
          LayoutBuilder(
            builder: (context, constraints) {
              final count = constraints.maxWidth > 550 ? 2 : 1;
              final width = (constraints.maxWidth - (count - 1) * 12) / count;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: _ResultMetricTile(
                      label: 'Phishing Probability',
                      value: probabilityPercent,
                      color: statusColor,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _ResultMetricTile(
                      label: 'Detection Threshold',
                      value: thresholdPercent,
                      color: AppColors.blue,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: clampedProbability,
              minHeight: 8,
              backgroundColor: AppColors.surface,
              color: statusColor,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Scanned URL',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: SelectableText(
              result.url,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline,
                color: AppColors.orange,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.note,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResultMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _ResultMetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
