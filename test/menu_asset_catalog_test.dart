import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_jurnal/core/theme/app_theme.dart';
import 'package:kopi_jurnal/core/utils/menu_asset_catalog.dart';
import 'package:kopi_jurnal/core/widgets/menu_image.dart';

void main() {
  group('MenuAssetCatalog tests', () {
    test('upgrades legacy Unsplash URLs to matching Jurnalku cup assets', () {
      const legacyUrl =
          'https://images.unsplash.com/photo-1541167760496-1628856ab772?w=500';

      expect(
        MenuAssetCatalog.resolveImageSource(
          imageUrl: legacyUrl,
          menuName: 'Kopi Susu Gula Aren',
          category: 'Espresso Based',
        ),
        'assets/images/menus/kopi_susu_gula_aren.jpg',
      );

      expect(
        MenuAssetCatalog.resolveImageSource(
          imageUrl: '',
          menuName: 'Matcha Latte Creamy',
          category: 'Non-Coffee',
        ),
        'assets/images/menus/matcha_latte_creamy.jpg',
      );
    });

    test('preserves custom user uploads (Base64 and Firebase Storage)', () {
      const dataUri = 'data:image/jpeg;base64,/9j/4AAQSkZJRg==';
      const storageUrl =
          'https://firebasestorage.googleapis.com/v0/b/kopi-gerobak/o/custom.jpg';

      expect(
        MenuAssetCatalog.resolveImageSource(
          imageUrl: dataUri,
          menuName: 'Kopi Susu Gula Aren',
        ),
        dataUri,
      );

      expect(
        MenuAssetCatalog.resolveImageSource(
          imageUrl: storageUrl,
          menuName: 'Matcha Latte Creamy',
        ),
        storageUrl,
      );
    });

    test('keeps existing URL when menu has no dedicated Jurnalku cup asset yet',
        () {
      const croissantUrl =
          'https://images.unsplash.com/photo-1555507036-ab1f4038808a?w=500';

      expect(
        MenuAssetCatalog.resolveImageSource(
          imageUrl: croissantUrl,
          menuName: 'Croissant Butter',
          category: 'Snack',
        ),
        croissantUrl,
      );
    });
  });

  group('MenuImage local asset rendering', () {
    testWidgets('renders bundled Jurnalku cup asset via Image.asset',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Center(
              child: MenuImage(
                imageUrl: '',
                menuName: 'Kopi Susu Gula Aren',
                category: 'Espresso Based',
                width: 120,
                height: 120,
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      final imageWidget = tester.widget<Image>(find.byType(Image));
      expect(imageWidget.image, isA<ResizeImage>());
      final resize = imageWidget.image as ResizeImage;
      expect(resize.imageProvider, isA<AssetImage>());
      expect(
        (resize.imageProvider as AssetImage).assetName,
        'assets/images/menus/kopi_susu_gula_aren.jpg',
      );
    });
  });
}
