import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_jurnal/core/models/transaction_model.dart';
import 'package:kopi_jurnal/core/theme/app_theme.dart';
import 'package:kopi_jurnal/core/widgets/smooth_bottom_nav_bar.dart';
import 'package:kopi_jurnal/features/admin/widgets/sales_report_charts.dart';

TransactionModel _makeTx({
  required String id,
  required DateTime createdAt,
  required int totalAmount,
  String cartId = 'cart-1',
  String cartName = 'Gerobak A',
  String paymentMethod = 'QRIS',
  int qty = 1,
}) {
  return TransactionModel(
    id: id,
    cartId: cartId,
    cartName: cartName,
    sellerId: 'seller-1',
    sellerName: 'Budi',
    items: [
      TransactionItem(
        menuId: 'm1',
        name: 'Kopi Susu',
        price: totalAmount ~/ qty,
        qty: qty,
      ),
    ],
    totalAmount: totalAmount,
    paymentMethod: paymentMethod,
    createdAt: createdAt,
  );
}

void main() {
  group('SalesChartAggregator tests', () {
    final fixedNow = DateTime(2026, 12, 9, 17, 0);

    test('Hari Ini groups transactions into 6 time blocks covering 24h', () {
      final txs = [
        _makeTx(
          id: '1',
          createdAt: DateTime(2026, 12, 9, 7, 30),
          totalAmount: 15000,
          qty: 1,
        ),
        _makeTx(
          id: '2',
          createdAt: DateTime(2026, 12, 9, 13, 15),
          totalAmount: 30000,
          qty: 2,
        ),
        _makeTx(
          id: '3',
          createdAt: DateTime(2026, 12, 9, 22, 0),
          totalAmount: 20000,
          qty: 1,
        ),
      ];

      final buckets = SalesChartAggregator.buildTrendPoints(
        txs,
        'Hari Ini',
        now: fixedNow,
      );

      expect(buckets.length, 6);
      expect(buckets[0].amount, 15000); // 00:00 - 08:59
      expect(buckets[2].amount, 30000); // 12:00 - 14:59
      expect(buckets[2].cupCount, 2);
      expect(buckets[5].amount, 20000); // 21:00 - 23:59
    });

    test('7 Hari creates 7 consecutive daily buckets ending on reference day', () {
      final txs = [
        _makeTx(
          id: '1',
          createdAt: DateTime(2026, 12, 3, 10, 0),
          totalAmount: 50000,
        ),
        _makeTx(
          id: '2',
          createdAt: DateTime(2026, 12, 9, 14, 0),
          totalAmount: 75000,
        ),
      ];

      final buckets = SalesChartAggregator.buildTrendPoints(
        txs,
        '7 Hari',
        now: fixedNow,
      );

      expect(buckets.length, 7);
      expect(buckets.first.amount, 50000);
      expect(buckets.last.amount, 75000);
    });

    test('Bulan Ini groups into weekly buckets', () {
      final txs = [
        _makeTx(
          id: '1',
          createdAt: DateTime(2026, 12, 2, 10, 0),
          totalAmount: 40000,
        ),
        _makeTx(
          id: '2',
          createdAt: DateTime(2026, 12, 30, 11, 0),
          totalAmount: 60000,
        ),
      ];

      final buckets = SalesChartAggregator.buildTrendPoints(
        txs,
        'Bulan Ini',
        now: fixedNow,
      );

      expect(buckets.length, 5);
      expect(buckets[0].label, 'Mg 1');
      expect(buckets[0].amount, 40000);
      expect(buckets[4].label, 'Mg 5');
      expect(buckets[4].amount, 60000);
    });

    test('Semua creates 6 monthly buckets and handles empty list', () {
      final emptyBuckets = SalesChartAggregator.buildTrendPoints(
        const [],
        'Semua',
        now: fixedNow,
      );
      expect(emptyBuckets.length, 6);
      expect(emptyBuckets.every((b) => b.amount == 0), isTrue);

      final txs = [
        _makeTx(
          id: '1',
          createdAt: DateTime(2026, 11, 10, 10, 0),
          totalAmount: 100000,
        ),
        _makeTx(
          id: '2',
          createdAt: DateTime(2026, 12, 9, 10, 0),
          totalAmount: 250000,
        ),
      ];
      final buckets = SalesChartAggregator.buildTrendPoints(
        txs,
        'Semua',
        now: fixedNow,
      );
      expect(buckets.length, 6);
      expect(buckets[4].amount, 100000);
      expect(buckets[5].amount, 250000);
    });

    test('buildCartBreakdown sorts descending and computes accurate shares', () {
      final txs = [
        _makeTx(
          id: '1',
          createdAt: fixedNow,
          totalAmount: 30000,
          cartName: 'Gerobak A',
        ),
        _makeTx(
          id: '2',
          createdAt: fixedNow,
          totalAmount: 70000,
          cartName: 'Gerobak B',
        ),
      ];

      final breakdown = SalesChartAggregator.buildCartBreakdown(txs);
      expect(breakdown.length, 2);
      expect(breakdown.first.cartName, 'Gerobak B');
      expect(breakdown.first.share, closeTo(0.7, 0.001));
      expect(breakdown.last.cartName, 'Gerobak A');
      expect(breakdown.last.share, closeTo(0.3, 0.001));
    });
  });

  group('SalesReportChartsCard widget tests', () {
    testWidgets('Shows empty state when transactions list is empty',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SalesReportChartsCard(
                transactions: [],
                period: 'Hari Ini',
              ),
            ),
          ),
        ),
      );

      expect(find.text('Grafik Penjualan'), findsOneWidget);
      expect(find.text('Belum ada data grafik'), findsOneWidget);
    });

    testWidgets('Switches between Tren and Komposisi modes smoothly',
        (tester) async {
      final txs = [
        _makeTx(
          id: '1',
          createdAt: DateTime.now(),
          totalAmount: 45000,
          cartName: 'Gerobak Utara',
          paymentMethod: 'QRIS',
        ),
        _makeTx(
          id: '2',
          createdAt: DateTime.now(),
          totalAmount: 30000,
          cartName: 'Gerobak Selatan',
          paymentMethod: 'Tunai',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: SalesReportChartsCard(
                transactions: txs,
                period: 'Hari Ini',
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Puncak Tertinggi'), findsOneWidget);

      await tester.tap(find.text('Komposisi'));
      await tester.pumpAndSettle();

      expect(find.text('Kontribusi per Gerobak'), findsOneWidget);
      expect(find.text('Gerobak Utara'), findsOneWidget);
      expect(find.text('Gerobak Selatan'), findsOneWidget);
    });
  });

  group('SmoothBottomNavBar & SmoothTabView widget tests', () {
    testWidgets('Switches tabs on tap while preserving tab state',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const _TestNavHost(),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Tab 0 Counter: 0'), findsOneWidget);

      // Increment state in Tab 0
      await tester.tap(find.text('Increment'));
      await tester.pump();
      expect(find.text('Tab 0 Counter: 1'), findsOneWidget);

      // Navigate to Tab 1 ("Laporan")
      await tester.tap(find.text('Laporan'));
      await tester.pumpAndSettle();
      expect(find.text('Halaman Laporan'), findsOneWidget);

      // Return to Tab 0 ("Dashboard") and verify counter state was preserved
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('Tab 0 Counter: 1'), findsOneWidget);
    });
  });
}

class _TestNavHost extends StatefulWidget {
  const _TestNavHost();

  @override
  State<_TestNavHost> createState() => _TestNavHostState();
}

class _TestNavHostState extends State<_TestNavHost> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SmoothTabView(
        currentIndex: _index,
        children: const [
          _CounterTab(),
          Center(child: Text('Halaman Laporan')),
        ],
      ),
      bottomNavigationBar: SmoothBottomNavBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        items: const [
          SmoothNavItem(
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard_rounded,
            label: 'Dashboard',
          ),
          SmoothNavItem(
            icon: Icons.bar_chart_outlined,
            activeIcon: Icons.bar_chart_rounded,
            label: 'Laporan',
          ),
        ],
      ),
    );
  }
}

class _CounterTab extends StatefulWidget {
  const _CounterTab();

  @override
  State<_CounterTab> createState() => _CounterTabState();
}

class _CounterTabState extends State<_CounterTab> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Tab 0 Counter: $_count'),
        ElevatedButton(
          onPressed: () => setState(() => _count++),
          child: const Text('Increment'),
        ),
      ],
    );
  }
}
