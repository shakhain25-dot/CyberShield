import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/scan_history_record.dart';
import '../models/transaction_request.dart';
import '../models/transaction_response.dart';
import '../services/api_service.dart';
import '../services/scan_history_service.dart';
import '../widgets/cyber_motion.dart';

class TransactionFraudScreen extends StatefulWidget {
  final ApiService apiService;
  final ScanHistoryService? historyService;

  const TransactionFraudScreen({
    super.key,
    this.apiService = const ApiService(),
    this.historyService,
  });

  @override
  State<TransactionFraudScreen> createState() => _TransactionFraudScreenState();
}

class _TransactionFraudScreenState extends State<TransactionFraudScreen> {
  static const List<String> _transactionTypes = [
    'CASH_IN',
    'CASH_OUT',
    'DEBIT',
    'PAYMENT',
    'TRANSFER',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _stepController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _oldBalanceOrgController =
      TextEditingController();
  final TextEditingController _newBalanceOrigController =
      TextEditingController();
  final TextEditingController _oldBalanceDestController =
      TextEditingController();
  final TextEditingController _newBalanceDestController =
      TextEditingController();

  String? _selectedType;
  bool _isAnalyzing = false;
  TransactionResponse? _result;
  String? _errorMessage;

  @override
  void dispose() {
    _stepController.dispose();
    _amountController.dispose();
    _oldBalanceOrgController.dispose();
    _newBalanceOrigController.dispose();
    _oldBalanceDestController.dispose();
    _newBalanceDestController.dispose();
    super.dispose();
  }

  String? _validateStep(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Step is required.';
    }

    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Enter a valid whole number.';
    }
    if (parsed < 0) {
      return 'Step must be 0 or greater.';
    }

    return null;
  }

  String? _validateNonNegativeDouble(String? value, String label) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$label is required.';
    }

    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return 'Enter a valid number.';
    }
    if (parsed < 0) {
      return '$label must be 0 or greater.';
    }

    return null;
  }

  Future<void> _analyzeTransaction() async {
    if (_isAnalyzing) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final request = TransactionRequest(
      step: int.parse(_stepController.text.trim()),
      amount: double.parse(_amountController.text.trim()),
      oldbalanceOrg: double.parse(_oldBalanceOrgController.text.trim()),
      newbalanceOrig: double.parse(_newBalanceOrigController.text.trim()),
      oldbalanceDest: double.parse(_oldBalanceDestController.text.trim()),
      newbalanceDest: double.parse(_newBalanceDestController.text.trim()),
      type: _selectedType!,
    );

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      final response = await widget.apiService.predictTransaction(request);

      final historyService = widget.historyService;
      if (historyService != null) {
        try {
          await historyService.addRecord(
            ScanHistoryRecord.fromTransaction(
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
        _isAnalyzing = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isAnalyzing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'An unexpected error occurred: $error';
        _isAnalyzing = false;
      });
    }
  }

  void _resetForm() {
    if (_isAnalyzing) return;
    _formKey.currentState?.reset();
    _stepController.clear();
    _amountController.clear();
    _oldBalanceOrgController.clear();
    _newBalanceOrigController.clear();
    _oldBalanceDestController.clear();
    _newBalanceDestController.clear();
    setState(() {
      _selectedType = null;
      _result = null;
      _errorMessage = null;
    });
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
      hintStyle: const TextStyle(color: AppColors.textDim, fontSize: 13),
      prefixIcon: Icon(icon, color: AppColors.acidLime, size: 19),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CyberRadii.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CyberRadii.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CyberRadii.md),
        borderSide: const BorderSide(color: AppColors.acidLime, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CyberRadii.md),
        borderSide: const BorderSide(color: AppColors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(CyberRadii.md),
        borderSide: const BorderSide(color: AppColors.red, width: 1.4),
      ),
    );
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
                          'ENSEMBLE ML  /  FRAUD EVALUATION',
                          style: CyberTextStyles.eyebrow,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Transaction Fraud Detection',
                          style: isWide
                              ? CyberTextStyles.display
                              : CyberTextStyles.displayCompact,
                        ),
                        const SizedBox(height: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 680),
                          child: const Text(
                            'Evaluate banking transactions across Decision Tree, Random Forest, and XGBoost models.',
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
                              title: 'Transaction Details',
                              meta: '03 Models',
                            ),
                            const SizedBox(height: 20),
                            LayoutBuilder(
                              builder: (context, inner) {
                                final columns = inner.maxWidth > 680 ? 2 : 1;
                                final fieldWidth =
                                    (inner.maxWidth - (columns - 1) * 16) /
                                        columns;

                                return Wrap(
                                  spacing: 16,
                                  runSpacing: 16,
                                  children: [
                                    SizedBox(
                                      width: fieldWidth,
                                      child: TextFormField(
                                        controller: _stepController,
                                        enabled: !_isAnalyzing,
                                        keyboardType: TextInputType.number,
                                        textInputAction: TextInputAction.next,
                                        validator: _validateStep,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13.5,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                        decoration: _inputDecoration(
                                          label: 'Step',
                                          hint: 'e.g., 10',
                                          icon: Icons.schedule_rounded,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: fieldWidth,
                                      child: DropdownButtonFormField<String>(
                                        initialValue: _selectedType,
                                        isExpanded: true,
                                        dropdownColor: AppColors.cardElevated,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13.5,
                                        ),
                                        decoration: _inputDecoration(
                                          label: 'Transaction Type',
                                          hint: 'Select transaction type',
                                          icon: Icons.swap_horiz_rounded,
                                        ),
                                        items: _transactionTypes
                                            .map(
                                              (type) => DropdownMenuItem<String>(
                                                value: type,
                                                child: Text(type),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: _isAnalyzing
                                            ? null
                                            : (value) {
                                                setState(
                                                  () => _selectedType = value,
                                                );
                                              },
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return 'Please select a transaction type.';
                                          }
                                          return null;
                                        },
                                      ),
                                    ),
                                    SizedBox(
                                      width: fieldWidth,
                                      child: TextFormField(
                                        controller: _amountController,
                                        enabled: !_isAnalyzing,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        textInputAction: TextInputAction.next,
                                        validator: (value) =>
                                            _validateNonNegativeDouble(
                                              value,
                                              'Amount',
                                            ),
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13.5,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                        decoration: _inputDecoration(
                                          label: 'Amount',
                                          hint: 'e.g., 5000.00',
                                          icon: Icons.attach_money_rounded,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: fieldWidth,
                                      child: TextFormField(
                                        controller: _oldBalanceOrgController,
                                        enabled: !_isAnalyzing,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        textInputAction: TextInputAction.next,
                                        validator: (value) =>
                                            _validateNonNegativeDouble(
                                              value,
                                              'Old Balance Origin',
                                            ),
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13.5,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                        decoration: _inputDecoration(
                                          label: 'Old Balance Origin',
                                          hint: 'e.g., 10000.00',
                                          icon: Icons
                                              .account_balance_wallet_outlined,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: fieldWidth,
                                      child: TextFormField(
                                        controller: _newBalanceOrigController,
                                        enabled: !_isAnalyzing,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        textInputAction: TextInputAction.next,
                                        validator: (value) =>
                                            _validateNonNegativeDouble(
                                              value,
                                              'New Balance Origin',
                                            ),
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13.5,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                        decoration: _inputDecoration(
                                          label: 'New Balance Origin',
                                          hint: 'e.g., 5000.00',
                                          icon: Icons
                                              .account_balance_wallet_rounded,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: fieldWidth,
                                      child: TextFormField(
                                        controller: _oldBalanceDestController,
                                        enabled: !_isAnalyzing,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        textInputAction: TextInputAction.next,
                                        validator: (value) =>
                                            _validateNonNegativeDouble(
                                              value,
                                              'Old Balance Destination',
                                            ),
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13.5,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                        decoration: _inputDecoration(
                                          label: 'Old Balance Destination',
                                          hint: 'e.g., 2000.00',
                                          icon: Icons.savings_outlined,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: fieldWidth,
                                      child: TextFormField(
                                        controller: _newBalanceDestController,
                                        enabled: !_isAnalyzing,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        textInputAction: TextInputAction.done,
                                        onFieldSubmitted: (_) =>
                                            _analyzeTransaction(),
                                        validator: (value) =>
                                            _validateNonNegativeDouble(
                                              value,
                                              'New Balance Destination',
                                            ),
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 13.5,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                        decoration: _inputDecoration(
                                          label: 'New Balance Destination',
                                          hint: 'e.g., 7000.00',
                                          icon: Icons.savings_rounded,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 22),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: _isAnalyzing
                                      ? null
                                      : _analyzeTransaction,
                                  icon: _isAnalyzing
                                      ? const SizedBox(
                                          height: 15,
                                          width: 15,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.background,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.analytics_rounded,
                                          size: 17,
                                        ),
                                  label: Text(
                                    _isAnalyzing
                                        ? 'Analyzing...'
                                        : 'Analyze Transaction',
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
                                OutlinedButton.icon(
                                  onPressed: _isAnalyzing ? null : _resetForm,
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Clear / Reset',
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
                        if (_isAnalyzing) ...[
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
                                    'Running Decision Tree, Random Forest, and XGBoost predictions...',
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
                        if (!_isAnalyzing && _errorMessage != null) ...[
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
                                        'Analysis Failed',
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
                                      if (_result != null) ...[
                                        const SizedBox(height: 6),
                                        const Text(
                                          'Showing results from the previous successful analysis below.',
                                          style: TextStyle(
                                            color: AppColors.orange,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_result != null) ...[
                          const SizedBox(height: 28),
                          const SectionHeading(
                            indexLabel: '02',
                            title: 'Model Predictions',
                            meta: 'Live Ensemble',
                          ),
                          const SizedBox(height: 16),
                          _TransactionResultsSection(result: _result!),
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

class _TransactionResultsSection extends StatelessWidget {
  final TransactionResponse result;

  const _TransactionResultsSection({required this.result});

  @override
  Widget build(BuildContext context) {
    final modelEntries = <(String, TransactionModelResult?)>[
      (TransactionResponse.decisionTreeKey, result.decisionTree),
      (TransactionResponse.randomForestKey, result.randomForest),
      (TransactionResponse.xgboostKey, result.xgboost),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final count = constraints.maxWidth > 820 ? 3 : 1;
            final cardWidth = (constraints.maxWidth - (count - 1) * 14) / count;

            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: modelEntries.map((entry) {
                return SizedBox(
                  width: cardWidth,
                  child: _ModelPredictionCard(
                    modelName: entry.$1,
                    modelResult: entry.$2,
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 16),
        PanelCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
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
        ),
      ],
    );
  }
}

class _ModelPredictionCard extends StatelessWidget {
  final String modelName;
  final TransactionModelResult? modelResult;

  const _ModelPredictionCard({
    required this.modelName,
    required this.modelResult,
  });

  @override
  Widget build(BuildContext context) {
    final data = modelResult;

    if (data == null) {
      return PanelCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              modelName,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'No prediction returned.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      );
    }

    final isFraud = data.prediction.toUpperCase() == 'FRAUD';
    final statusColor = isFraud ? AppColors.red : AppColors.emerald;
    final statusIcon = isFraud
        ? Icons.warning_amber_rounded
        : Icons.verified_user_rounded;

    final clampedProbability = data.fraudProbability.clamp(0.0, 1.0);
    final probabilityPercent =
        '${(data.fraudProbability * 100).toStringAsFixed(2)}%';
    final thresholdPercent = '${(data.threshold * 100).toStringAsFixed(2)}%';
    final barDuration = CyberMotion.effective(
      context,
      const Duration(milliseconds: 620),
    );

    return CyberInteractiveCard(
      hoverBorderColor: statusColor.withValues(alpha: 0.45),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(CyberRadii.sm),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(statusIcon, color: statusColor, size: 17),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  modelName,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(CyberRadii.pill),
              border: Border.all(color: statusColor.withValues(alpha: 0.35)),
            ),
            child: Text(
              data.prediction,
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(color: AppColors.border, height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'FRAUD PROBABILITY',
                style: CyberTextStyles.microLabel,
              ),
              Text(
                probabilityPercent,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: clampedProbability),
            duration: barDuration,
            curve: CyberMotion.easeOut,
            builder: (context, value, _) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(CyberRadii.pill),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 7,
                  backgroundColor: AppColors.surface,
                  color: statusColor,
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'THRESHOLD',
                style: CyberTextStyles.microLabel,
              ),
              Text(
                thresholdPercent,
                style: const TextStyle(
                  color: AppColors.blue,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
