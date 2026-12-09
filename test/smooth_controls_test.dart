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
  });
}
