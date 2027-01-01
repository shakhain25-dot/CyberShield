import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/scan_history_record.dart';
import '../models/transaction_response.dart';
import '../services/scan_history_service.dart';
import '../widgets/cyber_controls.dart';

class AnalyticsScreen extends StatelessWidget {
  final ScanHistoryService historyService;

  const AnalyticsScreen({
    super.key,
    required this.historyService,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: historyService,
      builder: (context, _) {
        final records = historyService.records;
        final isLoading =
            historyService.isLoading && !historyService.isLoaded;
        final snapshot = _AnalyticsSnapshot.fromRecords(records);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(26),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1250),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Security Insights & Trends',
                    style: TextStyle(color: AppColors.muted, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Analytics',
                    style: TextStyle(fontSize: 29, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Live statistics from your saved scans alongside verified offline test-set reference benchmarks.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 24),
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
                  else ...[
                    const _SectionHeaderWithTag(
                      title: 'Live Scan Analytics',
                      tag: 'SAVED HISTORY',
                      tagColor: AppColors.green,
                    ),
                    const SizedBox(height: 14),
                    _KpiGrid(snapshot: snapshot),
                    const SizedBox(height: 24),
                    if (snapshot.totalScans == 0)
                      const _EmptyLiveAnalyticsCard()
                    else ...[
                      _DistributionRow(snapshot: snapshot),
                      const SizedBox(height: 24),
                      _TrendChartCard(days: snapshot.lastSevenDays),
                      const SizedBox(height: 24),
                      _LiveModelComparisonCard(snapshot: snapshot),
                      if (snapshot.transactionScans > 0) ...[
                        const SizedBox(height: 24),
                        _TransactionTypeBreakdownCard(
                          counts: snapshot.transactionTypeCounts,
                          totalTransactions: snapshot.transactionScans,
                        ),
                      ],
                      const SizedBox(height: 24),
                      _RecentActivityCard(records: snapshot.recentRecords),
                    ],
                    const SizedBox(height: 30),
                    const _SectionHeaderWithTag(
                      title: 'Offline Test-Set Reference Metrics',
                      tag: 'OFFLINE BENCHMARK',
                      tagColor: AppColors.blue,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Static evaluation results recorded from held-out academic test datasets. These are separate from your live scan statistics above.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const _OfflineReferenceSection(),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Data Aggregation (Pure Dart, computed strictly from ScanHistoryRecord list)
// ---------------------------------------------------------------------------

class _DailyTrendPoint {
  final DateTime date;
  final String label;
  final int safeCount;
  final int threatCount;

  const _DailyTrendPoint({
    required this.date,
    required this.label,
    required this.safeCount,
    required this.threatCount,
  });

  int get total => safeCount + threatCount;
}

class _LiveModelStats {
  final String modelName;
  final int evaluatedCount;
  final int fraudCount;
  final int normalCount;
  final double averageFraudProbability;

  const _LiveModelStats({
    required this.modelName,
    required this.evaluatedCount,
    required this.fraudCount,
    required this.normalCount,
    required this.averageFraudProbability,
  });
}

class _AnalyticsSnapshot {
  static const List<String> transactionTypes = [
    'CASH_IN',
    'CASH_OUT',
    'DEBIT',
    'PAYMENT',
    'TRANSFER',
  ];

  static const List<String> modelKeys = [
    TransactionResponse.decisionTreeKey,
    TransactionResponse.randomForestKey,
    TransactionResponse.xgboostKey,
  ];

  final int totalScans;
  final int phishingScans;
  final int transactionScans;
  final int detectedThreats;
  final int legitimatePhishingCount;
  final int flaggedPhishingCount;
  final int phishingProbCount;
  final double averagePhishingProbability;
  final int normalTransactionCount;
  final int fraudTransactionCount;
  final Map<String, int> transactionTypeCounts;
  final List<_LiveModelStats> modelStats;
  final int consensusTotal;
  final int consensusAgreed;
  final List<_DailyTrendPoint> lastSevenDays;
  final List<ScanHistoryRecord> recentRecords;

  const _AnalyticsSnapshot({
    required this.totalScans,
    required this.phishingScans,
    required this.transactionScans,
    required this.detectedThreats,
    required this.legitimatePhishingCount,
    required this.flaggedPhishingCount,
    required this.phishingProbCount,
    required this.averagePhishingProbability,
    required this.normalTransactionCount,
    required this.fraudTransactionCount,
    required this.transactionTypeCounts,
    required this.modelStats,
    required this.consensusTotal,
    required this.consensusAgreed,
    required this.lastSevenDays,
    required this.recentRecords,
  });

  double get threatRate =>
      totalScans == 0 ? 0.0 : detectedThreats / totalScans;

  factory _AnalyticsSnapshot.fromRecords(List<ScanHistoryRecord> records) {
    final sorted = List<ScanHistoryRecord>.from(records)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    int phishingScans = 0;
    int transactionScans = 0;
    int detectedThreats = 0;
    int legitimatePhishing = 0;
    int flaggedPhishing = 0;
    double phishingProbSum = 0;
    int phishingProbCount = 0;
    int normalTransactions = 0;
    int fraudTransactions = 0;

    final typeCounts = <String, int>{
      for (final type in transactionTypes) type: 0,
    };

    final modelEvaluated = <String, int>{
      for (final key in modelKeys) key: 0,
    };
    final modelFraud = <String, int>{
      for (final key in modelKeys) key: 0,
    };
    final modelNormal = <String, int>{
      for (final key in modelKeys) key: 0,
    };
    final modelProbSum = <String, double>{
      for (final key in modelKeys) key: 0.0,
    };

    int consensusTotal = 0;
    int consensusAgreed = 0;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dailySafe = <DateTime, int>{};
    final dailyThreat = <DateTime, int>{};
    for (int i = 6; i >= 0; i--) {
      final day = DateTime(today.year, today.month, today.day - i);
      dailySafe[day] = 0;
      dailyThreat[day] = 0;
    }

    for (final record in sorted) {
      final isSafe = record.isSafePrediction;
      if (!isSafe) {
        detectedThreats += 1;
      }

      final localTs = record.timestamp.toLocal();
      final dayKey = DateTime(localTs.year, localTs.month, localTs.day);
      if (dailySafe.containsKey(dayKey)) {
        if (isSafe) {
          dailySafe[dayKey] = dailySafe[dayKey]! + 1;
        } else {
          dailyThreat[dayKey] = dailyThreat[dayKey]! + 1;
        }
      }

      if (record.scanType == ScanType.phishing) {
        phishingScans += 1;
        if (isSafe) {
          legitimatePhishing += 1;
        } else {
          flaggedPhishing += 1;
        }

        final phishingResponse = record.phishingResponse;
        if (phishingResponse != null) {
          phishingProbSum += phishingResponse.phishingProbability;
          phishingProbCount += 1;
        }
      } else {
        transactionScans += 1;
        if (isSafe) {
          normalTransactions += 1;
        } else {
          fraudTransactions += 1;
        }

        final txType = record.inputData['type']?.toString().toUpperCase();
        if (txType != null && txType.isNotEmpty) {
          typeCounts[txType] = (typeCounts[txType] ?? 0) + 1;
        }

        final txResponse = record.transactionResponse;
        if (txResponse != null) {
          final seenLabels = <String>[];
          for (final key in modelKeys) {
            final modelResult = txResponse.results[key];
            if (modelResult == null) continue;

            modelEvaluated[key] = modelEvaluated[key]! + 1;
            modelProbSum[key] =
                modelProbSum[key]! + modelResult.fraudProbability;

            final normalizedPred = modelResult.prediction.toUpperCase();
            seenLabels.add(normalizedPred);
            if (normalizedPred == 'FRAUD') {
              modelFraud[key] = modelFraud[key]! + 1;
            } else {
              modelNormal[key] = modelNormal[key]! + 1;
            }
          }

          if (seenLabels.length == modelKeys.length) {
            consensusTotal += 1;
            if (seenLabels.toSet().length == 1) {
              consensusAgreed += 1;
            }
          }
        }
      }
    }

    final modelStats = modelKeys.map((key) {
      final count = modelEvaluated[key]!;
      return _LiveModelStats(
        modelName: key,
        evaluatedCount: count,
        fraudCount: modelFraud[key]!,
        normalCount: modelNormal[key]!,
        averageFraudProbability: count == 0 ? 0.0 : modelProbSum[key]! / count,
      );
    }).toList();

    final trendPoints = <_DailyTrendPoint>[];
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    for (int i = 6; i >= 0; i--) {
      final day = DateTime(today.year, today.month, today.day - i);
      trendPoints.add(
        _DailyTrendPoint(
          date: day,
          label: '${weekdays[day.weekday - 1]}\n${day.month}/${day.day}',
          safeCount: dailySafe[day] ?? 0,
          threatCount: dailyThreat[day] ?? 0,
        ),
      );
    }

    return _AnalyticsSnapshot(
      totalScans: sorted.length,
      phishingScans: phishingScans,
      transactionScans: transactionScans,
      detectedThreats: detectedThreats,
      legitimatePhishingCount: legitimatePhishing,
      flaggedPhishingCount: flaggedPhishing,
      phishingProbCount: phishingProbCount,
      averagePhishingProbability:
          phishingProbCount == 0 ? 0.0 : phishingProbSum / phishingProbCount,
      normalTransactionCount: normalTransactions,
      fraudTransactionCount: fraudTransactions,
      transactionTypeCounts: typeCounts,
      modelStats: modelStats,
      consensusTotal: consensusTotal,
      consensusAgreed: consensusAgreed,
      lastSevenDays: trendPoints,
      recentRecords: sorted.take(5).toList(),
    );
  }
}

// ---------------------------------------------------------------------------
// Section Header & KPI Cards
// ---------------------------------------------------------------------------

class _SectionHeaderWithTag extends StatelessWidget {
  final String title;
  final String tag;
  final Color tagColor;

  const _SectionHeaderWithTag({
    required this.title,
    required this.tag,
    required this.tagColor,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SectionHeading(title: title),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: tagColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tagColor.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: tagColor.withValues(alpha: 0.1),
                blurRadius: 12,
                offset: const Offset(0, 4),
                spreadRadius: -4,
              ),
            ],
          ),
          child: Text(
            tag,
            style: TextStyle(
              color: tagColor,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
        ),
      ],
    );
  }
}

class _KpiGrid extends StatelessWidget {
  final _AnalyticsSnapshot snapshot;

  const _KpiGrid({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    final threatPercent = '${(snapshot.threatRate * 100).toStringAsFixed(1)}%';

    return LayoutBuilder(
      builder: (context, constraints) {
        final int count;
        if (constraints.maxWidth > 920) {
          count = 4;
        } else if (constraints.maxWidth > 520) {
          count = 2;
        } else {
          count = 1;
        }
        final width = (constraints.maxWidth - (count - 1) * 14) / count;

        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            SizedBox(
              width: width,
              child: StatCard(
                title: 'Total Scans',
                value: snapshot.totalScans.toString().padLeft(2, '0'),
                subtitle: 'Saved locally',
                icon: Icons.radar_rounded,
                color: AppColors.green,
              ),
            ),
            SizedBox(
              width: width,
              child: StatCard(
                title: 'Phishing Scans',
                value: snapshot.phishingScans.toString().padLeft(2, '0'),
                subtitle: 'URL CNN checks',
                icon: Icons.link_rounded,
                color: AppColors.blue,
              ),
            ),
            SizedBox(
              width: width,
              child: StatCard(
                title: 'Transaction Scans',
                value: snapshot.transactionScans.toString().padLeft(2, '0'),
                subtitle: '3-model checks',
                icon: Icons.account_balance_rounded,
                color: AppColors.orange,
              ),
            ),
            SizedBox(
              width: width,
              child: StatCard(
                title: 'Detected Threats',
                value: snapshot.detectedThreats.toString().padLeft(2, '0'),
                subtitle: snapshot.totalScans == 0
                    ? 'No scans yet'
                    : '$threatPercent of all scans',
                icon: Icons.warning_amber_rounded,
                color: AppColors.red,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EmptyLiveAnalyticsCard extends StatelessWidget {
  const _EmptyLiveAnalyticsCard();

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      accentColor: AppColors.blue,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 220),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const CyberIconBadge(
                icon: Icons.analytics_outlined,
                color: AppColors.muted,
                size: 60,
                iconSize: 29,
                borderRadius: CyberRadii.lg,
              ),
              const SizedBox(height: 12),
              const Text(
                'No live scan data yet',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: const Text(
                  'Run a phishing URL check or transaction fraud analysis to populate charts, trends, and model comparison statistics automatically.',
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
    );
  }
}

// ---------------------------------------------------------------------------
// Distribution Donut Charts (CustomPainter)
// ---------------------------------------------------------------------------

class _DistributionRow extends StatelessWidget {
  final _AnalyticsSnapshot snapshot;

  const _DistributionRow({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth > 760 ? 2 : 1;
        final width = (constraints.maxWidth - (count - 1) * 16) / count;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: width,
              child: _DonutDistributionCard(
                title: 'Phishing URL Results',
                safeLabel: 'LEGITIMATE',
                safeCount: snapshot.legitimatePhishingCount,
                threatLabel: 'PHISHING',
                threatCount: snapshot.flaggedPhishingCount,
                totalCount: snapshot.phishingScans,
                emptyMessage: 'No phishing URL scans recorded yet.',
                footerText: snapshot.phishingProbCount == 0
                    ? null
                    : 'Avg phishing risk score: ${(snapshot.averagePhishingProbability * 100).toStringAsFixed(2)}%',
              ),
            ),
            SizedBox(
              width: width,
              child: _DonutDistributionCard(
                title: 'Transaction Fraud Results',
                safeLabel: 'NORMAL',
                safeCount: snapshot.normalTransactionCount,
                threatLabel: 'FRAUD',
                threatCount: snapshot.fraudTransactionCount,
                totalCount: snapshot.transactionScans,
                emptyMessage: 'No transaction scans recorded yet.',
                footerText: snapshot.transactionScans == 0
                    ? null
                    : 'Marked FRAUD when any of the 3 models flags a transaction.',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DonutDistributionCard extends StatelessWidget {
  final String title;
  final String safeLabel;
  final int safeCount;
  final String threatLabel;
  final int threatCount;
  final int totalCount;
  final String emptyMessage;
  final String? footerText;

  const _DonutDistributionCard({
    required this.title,
    required this.safeLabel,
    required this.safeCount,
    required this.threatLabel,
    required this.threatCount,
    required this.totalCount,
    required this.emptyMessage,
    this.footerText,
  });

  @override
  Widget build(BuildContext context) {
    final safePct = totalCount == 0 ? 0.0 : (safeCount / totalCount) * 100;
    final threatPct = totalCount == 0 ? 0.0 : (threatCount / totalCount) * 100;

    return PanelCard(
      accentColor: AppColors.blue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 18),
          if (totalCount == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  emptyMessage,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 330;
                final donut = SizedBox(
                  height: 132,
                  width: 132,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: CyberMotion.effective(
                      context,
                      const Duration(milliseconds: 720),
                    ),
                    curve: CyberMotion.easeOut,
                    builder: (context, progress, child) {
                      return CustomPaint(
                        painter: _DonutChartPainter(
                          safeCount: safeCount,
                          threatCount: threatCount,
                          safeColor: AppColors.green,
                          threatColor: AppColors.red,
                          trackColor: AppColors.surface,
                          progress: progress,
                        ),
                        child: child,
                      );
                    },
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$totalCount',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const Text(
                            'scans',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );

                final legend = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _LegendStatRow(
                      color: AppColors.green,
                      label: safeLabel,
                      count: safeCount,
                      percentText: '${safePct.toStringAsFixed(1)}%',
                    ),
                    const SizedBox(height: 14),
                    _LegendStatRow(
                      color: AppColors.red,
                      label: threatLabel,
                      count: threatCount,
                      percentText: '${threatPct.toStringAsFixed(1)}%',
                    ),
                  ],
                );

                if (isCompact) {
                  return Column(
                    children: [
                      Center(child: donut),
                      const SizedBox(height: 16),
                      legend,
                    ],
                  );
                }

                return Row(
                  children: [
                    donut,
                    const SizedBox(width: 24),
                    Expanded(child: legend),
                  ],
                );
              },
            ),
          if (footerText != null) ...[
            const Divider(color: AppColors.border, height: 26),
            Text(
              footerText!,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendStatRow extends StatelessWidget {
  final Color color;
  final String label;
  final int count;
  final String percentText;

  const _LegendStatRow({
    required this.color,
    required this.label,
    required this.count,
    required this.percentText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 10,
          width: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          '$count ($percentText)',
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final int safeCount;
  final int threatCount;
  final Color safeColor;
  final Color threatColor;
  final Color trackColor;
  final double progress;

  const _DonutChartPainter({
    required this.safeCount,
    required this.threatCount,
    required this.safeColor,
    required this.threatColor,
    required this.trackColor,
    this.progress = 1,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 16.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle inner depth ring.
    canvas.drawCircle(
      center,
      radius - strokeWidth / 2 - 3,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.22),
          ],
          stops: const [0.72, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.035)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final total = safeCount + threatCount;
    if (total <= 0) return;

    final t = progress.clamp(0.0, 1.0).toDouble();
    final startAngle = -math.pi / 2;
    final safeSweep = (safeCount / total) * 2 * math.pi * t;
    final threatSweep = (threatCount / total) * 2 * math.pi * t;

    if (safeCount > 0 && safeSweep > 0) {
      final safePaint = Paint()
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + math.max(safeSweep, 0.001),
          colors: [
            Color.lerp(safeColor, Colors.white, 0.24)!,
            safeColor,
          ],
          transform: GradientRotation(startAngle),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = safeSweep >= 2 * math.pi - 0.0001
            ? StrokeCap.round
            : StrokeCap.butt;
      canvas.drawArc(rect, startAngle, safeSweep, false, safePaint);
    }

    if (threatCount > 0 && threatSweep > 0) {
      final threatPaint = Paint()
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + math.max(threatSweep, 0.001),
          colors: [
            Color.lerp(threatColor, Colors.white, 0.2)!,
            threatColor,
          ],
          transform: GradientRotation(startAngle + safeSweep),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = safeSweep + threatSweep >= 2 * math.pi - 0.0001
            ? StrokeCap.round
            : StrokeCap.butt;
      canvas.drawArc(
        rect,
        startAngle + safeSweep,
        threatSweep,
        false,
        threatPaint,
      );
    }

    // Fine specular arc on the outer edge for depth.
    if (t > 0.35) {
      final sheen = (t - 0.35) / 0.65;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius + strokeWidth / 2 - 1.5),
        startAngle,
        (safeSweep + threatSweep) * sheen,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.safeCount != safeCount ||
        oldDelegate.threatCount != threatCount ||
        oldDelegate.safeColor != safeColor ||
        oldDelegate.threatColor != threatColor ||
        oldDelegate.progress != progress;
  }
}

// ---------------------------------------------------------------------------
// 7-Day Trend Bar Chart (CustomPainter)
// ---------------------------------------------------------------------------

class _TrendChartCard extends StatelessWidget {
  final List<_DailyTrendPoint> days;

  const _TrendChartCard({required this.days});

  @override
  Widget build(BuildContext context) {
    final totalLastWeek = days.fold<int>(0, (sum, day) => sum + day.total);

    return PanelCard(
      accentColor: AppColors.acidLime,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Last 7 Days Scan Activity',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$totalLastWeek scan${totalLastWeek == 1 ? '' : 's'} recorded over the past 7 days',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MiniLegendDot(color: AppColors.green, label: 'Safe'),
                  SizedBox(width: 14),
                  _MiniLegendDot(color: AppColors.red, label: 'Threat'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 170,
            width: double.infinity,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: CyberMotion.effective(
                context,
                const Duration(milliseconds: 760),
              ),
              curve: CyberMotion.easeOut,
              builder: (context, progress, _) {
                return CustomPaint(
                  painter: _TrendBarChartPainter(
                    days: days,
                    safeColor: AppColors.green,
                    threatColor: AppColors.red,
                    gridColor: AppColors.border,
                    progress: progress,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: days.map((day) {
              return Expanded(
                child: Column(
                  children: [
                    Text(
                      '${day.total}',
                      style: TextStyle(
                        color: day.total > 0 ? Colors.white : AppColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      day.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _MiniLegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _MiniLegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 8,
          width: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ],
    );
  }
}

class _TrendBarChartPainter extends CustomPainter {
  final List<_DailyTrendPoint> days;
  final Color safeColor;
  final Color threatColor;
  final Color gridColor;
  final double progress;

  const _TrendBarChartPainter({
    required this.days,
    required this.safeColor,
    required this.threatColor,
    required this.gridColor,
    this.progress = 1,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;

    final maxTotal = days.fold<int>(
      1,
      (maxValue, day) => day.total > maxValue ? day.total : maxValue,
    );

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.5)
      ..strokeWidth = 1;

    const gridLines = 3;
    for (int i = 0; i <= gridLines; i++) {
      final y = (size.height / gridLines) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / days.length;
    final barWidth = math.min(34.0, slotWidth * 0.48);
    final graphHeight = size.height - 6;
    final t = progress.clamp(0.0, 1.0).toDouble();

    for (int i = 0; i < days.length; i++) {
      final day = days[i];
      if (day.total == 0) continue;

      final staggered =
          ((t * 1.35) - (i / days.length) * 0.35).clamp(0.0, 1.0).toDouble();
      final eased = Curves.easeOutCubic.transform(staggered);
      if (eased <= 0) continue;

      final centerX = slotWidth * i + slotWidth / 2;
      final left = centerX - barWidth / 2;
      final safeHeight = (day.safeCount / maxTotal) * graphHeight * eased;
      final threatHeight = (day.threatCount / maxTotal) * graphHeight * eased;

      double currentBottom = size.height;

      if (day.safeCount > 0 && safeHeight > 0) {
        final safeRect = RRect.fromRectAndCorners(
          Rect.fromLTWH(left, currentBottom - safeHeight, barWidth, safeHeight),
          topLeft: day.threatCount == 0
              ? const Radius.circular(6)
              : Radius.zero,
          topRight: day.threatCount == 0
              ? const Radius.circular(6)
              : Radius.zero,
        );
        // Soft glow under the bar.
        canvas.drawRRect(
          safeRect,
          Paint()
            ..color = safeColor.withValues(alpha: 0.16)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
        canvas.drawRRect(
          safeRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(safeColor, Colors.white, 0.26)!,
                safeColor,
                safeColor.withValues(alpha: 0.72),
              ],
              stops: const [0.0, 0.55, 1.0],
            ).createShader(safeRect.outerRect),
        );
        currentBottom -= safeHeight;
      }

      if (day.threatCount > 0 && threatHeight > 0) {
        final threatRect = RRect.fromRectAndCorners(
          Rect.fromLTWH(
            left,
            currentBottom - threatHeight,
            barWidth,
            threatHeight,
          ),
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        );
        canvas.drawRRect(
          threatRect,
          Paint()
            ..color = threatColor.withValues(alpha: 0.18)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
        canvas.drawRRect(
          threatRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(threatColor, Colors.white, 0.22)!,
                threatColor,
                threatColor.withValues(alpha: 0.72),
              ],
              stops: const [0.0, 0.55, 1.0],
            ).createShader(threatRect.outerRect),
        );
        // Small highlight cap on the top of the bar.
        canvas.drawLine(
          Offset(left + 4, currentBottom - threatHeight + 1.5),
          Offset(left + barWidth - 4, currentBottom - threatHeight + 1.5),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.26)
            ..strokeWidth = 1
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrendBarChartPainter oldDelegate) {
    return oldDelegate.days != days || oldDelegate.progress != progress;
  }
}

// ---------------------------------------------------------------------------
// Live Transaction Model Comparison
// ---------------------------------------------------------------------------

class _LiveModelComparisonCard extends StatelessWidget {
  final _AnalyticsSnapshot snapshot;

  const _LiveModelComparisonCard({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    final hasAnyModelData =
        snapshot.modelStats.any((stat) => stat.evaluatedCount > 0);
    final agreementPct = snapshot.consensusTotal == 0
        ? null
        : (snapshot.consensusAgreed / snapshot.consensusTotal) * 100;

    return PanelCard(
      accentColor: AppColors.orange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Live Transaction Model Prediction Comparison',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              if (agreementPct != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.blue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.blue.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    'All-3 Agreement: ${agreementPct.toStringAsFixed(1)}% (${snapshot.consensusAgreed}/${snapshot.consensusTotal})',
                    style: const TextStyle(
                      color: AppColors.blue,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Prediction distribution across saved transaction scans. This reflects live model outputs, not ground-truth accuracy.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 18),
          if (!hasAnyModelData)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No transaction model predictions saved yet. Analyze a transaction to compare Decision Tree, Random Forest, and XGBoost outputs.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            )
          else
            Column(
              children: snapshot.modelStats.map((stat) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _ModelLiveStatRow(stat: stat),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _ModelLiveStatRow extends StatelessWidget {
  final _LiveModelStats stat;

  const _ModelLiveStatRow({required this.stat});

  @override
  Widget build(BuildContext context) {
    final hasData = stat.evaluatedCount > 0;
    final avgProbPct =
        '${(stat.averageFraudProbability * 100).toStringAsFixed(2)}%';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CyberRadii.md),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF15191F), AppColors.surface],
        ),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 12,
            offset: Offset(0, 5),
            spreadRadius: -5,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                stat.modelName,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                hasData
                    ? '${stat.normalCount} Normal • ${stat.fraudCount} Fraud • Avg risk $avgProbPct'
                    : 'No saved results',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
          if (hasData) ...[
            const SizedBox(height: 10),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: CyberMotion.effective(
                context,
                const Duration(milliseconds: 620),
              ),
              curve: CyberMotion.easeOut,
              builder: (context, progress, _) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 10,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _SplitBarPainter(
                        leftCount: stat.normalCount,
                        rightCount: stat.fraudCount,
                        leftColor: AppColors.green,
                        rightColor: AppColors.red,
                        trackColor: AppColors.card,
                        progress: progress,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _SplitBarPainter extends CustomPainter {
  final int leftCount;
  final int rightCount;
  final Color leftColor;
  final Color rightColor;
  final Color trackColor;
  final double progress;

  const _SplitBarPainter({
    required this.leftCount,
    required this.rightCount,
    required this.leftColor,
    required this.rightColor,
    required this.trackColor,
    this.progress = 1,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final trackRect = Offset.zero & size;
    canvas.drawRect(
      trackRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF0C0E12), AppColors.card],
        ).createShader(trackRect),
    );

    final total = leftCount + rightCount;
    if (total <= 0) return;

    final t = progress.clamp(0.0, 1.0).toDouble();
    final leftWidth = (leftCount / total) * size.width * t;
    if (leftWidth > 0) {
      final leftRect = Rect.fromLTWH(0, 0, leftWidth, size.height);
      canvas.drawRect(
        leftRect,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Color.lerp(leftColor, Colors.white, 0.24)!,
              leftColor,
            ],
          ).createShader(leftRect),
      );
    }

    final rightWidth = size.width * t - leftWidth;
    if (rightWidth > 0) {
      final rightRect = Rect.fromLTWH(leftWidth, 0, rightWidth, size.height);
      canvas.drawRect(
        rightRect,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Color.lerp(rightColor, Colors.white, 0.2)!,
              rightColor,
            ],
          ).createShader(rightRect),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SplitBarPainter oldDelegate) {
    return oldDelegate.leftCount != leftCount ||
        oldDelegate.rightCount != rightCount ||
        oldDelegate.progress != progress;
  }
}

// ---------------------------------------------------------------------------
// Transaction Type Breakdown
// ---------------------------------------------------------------------------

class _TransactionTypeBreakdownCard extends StatelessWidget {
  final Map<String, int> counts;
  final int totalTransactions;

  const _TransactionTypeBreakdownCard({
    required this.counts,
    required this.totalTransactions,
  });

  @override
  Widget build(BuildContext context) {
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return PanelCard(
      accentColor: AppColors.orange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Transaction Type Breakdown',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...entries.map((entry) {
            final ratio =
                totalTransactions == 0 ? 0.0 : entry.value / totalTransactions;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${entry.value} (${(ratio * 100).toStringAsFixed(1)}%)',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  CyberProgressBar(
                    value: ratio,
                    color: AppColors.orange,
                    height: 7,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Recent 5 Scan Activities
// ---------------------------------------------------------------------------

class _RecentActivityCard extends StatelessWidget {
  final List<ScanHistoryRecord> records;

  const _RecentActivityCard({required this.records});

  String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final year = local.year.toString().padLeft(4, '0');
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      accentColor: AppColors.acidLime,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Scan Activity',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Latest 5 saved scans',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          ...records.asMap().entries.map((entry) {
            final index = entry.key;
            final record = entry.value;
            final isPhishing = record.scanType == ScanType.phishing;
            final typeColor = isPhishing ? AppColors.blue : AppColors.orange;
            final predictionColor =
                record.isSafePrediction ? AppColors.green : AppColors.red;

            return Column(
              children: [
                if (index > 0)
                  const Divider(color: AppColors.border, height: 20),
                Row(
                  children: [
                    CyberIconBadge(
                      icon: isPhishing
                          ? Icons.link_rounded
                          : Icons.account_balance_rounded,
                      color: typeColor,
                      size: 36,
                      iconSize: CyberIconSize.md,
                      borderRadius: 10,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            record.displaySubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${record.scanType.label} • ${_formatDateTime(record.timestamp)}',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: predictionColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(16),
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
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Verified Offline Test-Set Reference Metrics
// Sources:
//   - models/transactions/final/final_transaction_model_results.csv
//   - models/transactions/final/model_metadata.json
//   - phishing_model_comparison.md
// ---------------------------------------------------------------------------

class _OfflineModelMetric {
  final String name;
  final String subtitle;
  final double precision;
  final double recall;
  final double f1;
  final double prAuc;
  final double rocAuc;

  const _OfflineModelMetric({
    required this.name,
    required this.subtitle,
    required this.precision,
    required this.recall,
    required this.f1,
    required this.prAuc,
    required this.rocAuc,
  });
}

class _OfflineReferenceSection extends StatelessWidget {
  const _OfflineReferenceSection();

  static const List<_OfflineModelMetric> _transactionMetrics = [
    _OfflineModelMetric(
      name: 'Decision Tree',
      subtitle: 'Threshold 0.99 • Integrated',
      precision: 0.3333,
      recall: 0.7308,
      f1: 0.4578,
      prAuc: 0.5196,
      rocAuc: 0.8839,
    ),
    _OfflineModelMetric(
      name: 'Random Forest',
      subtitle: 'Threshold 0.88 • Integrated',
      precision: 0.9474,
      recall: 0.6923,
      f1: 0.8000,
      prAuc: 0.8345,
      rocAuc: 0.9981,
    ),
    _OfflineModelMetric(
      name: 'XGBoost',
      subtitle: 'Threshold 0.92 • Integrated',
      precision: 0.7241,
      recall: 0.8077,
      f1: 0.7636,
      prAuc: 0.8407,
      rocAuc: 0.9981,
    ),
  ];

  static const List<_OfflineModelMetric> _phishingMetrics = [
    _OfflineModelMetric(
      name: 'CNN (PyTorch)',
      subtitle: 'Integrated in API',
      precision: 0.9913,
      recall: 0.9995,
      f1: 0.9954,
      prAuc: 1.0000,
      rocAuc: 0.9999,
    ),
    _OfflineModelMetric(
      name: 'Logistic Regression',
      subtitle: 'Offline experiment only',
      precision: 0.9917,
      recall: 0.9960,
      f1: 0.9938,
      prAuc: 0.9999,
      rocAuc: 0.9999,
    ),
    _OfflineModelMetric(
      name: 'KNN (TF-IDF + SVD)',
      subtitle: 'Offline experiment only',
      precision: 0.9975,
      recall: 0.9868,
      f1: 0.9921,
      prAuc: 0.9959,
      rocAuc: 0.9949,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth > 900 ? 2 : 1;
        final width = (constraints.maxWidth - (count - 1) * 16) / count;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: width,
              child: const _BenchmarkGroupCard(
                title: 'Transaction Fraud Models (Offline Test Set)',
                datasetNote:
                    'Source: final_transaction_model_results.csv • 20,000 test records (26 fraud cases) • 72/8/20 split.',
                metrics: _transactionMetrics,
                accentColor: AppColors.orange,
              ),
            ),
            SizedBox(
              width: width,
              child: const _BenchmarkGroupCard(
                title: 'Phishing Detection Models (Offline Test Set)',
                datasetNote:
                    'Source: phishing_model_comparison.md • 20,172 test URLs (0 domain overlap). Decision Tree & Random Forest phishing metrics are not recorded in the repo.',
                metrics: _phishingMetrics,
                accentColor: AppColors.blue,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BenchmarkGroupCard extends StatelessWidget {
  final String title;
  final String datasetNote;
  final List<_OfflineModelMetric> metrics;
  final Color accentColor;

  const _BenchmarkGroupCard({
    required this.title,
    required this.datasetNote,
    required this.metrics,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return PanelCard(
      accentColor: accentColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CyberIconBadge(
                icon: Icons.science_outlined,
                color: accentColor,
                size: 30,
                iconSize: CyberIconSize.sm,
                borderRadius: CyberRadii.sm,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            datasetNote,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ...metrics.map((metric) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _BenchmarkMetricCard(
                metric: metric,
                accentColor: accentColor,
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _BenchmarkMetricCard extends StatelessWidget {
  final _OfflineModelMetric metric;
  final Color accentColor;

  const _BenchmarkMetricCard({
    required this.metric,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final f1Percent = '${(metric.f1 * 100).toStringAsFixed(2)}%';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CyberRadii.md),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF15191F), AppColors.surface],
        ),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 12,
            offset: Offset(0, 5),
            spreadRadius: -5,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      metric.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metric.subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'F1 $f1Percent',
                style: TextStyle(
                  color: accentColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          CyberProgressBar(
            value: metric.f1.clamp(0.0, 1.0),
            color: accentColor,
            height: 6,
            backgroundColor: AppColors.card,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _MiniMetricChip(
                label: 'Precision',
                value: '${(metric.precision * 100).toStringAsFixed(2)}%',
              ),
              _MiniMetricChip(
                label: 'Recall',
                value: '${(metric.recall * 100).toStringAsFixed(2)}%',
              ),
              _MiniMetricChip(
                label: 'PR-AUC',
                value: metric.prAuc.toStringAsFixed(4),
              ),
              _MiniMetricChip(
                label: 'ROC-AUC',
                value: metric.rocAuc.toStringAsFixed(4),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniMetricChip extends StatelessWidget {
  final String label;
  final String value;

  const _MiniMetricChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label: $value',
      style: const TextStyle(color: AppColors.muted, fontSize: 11),
    );
  }
}
