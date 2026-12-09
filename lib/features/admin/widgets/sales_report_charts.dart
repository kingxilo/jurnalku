import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/models/transaction_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

class ChartBucket {
  final String label;
  final String fullLabel;
  final int amount;
  final int orderCount;
  final int cupCount;

  const ChartBucket({
    required this.label,
    required this.fullLabel,
    required this.amount,
    required this.orderCount,
    required this.cupCount,
  });
}

class CartBreakdownItem {
  final String cartName;
  final int amount;
  final int orderCount;
  final double share; // 0.0 - 1.0

  const CartBreakdownItem({
    required this.cartName,
    required this.amount,
    required this.orderCount,
    required this.share,
  });
}

class SalesChartAggregator {
  static const List<String> _dayNames = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static List<ChartBucket> buildTrendPoints(
    List<TransactionModel> transactions,
    String period, {
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();

    if (period == '7 Hari') {
      final startDay = DateTime(ref.year, ref.month, ref.day)
          .subtract(const Duration(days: 6));
      final amounts = List<int>.filled(7, 0);
      final orders = List<int>.filled(7, 0);
      final cups = List<int>.filled(7, 0);

      for (final tx in transactions) {
        final txDay =
            DateTime(tx.createdAt.year, tx.createdAt.month, tx.createdAt.day);
        final diff = txDay.difference(startDay).inDays;
        if (diff >= 0 && diff < 7) {
          amounts[diff] += tx.totalAmount;
          orders[diff] += 1;
          cups[diff] += tx.totalQty;
        }
      }

      return List.generate(7, (i) {
        final d = startDay.add(Duration(days: i));
        final dayLabel = _dayNames[d.weekday - 1];
        return ChartBucket(
          label: dayLabel,
          fullLabel: '$dayLabel, ${d.day}/${d.month}',
          amount: amounts[i],
          orderCount: orders[i],
          cupCount: cups[i],
        );
      });
    }

    if (period == 'Bulan Ini') {
      final daysInMonth = DateTime(ref.year, ref.month + 1, 0).day;
      final bucketCount = daysInMonth > 28 ? 5 : 4;
      final amounts = List<int>.filled(bucketCount, 0);
      final orders = List<int>.filled(bucketCount, 0);
      final cups = List<int>.filled(bucketCount, 0);

      for (final tx in transactions) {
        if (tx.createdAt.year == ref.year && tx.createdAt.month == ref.month) {
          final weekIdx = ((tx.createdAt.day - 1) ~/ 7).clamp(0, bucketCount - 1);
          amounts[weekIdx] += tx.totalAmount;
          orders[weekIdx] += 1;
          cups[weekIdx] += tx.totalQty;
        }
      }

      return List.generate(bucketCount, (i) {
        final startD = (i * 7) + 1;
        final endD = math.min((i + 1) * 7, daysInMonth);
        return ChartBucket(
          label: 'Mg ${i + 1}',
          fullLabel: 'Tgl $startD–$endD ${_monthNames[ref.month - 1]}',
          amount: amounts[i],
          orderCount: orders[i],
          cupCount: cups[i],
        );
      });
    }

    if (period == 'Semua') {
      DateTime latest = DateTime(ref.year, ref.month);
      for (final tx in transactions) {
        final txMonth = DateTime(tx.createdAt.year, tx.createdAt.month);
        if (txMonth.isAfter(latest)) {
          latest = txMonth;
        }
      }

      final months = List.generate(6, (i) {
        return DateTime(latest.year, latest.month - (5 - i));
      });
      final amounts = List<int>.filled(6, 0);
      final orders = List<int>.filled(6, 0);
      final cups = List<int>.filled(6, 0);

      for (final tx in transactions) {
        for (int i = 0; i < months.length; i++) {
          if (tx.createdAt.year == months[i].year &&
              tx.createdAt.month == months[i].month) {
            amounts[i] += tx.totalAmount;
            orders[i] += 1;
            cups[i] += tx.totalQty;
            break;
          }
        }
      }

      return List.generate(6, (i) {
        final m = months[i];
        final mName = _monthNames[m.month - 1];
        return ChartBucket(
          label: mName,
          fullLabel: '$mName ${m.year}',
          amount: amounts[i],
          orderCount: orders[i],
          cupCount: cups[i],
        );
      });
    }

    // Default: 'Hari Ini' -> 6 blok jam yang mencakup 00:00 - 23:59
    const labels = ['06', '09', '12', '15', '18', '21'];
    const fullLabels = [
      '00:00 – 08:59',
      '09:00 – 11:59',
      '12:00 – 14:59',
      '15:00 – 17:59',
      '18:00 – 20:59',
      '21:00 – 23:59',
    ];
    final amounts = List<int>.filled(6, 0);
    final orders = List<int>.filled(6, 0);
    final cups = List<int>.filled(6, 0);

    for (final tx in transactions) {
      final h = tx.createdAt.hour;
      int idx;
      if (h < 9) {
        idx = 0;
      } else if (h < 12) {
        idx = 1;
      } else if (h < 15) {
        idx = 2;
      } else if (h < 18) {
        idx = 3;
      } else if (h < 21) {
        idx = 4;
      } else {
        idx = 5;
      }
      amounts[idx] += tx.totalAmount;
      orders[idx] += 1;
      cups[idx] += tx.totalQty;
    }

    return List.generate(6, (i) {
      return ChartBucket(
        label: labels[i],
        fullLabel: fullLabels[i],
        amount: amounts[i],
        orderCount: orders[i],
        cupCount: cups[i],
      );
    });
  }

  static List<CartBreakdownItem> buildCartBreakdown(
    List<TransactionModel> transactions,
  ) {
    if (transactions.isEmpty) return const [];
    final amountMap = <String, int>{};
    final orderMap = <String, int>{};
    int grandTotal = 0;

    for (final tx in transactions) {
      final label = tx.cartName.trim().isNotEmpty
          ? tx.cartName.trim()
          : (tx.cartId.trim().isNotEmpty ? tx.cartId.trim() : 'Gerobak');
      amountMap[label] = (amountMap[label] ?? 0) + tx.totalAmount;
      orderMap[label] = (orderMap[label] ?? 0) + 1;
      grandTotal += tx.totalAmount;
    }

    final entries = amountMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return entries.map((e) {
      final share = grandTotal > 0 ? e.value / grandTotal : 0.0;
      return CartBreakdownItem(
        cartName: e.key,
        amount: e.value,
        orderCount: orderMap[e.key] ?? 0,
        share: share,
      );
    }).toList();
  }
}

class SalesReportChartsCard extends StatefulWidget {
  final List<TransactionModel> transactions;
  final String period;
  final bool showCartBreakdown;

  const SalesReportChartsCard({
    super.key,
    required this.transactions,
    required this.period,
    this.showCartBreakdown = true,
  });

  @override
  State<SalesReportChartsCard> createState() => _SalesReportChartsCardState();
}

class _SalesReportChartsCardState extends State<SalesReportChartsCard> {
  int _chartMode = 0; // 0 = Tren Omzet, 1 = Komposisi
  int _touchedPieIndex = -1;

  double _computeNiceMaxY(int maxAmount) {
    if (maxAmount <= 0) return 100000;
    final raw = maxAmount * 1.22;
    final magnitude = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final normalized = raw / magnitude;
    double step;
    if (normalized <= 1.2) {
      step = 1.2;
    } else if (normalized <= 1.5) {
      step = 1.5;
    } else if (normalized <= 2.0) {
      step = 2.0;
    } else if (normalized <= 2.5) {
      step = 2.5;
    } else if (normalized <= 5.0) {
      step = 5.0;
    } else if (normalized <= 8.0) {
      step = 8.0;
    } else {
      step = 10.0;
    }
    return step * magnitude;
  }

  @override
  Widget build(BuildContext context) {
    final buckets = SalesChartAggregator.buildTrendPoints(
      widget.transactions,
      widget.period,
    );
    final cartBreakdown =
        SalesChartAggregator.buildCartBreakdown(widget.transactions);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header + Chart Mode Switcher
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Grafik Penjualan',
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _chartMode == 0
                          ? 'Tren omzet • ${widget.period}'
                          : 'Komposisi pembayaran • ${widget.period}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppTheme.bgCardElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildModeChip(
                      index: 0,
                      icon: Icons.show_chart_rounded,
                      label: 'Tren',
                    ),
                    _buildModeChip(
                      index: 1,
                      icon: Icons.donut_large_rounded,
                      label: 'Komposisi',
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (widget.transactions.isEmpty)
            _buildEmptyChartState()
          else
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _chartMode == 0
                  ? _buildTrendLineChart(buckets)
                  : _buildCompositionChart(cartBreakdown),
            ),
        ],
      ),
    );
  }

  Widget _buildModeChip({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _chartMode == index;
    return GestureDetector(
      onTap: () {
        if (_chartMode != index) {
          HapticFeedback.selectionClick();
          setState(() {
            _chartMode = index;
            _touchedPieIndex = -1;
          });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          gradient: isSelected ? AppTheme.yellowButtonGradient : null,
          color: isSelected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? AppTheme.textMain : AppTheme.textMuted,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? AppTheme.textMain : AppTheme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChartState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.bgMain,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.insert_chart_outlined_rounded,
            size: 32,
            color: AppTheme.textDim,
          ),
          SizedBox(height: 8),
          Text(
            'Belum ada data grafik',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMain,
            ),
          ),
          SizedBox(height: 2),
          Text(
            'Grafik otomatis muncul saat ada transaksi pada filter ini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendLineChart(List<ChartBucket> buckets) {
    final maxAmount = buckets.fold<int>(
      0,
      (prev, b) => b.amount > prev ? b.amount : prev,
    );
    final totalAmount = buckets.fold<int>(0, (sum, b) => sum + b.amount);
    final peakBucket = buckets.reduce((a, b) => a.amount >= b.amount ? a : b);
    final avgPerSlot =
        buckets.isNotEmpty ? (totalAmount / buckets.length).round() : 0;

    final maxY = _computeNiceMaxY(maxAmount);
    final yInterval = (maxY / 4).clamp(1.0, double.infinity);

    final spots = List.generate(
      buckets.length,
      (i) => FlSpot(i.toDouble(), buckets[i].amount.toDouble()),
    );

    return Column(
      key: ValueKey('trend-${widget.period}-${buckets.length}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 190,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: math.max(1, buckets.length - 1).toDouble(),
              minY: 0,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: yInterval,
                getDrawingHorizontalLine: (_) => const FlLine(
                  color: AppTheme.borderColor,
                  strokeWidth: 1,
                  dashArray: [4, 4],
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 54,
                    interval: yInterval,
                    getTitlesWidget: (value, meta) {
                      if (value < 0) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          value == 0
                              ? '0'
                              : Formatters.rupiahCompact(value.round())
                                  .replaceFirst('Rp ', ''),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textDim,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 26,
                    interval: 1,
                    getTitlesWidget: (value, meta) {
                      final idx = value.round();
                      if (idx < 0 || idx >= buckets.length) {
                        return const SizedBox.shrink();
                      }
                      if ((value - idx).abs() > 0.01) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          buckets[idx].label,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                handleBuiltInTouches: true,
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => AppTheme.blackMedium,
                  tooltipRoundedRadius: 10,
                  tooltipPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final idx = spot.x.round().clamp(0, buckets.length - 1);
                      final b = buckets[idx];
                      return LineTooltipItem(
                        '${b.fullLabel}\n',
                        const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                        children: [
                          TextSpan(
                            text: '${Formatters.rupiah(b.amount)}\n',
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          TextSpan(
                            text: '${b.orderCount} pesanan • ${b.cupCount} cup',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      );
                    }).toList();
                  },
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  preventCurveOverShooting: true,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  color: AppTheme.blackMedium,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, barData, index) {
                      final hasValue = spot.y > 0;
                      return FlDotCirclePainter(
                        radius: hasValue ? 4.2 : 2.8,
                        color: hasValue ? AppTheme.primary : Colors.white,
                        strokeWidth: 2,
                        strokeColor: AppTheme.blackMedium,
                      );
                    },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.primary.withValues(alpha: 0.45),
                        AppTheme.primary.withValues(alpha: 0.04),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ],
            ),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          ),
        ),
        const SizedBox(height: 12),
        // Mini Insights Row
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: AppTheme.bgMain,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Puncak Tertinggi',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDim,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${peakBucket.fullLabel} • ${Formatters.rupiahCompact(peakBucket.amount)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textMain,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 26,
                color: AppTheme.borderColor,
                margin: const EdgeInsets.symmetric(horizontal: 10),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Rata-rata',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDim,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.rupiahCompact(avgPerSlot),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCompositionChart(List<CartBreakdownItem> cartBreakdown) {
    final qrisTxs =
        widget.transactions.where((t) => t.paymentMethod == 'QRIS').toList();
    final tunaiTxs =
        widget.transactions.where((t) => t.paymentMethod != 'QRIS').toList();

    final qrisOmzet = qrisTxs.fold<int>(0, (s, t) => s + t.totalAmount);
    final tunaiOmzet = tunaiTxs.fold<int>(0, (s, t) => s + t.totalAmount);
    final totalOmzet = qrisOmzet + tunaiOmzet;

    final qrisPct = totalOmzet > 0 ? (qrisOmzet / totalOmzet) * 100 : 0.0;
    final tunaiPct = totalOmzet > 0 ? (tunaiOmzet / totalOmzet) * 100 : 0.0;

    final sections = <PieChartSectionData>[
      if (qrisOmzet > 0)
        PieChartSectionData(
          value: qrisOmzet.toDouble(),
          color: AppTheme.info,
          radius: _touchedPieIndex == 0 ? 34 : 28,
          title: qrisPct >= 14 ? '${qrisPct.toStringAsFixed(0)}%' : '',
          titleStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      if (tunaiOmzet > 0)
        PieChartSectionData(
          value: tunaiOmzet.toDouble(),
          color: AppTheme.warning,
          radius: _touchedPieIndex == (qrisOmzet > 0 ? 1 : 0) ? 34 : 28,
          title: tunaiPct >= 14 ? '${tunaiPct.toStringAsFixed(0)}%' : '',
          titleStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
    ];

    return Column(
      key: ValueKey('comp-${widget.period}-${widget.transactions.length}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 136,
              height: 136,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 34,
                      pieTouchData: PieTouchData(
                        touchCallback: (event, response) {
                          if (!event.isInterestedForInteractions ||
                              response == null ||
                              response.touchedSection == null) {
                            if (_touchedPieIndex != -1) {
                              setState(() => _touchedPieIndex = -1);
                            }
                            return;
                          }
                          final idx =
                              response.touchedSection!.touchedSectionIndex;
                          if (_touchedPieIndex != idx) {
                            setState(() => _touchedPieIndex = idx);
                          }
                        },
                      ),
                      sections: sections.isEmpty
                          ? [
                              PieChartSectionData(
                                value: 1,
                                color: AppTheme.borderColor,
                                radius: 24,
                                title: '',
                              ),
                            ]
                          : sections,
                    ),
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${widget.transactions.length}',
                        style: GoogleFonts.outfit(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textMain,
                        ),
                      ),
                      const Text(
                        'pesanan',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                children: [
                  _buildLegendRow(
                    color: AppTheme.info,
                    label: 'QRIS',
                    amount: qrisOmzet,
                    count: qrisTxs.length,
                    percent: qrisPct,
                  ),
                  const SizedBox(height: 10),
                  _buildLegendRow(
                    color: AppTheme.warning,
                    label: 'Tunai',
                    amount: tunaiOmzet,
                    count: tunaiTxs.length,
                    percent: tunaiPct,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (widget.showCartBreakdown && cartBreakdown.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppTheme.borderColor),
          const SizedBox(height: 12),
          const Text(
            'Kontribusi per Gerobak',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppTheme.textMain,
            ),
          ),
          const SizedBox(height: 8),
          ...cartBreakdown.take(5).map((item) {
            final pct = (item.share * 100).toStringAsFixed(0);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.cartName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMain,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${Formatters.rupiahCompact(item.amount)} ($pct%)',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      height: 7,
                      width: double.infinity,
                      color: AppTheme.bgCardElevated,
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: item.share.clamp(0.03, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: AppTheme.yellowButtonGradient,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildLegendRow({
    required Color color,
    required String label,
    required int amount,
    required int count,
    required double percent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.bgMain,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$label (${percent.toStringAsFixed(0)}%)',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textMain,
                  ),
                ),
                Text(
                  '$count pesanan',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            Formatters.rupiahCompact(amount),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppTheme.textMain,
            ),
          ),
        ],
      ),
    );
  }
}
