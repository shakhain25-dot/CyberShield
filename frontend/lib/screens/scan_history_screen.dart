import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/scan_history_record.dart';
import '../models/transaction_response.dart';
import '../services/scan_history_service.dart';
import '../widgets/cyber_controls.dart';
import '../widgets/cyber_motion.dart';

enum _TypeFilter { all, phishing, transaction }

class ScanHistoryScreen extends StatefulWidget {
  final ScanHistoryService historyService;

  const ScanHistoryScreen({
    super.key,
    required this.historyService,
  });

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  _TypeFilter _typeFilter = _TypeFilter.all;
  String _predictionFilter = 'ALL';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _availablePredictionFilters(List<ScanHistoryRecord> records) {
    final values = <String>{
      'ALL',
      'NORMAL',
      'FRAUD',
      'LEGITIMATE',
    };

    for (final record in records) {
      values.add(record.prediction.toUpperCase());
    }

    return values.toList();
  }

  List<ScanHistoryRecord> _applyFilters(List<ScanHistoryRecord> records) {
    final query = _searchController.text.trim();

    return records.where((record) {
      final matchesType = switch (_typeFilter) {
        _TypeFilter.all => true,
        _TypeFilter.phishing => record.scanType == ScanType.phishing,
        _TypeFilter.transaction => record.scanType == ScanType.transaction,
      };

      final matchesPrediction = _predictionFilter == 'ALL' ||
          record.prediction.toUpperCase() == _predictionFilter;

      final matchesSearch = record.matchesQuery(query);

      return matchesType && matchesPrediction && matchesSearch;
    }).toList();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _typeFilter = _TypeFilter.all;
      _predictionFilter = 'ALL';
    });
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text('Clear All Scan History?'),
          content: const Text(
            'This will permanently remove all saved phishing and transaction scan records from local storage.',
            style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Clear All'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await widget.historyService.clearHistory();
    }
  }

  Future<void> _deleteRecord(ScanHistoryRecord record) async {
    await widget.historyService.deleteRecord(record.id);
  }

  void _showRecordDetails(ScanHistoryRecord record) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _RecordDetailsDialog(record: record);
      },
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final year = local.year.toString().padLeft(4, '0');
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    final second = local.second.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute:$second';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.historyService,
      builder: (context, _) {
        final allRecords = widget.historyService.records;
        final isLoading =
            widget.historyService.isLoading && !widget.historyService.isLoaded;
        final predictionOptions = _availablePredictionFilters(allRecords);

        final effectivePredictionFilter =
            predictionOptions.contains(_predictionFilter)
                ? _predictionFilter
                : 'ALL';
        if (effectivePredictionFilter != _predictionFilter) {
          _predictionFilter = 'ALL';
        }

        final filteredRecords = _applyFilters(allRecords);
        final hasActiveFilters = _searchController.text.trim().isNotEmpty ||
            _typeFilter != _TypeFilter.all ||
            _predictionFilter != 'ALL';

        return SingleChildScrollView(
          padding: const EdgeInsets.all(26),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1250),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Local Persistent Logs',
                    style: TextStyle(color: AppColors.muted, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Scan History',
                        style: TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      CyberButtonMotion(
                        enabled: allRecords.isNotEmpty,
                        glowColor: AppColors.red,
                        child: OutlinedButton.icon(
                          onPressed:
                              allRecords.isEmpty ? null : _confirmClearAll,
                          icon: const Icon(
                            Icons.delete_sweep_rounded,
                            size: CyberIconSize.md,
                          ),
                          label: const Text('Clear All'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.red,
                            disabledForegroundColor: AppColors.muted,
                            backgroundColor: AppColors.surface
                                .withValues(alpha: 0.55),
                            side: BorderSide(
                              color: allRecords.isEmpty
                                  ? AppColors.border
                                  : AppColors.red.withValues(alpha: 0.45),
                            ),
                            overlayColor:
                                AppColors.red.withValues(alpha: 0.08),
                            animationDuration: CyberMotion.fast,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Browse, search, filter, and inspect saved phishing and transaction fraud scans.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 24),
                  PanelCard(
                    accentColor: AppColors.acidLime,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth > 680;
                            final searchWidth = isWide
                                ? constraints.maxWidth * 0.62
                                : constraints.maxWidth;
                            final dropdownWidth = isWide
                                ? constraints.maxWidth * 0.35
                                : constraints.maxWidth;

                            return Wrap(
                              spacing: 14,
                              runSpacing: 14,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                SizedBox(
                                  width: searchWidth,
                                  child: TextField(
                                    controller: _searchController,
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                      hintText:
                                          'Search by URL, transaction type, amount, or prediction...',
                                      hintStyle: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 13,
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        color: AppColors.green,
                                      ),
                                      suffixIcon: _searchController.text.isEmpty
                                          ? null
                                          : IconButton(
                                              tooltip: 'Clear search',
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(() {});
                                              },
                                              icon: const Icon(
                                                Icons.clear_rounded,
                                                color: AppColors.muted,
                                                size: 18,
                                              ),
                                            ),
                                      filled: true,
                                      fillColor: AppColors.surface,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 14,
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
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: dropdownWidth,
                                  child: DropdownButtonFormField<String>(
                                    key: ValueKey(_predictionFilter),
                                    initialValue: _predictionFilter,
                                    isExpanded: true,
                                    dropdownColor: AppColors.card,
                                    decoration: InputDecoration(
                                      labelText: 'Prediction Filter',
                                      labelStyle: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 12,
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.filter_list_rounded,
                                        color: AppColors.green,
                                        size: 20,
                                      ),
                                      filled: true,
                                      fillColor: AppColors.surface,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 14,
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
                                    ),
                                    items: predictionOptions
                                        .map(
                                          (value) => DropdownMenuItem<String>(
                                            value: value,
                                            child: Text(
                                              value == 'ALL'
                                                  ? 'All Predictions'
                                                  : value,
                                              style: const TextStyle(
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (value) {
                                      if (value == null) return;
                                      setState(() => _predictionFilter = value);
                                    },
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _TypeFilterChip(
                              label: 'All',
                              selected: _typeFilter == _TypeFilter.all,
                              onTap: () => setState(
                                () => _typeFilter = _TypeFilter.all,
                              ),
                            ),
                            _TypeFilterChip(
                              label: 'Phishing',
                              selected: _typeFilter == _TypeFilter.phishing,
                              onTap: () => setState(
                                () => _typeFilter = _TypeFilter.phishing,
                              ),
                            ),
                            _TypeFilterChip(
                              label: 'Transaction',
                              selected: _typeFilter == _TypeFilter.transaction,
                              onTap: () => setState(
                                () => _typeFilter = _TypeFilter.transaction,
                              ),
                            ),
                            if (hasActiveFilters)
                              TextButton.icon(
                                onPressed: _resetFilters,
                                icon: const Icon(Icons.close_rounded, size: 16),
                                label: const Text(
                                  'Reset Filters',
                                  style: TextStyle(fontSize: 12),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.orange,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const SectionHeading(title: 'Saved Scans'),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          '${filteredRecords.length}',
                          style: const TextStyle(
                            color: AppColors.green,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (isLoading)
                    const PanelCard(
                      accentColor: AppColors.acidLime,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 30),
                        child: Center(
                          child: CyberSpinner(
                            size: 24,
                            color: AppColors.acidLime,
                            strokeWidth: 2.4,
                          ),
                        ),
                      ),
                    )
                  else if (allRecords.isEmpty)
                    PanelCard(
                      accentColor: AppColors.acidLime,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 220),
                        child: SizedBox(
                          width: double.infinity,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const CyberIconBadge(
                                icon: Icons.history_rounded,
                                color: AppColors.muted,
                                size: 62,
                                iconSize: 30,
                                borderRadius: CyberRadii.lg,
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'No scan history yet',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 520),
                                child: const Text(
                                  'Completed phishing URL scans and transaction fraud checks will be saved here automatically.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 13,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (filteredRecords.isEmpty)
                    PanelCard(
                      accentColor: AppColors.orange,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const CyberIconBadge(
                              icon: Icons.search_off_rounded,
                              color: AppColors.muted,
                              size: 58,
                              iconSize: 28,
                              borderRadius: CyberRadii.lg,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No matching records',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Try adjusting your search query or filters.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextButton.icon(
                              onPressed: _resetFilters,
                              icon: const Icon(Icons.refresh_rounded, size: 17),
                              label: const Text('Reset Filters'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Column(
                      children: filteredRecords.map((record) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _HistoryRecordCard(
                            record: record,
                            formattedTime: _formatDateTime(record.timestamp),
                            onTap: () => _showRecordDetails(record),
                            onDelete: () => _deleteRecord(record),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TypeFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypeFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.green.withValues(alpha: 0.18),
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? AppColors.green : AppColors.border,
      ),
      labelStyle: TextStyle(
        color: selected ? AppColors.green : AppColors.muted,
        fontSize: 12,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
      showCheckmark: false,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }
}

class _HistoryRecordCard extends StatelessWidget {
  final ScanHistoryRecord record;
  final String formattedTime;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _HistoryRecordCard({
    required this.record,
    required this.formattedTime,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPhishing = record.scanType == ScanType.phishing;
    final typeColor = isPhishing ? AppColors.blue : AppColors.orange;
    final typeIcon =
        isPhishing ? Icons.link_rounded : Icons.account_balance_rounded;
    final predictionColor =
        record.isSafePrediction ? AppColors.green : AppColors.red;

    return CyberInteractiveCard(
      onTap: onTap,
      hoverBorderColor: typeColor.withValues(alpha: 0.45),
      padding: const EdgeInsets.all(18),
      borderRadius: 16,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CyberIconBadge(
            icon: typeIcon,
            color: typeColor,
            size: 44,
            iconSize: CyberIconSize.xl,
            borderRadius: CyberRadii.md,
            elevated: true,
          ),
          const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          record.scanType.label,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: predictionColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: predictionColor.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            record.prediction,
                            style: TextStyle(
                              color: predictionColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      record.displaySubtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          formattedTime,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete record',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.muted,
                  size: 20,
                ),
              ),
        ],
      ),
    );
  }
}

class _RecordDetailsDialog extends StatelessWidget {
  final ScanHistoryRecord record;

  const _RecordDetailsDialog({required this.record});

  String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final year = local.year.toString().padLeft(4, '0');
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    final second = local.second.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute:$second';
  }

  String _percent(double value) => '${(value * 100).toStringAsFixed(2)}%';

  @override
  Widget build(BuildContext context) {
    final predictionColor =
        record.isSafePrediction ? AppColors.green : AppColors.red;

    return Dialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${record.scanType.label} Scan Details',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatDateTime(record.timestamp),
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.border, height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Prediction',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: predictionColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: predictionColor.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            record.prediction,
                            style: TextStyle(
                              color: predictionColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (record.scanType == ScanType.phishing)
                      _buildPhishingDetails()
                    else
                      _buildTransactionDetails(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhishingDetails() {
    final phishing = record.phishingResponse;
    final url = record.inputData['url']?.toString() ?? phishing?.url ?? '-';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
          child: SelectableText(url, style: const TextStyle(fontSize: 13)),
        ),
        if (phishing != null) ...[
          const SizedBox(height: 16),
          _DetailRow(
            label: 'Phishing Probability',
            value: _percent(phishing.phishingProbability),
            valueColor:
                record.isSafePrediction ? AppColors.green : AppColors.red,
          ),
          _DetailRow(
            label: 'Detection Threshold',
            value: _percent(phishing.threshold),
            valueColor: AppColors.blue,
          ),
          const SizedBox(height: 14),
          _NoteBox(note: phishing.note),
        ],
      ],
    );
  }

  Widget _buildTransactionDetails() {
    final tx = record.transactionResponse;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Original Input',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              _DetailRow(
                label: 'Step',
                value: record.inputData['step']?.toString() ?? '-',
              ),
              _DetailRow(
                label: 'Type',
                value: record.inputData['type']?.toString() ?? '-',
              ),
              _DetailRow(
                label: 'Amount',
                value: record.inputData['amount']?.toString() ?? '-',
              ),
              _DetailRow(
                label: 'Old Balance Origin',
                value: record.inputData['oldbalanceOrg']?.toString() ?? '-',
              ),
              _DetailRow(
                label: 'New Balance Origin',
                value: record.inputData['newbalanceOrig']?.toString() ?? '-',
              ),
              _DetailRow(
                label: 'Old Balance Destination',
                value: record.inputData['oldbalanceDest']?.toString() ?? '-',
              ),
              _DetailRow(
                label: 'New Balance Destination',
                value: record.inputData['newbalanceDest']?.toString() ?? '-',
              ),
            ],
          ),
        ),
        if (tx != null) ...[
          const SizedBox(height: 18),
          const Text(
            'Model Results',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...[
            TransactionResponse.decisionTreeKey,
            TransactionResponse.randomForestKey,
            TransactionResponse.xgboostKey,
          ].map((modelName) {
            final modelResult = tx.results[modelName];
            if (modelResult == null) {
              return const SizedBox.shrink();
            }

            final isFraud = modelResult.prediction.toUpperCase() == 'FRAUD';
            final color = isFraud ? AppColors.red : AppColors.green;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          modelName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        modelResult.prediction,
                        style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _DetailRow(
                    label: 'Fraud Probability',
                    value: _percent(modelResult.fraudProbability),
                    valueColor: color,
                  ),
                  _DetailRow(
                    label: 'Threshold',
                    value: _percent(modelResult.threshold),
                    valueColor: AppColors.blue,
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          _NoteBox(note: tx.note),
        ],
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteBox extends StatelessWidget {
  final String note;

  const _NoteBox({required this.note});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.orange, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              note,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
