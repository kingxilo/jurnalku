import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_jurnal/core/theme/app_theme.dart';
import 'package:kopi_jurnal/core/widgets/kg_widgets.dart';

void main() {
  group('Smooth interactive controls & KG widgets tests', () {
    testWidgets('SmoothPressScale invokes onTap cleanly', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: SmoothPressScale(
                onTap: () => tapped++,
                child: const Text('Tekan Saya'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tekan Saya'));
      await tester.pumpAndSettle();
      expect(tapped, 1);
    });

    testWidgets('SmoothSegmentedControl switches selection smoothly',
        (tester) async {
      String selected = 'Hari Ini';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: SmoothSegmentedControl<String>(
                    selectedValue: selected,
                    onChanged: (v) => setState(() => selected = v),
                    options: const [
                      SmoothSegmentOption(value: 'Hari Ini', label: 'Hari Ini'),
                      SmoothSegmentOption(value: '7 Hari', label: '7 Hari'),
                      SmoothSegmentOption(value: 'Bulan Ini', label: 'Bulan Ini'),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(selected, 'Hari Ini');

      await tester.tap(find.text('7 Hari'));
      await tester.pumpAndSettle();
      expect(selected, '7 Hari');

      await tester.tap(find.text('Bulan Ini'));
      await tester.pumpAndSettle();
      expect(selected, 'Bulan Ini');
    });

    testWidgets('SmoothFilterChip updates selected state on tap',
        (tester) async {
      var selected = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Center(
                  child: SmoothFilterChip(
                    label: 'QRIS',
                    isSelected: selected,
                    onTap: () => setState(() => selected = !selected),
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('QRIS'));
      await tester.pumpAndSettle();
      expect(selected, isTrue);
    });

    testWidgets('KGCard, KGPrimaryButton, and KGStatCard animate & respond',
        (tester) async {
      var cardTapped = false;
      var buttonTapped = false;
      String statVal = 'Rp 100rb';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      KGCard(
                        onTap: () => setState(() {
                          cardTapped = true;
                          statVal = 'Rp 250rb';
                        }),
                        child: const Text('Kartu Interaktif'),
                      ),
                      const SizedBox(height: 12),
                      KGStatCard(
                        label: 'Total Omzet',
                        value: statVal,
                      ),
                      const SizedBox(height: 12),
                      KGPrimaryButton(
                        text: 'Simpan',
                        onPressed: () => buttonTapped = true,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Rp 100rb'), findsOneWidget);

      await tester.tap(find.text('Kartu Interaktif'));
      await tester.pumpAndSettle();
      expect(cardTapped, isTrue);
      expect(find.text('Rp 250rb'), findsOneWidget);

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(buttonTapped, isTrue);
    });

    testWidgets(
        'SmoothCategoryBar glides and morphs across variable-width categories',
        (tester) async {
      String selected = 'Semua';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Center(
                  child: SmoothCategoryBar(
                    categories: const [
                      'Semua',
                      'Espresso Based',
                      'Non-Coffee',
                      'Snack',
                    ],
                    selectedCategory: selected,
                    onSelected: (cat) => setState(() => selected = cat),
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(selected, 'Semua');

      // Tap wide category then short category rapidly to test spring interruption
      await tester.tap(find.text('Espresso Based'));
      await tester.pump(const Duration(milliseconds: 80));
      expect(selected, 'Espresso Based');

      await tester.tap(find.text('Snack'));
      await tester.pumpAndSettle();
      expect(selected, 'Snack');
    });

    testWidgets(
        'SmoothSegmentedControl handles rapid mid-flight spring interruption',
        (tester) async {
      String selected = 'Hari Ini';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: SmoothSegmentedControl<String>(
                    selectedValue: selected,
                    onChanged: (v) => setState(() => selected = v),
                    options: const [
                      SmoothSegmentOption(value: 'Hari Ini', label: 'Hari Ini'),
                      SmoothSegmentOption(value: '7 Hari', label: '7 Hari'),
                      SmoothSegmentOption(value: 'Bulan Ini', label: 'Bulan Ini'),
                      SmoothSegmentOption(value: 'Semua', label: 'Semua'),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.text('Semua'));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.text('7 Hari'));
      await tester.pumpAndSettle();
      expect(selected, '7 Hari');
    });

    testWidgets(
        'SmoothCategoryBar expands full-width cleanly when categories fit and scrolls on narrow widths',
        (tester) async {
      String selected = 'Semua';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                // Ahem test font renders each char as 12x12px, so 540px fits all 4 categories
                width: 540,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return SmoothCategoryBar(
                      outerPadding: EdgeInsets.zero,
                      categories: const [
                        'Semua',
                        'Espresso Based',
                        'Non-Coffee',
                        'Snack',
                      ],
                      selectedCategory: selected,
                      onSelected: (cat) => setState(() => selected = cat),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      // White pill track container spans the full 540px available width without scroll view
      final barSize = tester.getSize(find.byType(SmoothCategoryBar));
      expect(barSize.width, closeTo(540.0, 0.5));
      expect(find.byType(SingleChildScrollView), findsNothing);

      await tester.tap(find.text('Non-Coffee'));
      await tester.pumpAndSettle();
      expect(selected, 'Non-Coffee');

      // Narrow width fallback smoothly enables horizontal scrolling
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 240,
                child: SmoothCategoryBar(
                  outerPadding: EdgeInsets.zero,
                  categories: const [
                    'Semua',
                    'Espresso Based',
                    'Non-Coffee',
                    'Snack',
                  ],
                  selectedCategory: selected,
                  onSelected: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });

    testWidgets(
        'SmoothFilterChip keeps uniform height across chips with and without icons',
        (tester) async {
      String sortBy = 'default';
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SmoothFilterChip(
                        key: const ValueKey('chip-default'),
                        label: 'Default / Populer',
                        isSelected: sortBy == 'default',
                        icon: sortBy == 'default' ? Icons.check_rounded : null,
                        onTap: () => setState(() => sortBy = 'default'),
                      ),
                      SmoothFilterChip(
                        key: const ValueKey('chip-cheap'),
                        label: 'Harga Termurah',
                        isSelected: sortBy == 'price_asc',
                        icon: sortBy == 'price_asc'
                            ? Icons.check_rounded
                            : Icons.arrow_upward_rounded,
                        onTap: () => setState(() => sortBy = 'price_asc'),
                      ),
                      SmoothFilterChip(
                        key: const ValueKey('chip-name'),
                        label: 'Nama: A - Z',
                        isSelected: sortBy == 'name_asc',
                        icon: sortBy == 'name_asc' ? Icons.check_rounded : null,
                        onTap: () => setState(() => sortBy = 'name_asc'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      final hDefault = tester.getSize(find.byKey(const ValueKey('chip-default'))).height;
      final hCheap = tester.getSize(find.byKey(const ValueKey('chip-cheap'))).height;
      final hName = tester.getSize(find.byKey(const ValueKey('chip-name'))).height;

      expect(hDefault, closeTo(hCheap, 1.0));
      expect(hCheap, closeTo(hName, 1.0));

      await tester.tap(find.byKey(const ValueKey('chip-cheap')));
      await tester.pumpAndSettle();
      expect(sortBy, 'price_asc');
    });
  });
}
