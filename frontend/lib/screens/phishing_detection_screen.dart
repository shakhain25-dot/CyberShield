import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/phishing_request.dart';
import '../models/phishing_response.dart';
import '../models/scan_history_record.dart';
import '../services/api_service.dart';
import '../services/scan_history_service.dart';
import '../widgets/cyber_motion.dart';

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
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1220),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 700;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CyberStaggeredEntrance(
                    index: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DEEP LEARNING  /  URL ANALYSIS',
                          style: CyberTextStyles.eyebrow,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Phishing Detection',
                          style: isWide
                              ? CyberTextStyles.display
                              : CyberTextStyles.displayCompact,
                        ),
                        const SizedBox(height: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 680),
                          child: const Text(
                            'Submit a URL to evaluate phishing risk using the trained PyTorch CNN model.',
                            style: CyberTextStyles.body,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  CyberStaggeredEntrance(
                    index: 1,
                    child: PanelCard(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeading(
                              indexLabel: '01',
                              title: 'Scan URL',
                              meta: 'PyTorch CNN',
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              controller: _urlController,
                              enabled: !_isScanning,
                              keyboardType: TextInputType.url,
                              textInputAction: TextInputAction.done,
                              autocorrect: false,
                              enableSuggestions: false,
                              onFieldSubmitted: (_) => _scanUrl(),
                              validator: _validateUrl,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                              ),
                              decoration: InputDecoration(
                                hintText: 'https://example.com/login',
                                hintStyle: const TextStyle(
                                  color: AppColors.textDim,
                                  fontSize: 13.5,
                                ),
                                prefixIcon: const Icon(
                                  Icons.link_rounded,
                                  color: AppColors.acidLime,
                                  size: 20,
                                ),
                                suffixIcon: _urlController.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Clear URL',
                                        onPressed:
                                            _isScanning ? null : _clearForm,
                                        icon: const Icon(
                                          Icons.clear_rounded,
                                          color: AppColors.muted,
                                          size: 18,
                                        ),
                                      ),
                                filled: true,
                                fillColor: AppColors.surface,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    CyberRadii.md,
                                  ),
                                  borderSide: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    CyberRadii.md,
                                  ),
                                  borderSide: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    CyberRadii.md,
                                  ),
                                  borderSide: const BorderSide(
                                    color: AppColors.acidLime,
                                    width: 1.4,
                                  ),
                                ),
                                errorBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    CyberRadii.md,
                                  ),
                                  borderSide: const BorderSide(
                                    color: AppColors.red,
                                  ),
                                ),
                                focusedErrorBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    CyberRadii.md,
                                  ),
                                  borderSide: const BorderSide(
                                    color: AppColors.red,
                                    width: 1.4,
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
                                          height: 15,
                                          width: 15,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.background,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.security_rounded,
                                          size: 17,
                                        ),
                                  label: Text(
                                    _isScanning ? 'Scanning...' : 'Scan URL',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.acidLime,
                                    foregroundColor: AppColors.background,
                                    elevation: 0,
                                    disabledBackgroundColor: AppColors.acidLime
                                        .withValues(alpha: 0.4),
                                    disabledForegroundColor:
                                        AppColors.background,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 22,
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        CyberRadii.md,
                                      ),
                                    ),
                                  ),
                                ),
                                if (_result != null || _errorMessage != null)
                                  OutlinedButton.icon(
                                    onPressed: _isScanning ? null : _clearForm,
                                    icon: const Icon(
                                      Icons.refresh_rounded,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Clear',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.muted,
                                      side: const BorderSide(
                                        color: AppColors.borderStrong,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 13,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          CyberRadii.md,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: CyberMotion.effective(context, CyberMotion.medium),
                    curve: CyberMotion.easeOut,
                    alignment: Alignment.topCenter,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_isScanning) ...[
                          const SizedBox(height: 22),
                          const PanelCard(
                            child: Row(
                              children: [
                                SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.acidLime,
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
                                CyberPulseDot(
                                  color: AppColors.acidLime,
                                  size: 6,
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (!_isScanning && _errorMessage != null) ...[
                          const SizedBox(height: 22),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.red.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(
                                CyberRadii.lg,
                              ),
                              border: Border.all(
                                color: AppColors.red.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 36,
                                  width: 36,
                                  decoration: BoxDecoration(
                                    color: AppColors.red.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(
                                      CyberRadii.sm,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.error_outline_rounded,
                                    color: AppColors.red,
                                    size: 19,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Scan Failed',
                                        style: TextStyle(
                                          color: AppColors.red,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        _errorMessage!,
                                        style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 12.5,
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
                          const SizedBox(height: 28),
                          const SectionHeading(
                            indexLabel: '02',
                            title: 'Scan Result',
                            meta: 'Live Inference',
                          ),
                          const SizedBox(height: 16),
                          _PhishingResultCard(result: _result!),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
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
    final statusColor = isLegitimate ? AppColors.emerald : AppColors.red;
    final statusIcon = isLegitimate
        ? Icons.verified_user_rounded
        : Icons.gpp_bad_rounded;

    final clampedProbability = result.phishingProbability.clamp(0.0, 1.0);
    final probabilityPercent =
        '${(result.phishingProbability * 100).toStringAsFixed(2)}%';
    final thresholdPercent = '${(result.threshold * 100).toStringAsFixed(2)}%';
    final barDuration = CyberMotion.effective(
      context,
      const Duration(milliseconds: 620),
    );

    return PanelCard(
      padding: const EdgeInsets.all(24),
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
                    height: 48,
                    width: 48,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(CyberRadii.md),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Icon(statusIcon, color: statusColor, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PREDICTION',
                        style: CyberTextStyles.microLabel,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        result.prediction,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(CyberRadii.pill),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  isLegitimate ? 'LOW RISK' : 'HIGH RISK',
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Divider(color: AppColors.border, height: 1),
          ),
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
          const SizedBox(height: 18),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: clampedProbability),
            duration: barDuration,
            curve: CyberMotion.easeOut,
            builder: (context, value, _) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(CyberRadii.pill),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: AppColors.surface,
                  color: statusColor,
                ),
              );
            },
          ),
          const SizedBox(height: 22),
          const Text(
            'SCANNED URL',
            style: CyberTextStyles.microLabel,
          ),
          const SizedBox(height: 7),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(CyberRadii.md),
              border: Border.all(color: AppColors.border),
            ),
            child: SelectableText(
              result.url,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: AppColors.orange,
                size: 17,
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(CyberRadii.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: CyberTextStyles.microLabel,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
