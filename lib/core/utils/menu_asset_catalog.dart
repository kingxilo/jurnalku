/// Katalog terpusat aset foto menu resmi Jurnalku (cup kopi berlabel kuning).
class MenuPresetAsset {
  final String id;
  final String label;
  final String category;
  final String assetPath;
  final List<String> keywords;

  const MenuPresetAsset({
    required this.id,
    required this.label,
    required this.category,
    required this.assetPath,
    required this.keywords,
  });
}

class MenuAssetCatalog {
  MenuAssetCatalog._();

  /// Daftar aset foto produk resmi Jurnalku yang ter-bundle di aplikasi.
  static const List<MenuPresetAsset> presets = [
    MenuPresetAsset(
      id: 'kopi_susu_gula_aren',
      label: 'Kopi Susu Gula Aren',
      category: 'Espresso Based',
      assetPath: 'assets/images/menus/kopi_susu_gula_aren.jpg',
      keywords: [
        'gula aren',
        'kopi susu',
        'palm sugar',
        'kopsu',
        'aren',
        'es kopi',
      ],
    ),
    MenuPresetAsset(
      id: 'matcha_latte_creamy',
      label: 'Matcha Latte Creamy',
      category: 'Non-Coffee',
      assetPath: 'assets/images/menus/matcha_latte_creamy.jpg',
      keywords: [
        'matcha',
        'green tea',
        'greentea',
        'teh hijau',
      ],
    ),
  ];

  static bool isLocalAsset(String source) =>
      source.trim().startsWith('assets/');

  /// Mengidentifikasi URL bawaan lama (Unsplash generic) atau kosong yang aman
  /// ditingkatkan otomatis ke aset resmi Jurnalku.
  static bool isGenericPlaceholderUrl(String source) {
    final trimmed = source.trim().toLowerCase();
    return trimmed.isEmpty || trimmed.contains('images.unsplash.com');
  }

  /// Mencocokkan nama menu ke aset cup resmi Jurnalku berdasarkan kata kunci.
  /// Mengembalikan `null` jika belum ada aset spesifik agar tidak salah gambar.
  static String? matchAssetForMenu({
    String? menuName,
    String? category,
  }) {
    final normalized = (menuName ?? '').trim().toLowerCase();
    if (normalized.isEmpty) return null;

    MenuPresetAsset? bestMatch;
    int bestKeywordLen = 0;

    for (final preset in presets) {
      for (final kw in preset.keywords) {
        if (normalized.contains(kw) && kw.length > bestKeywordLen) {
          bestMatch = preset;
          bestKeywordLen = kw.length;
        }
      }
    }

    return bestMatch?.assetPath;
  }

  /// Menentukan sumber gambar final yang ditampilkan oleh `MenuImage`:
  /// - Foto upload asli user (`data:image/...` atau Firebase Storage/custom URL)
  ///   selalu dipertahankan apa adanya.
  /// - Path aset lokal (`assets/...`) langsung digunakan.
  /// - URL generic lama (`images.unsplash.com`) atau kosong otomatis dipetakan
  ///   ke aset cup berlabel kuning Jurnalku jika cocok dengan `menuName`.
  static String resolveImageSource({
    required String imageUrl,
    String? menuName,
    String? category,
  }) {
    final trimmed = imageUrl.trim();
    if (isLocalAsset(trimmed)) return trimmed;

    if (trimmed.isNotEmpty && !isGenericPlaceholderUrl(trimmed)) {
      return trimmed;
    }

    final matched = matchAssetForMenu(menuName: menuName, category: category);
    if (matched != null) return matched;

    return trimmed;
  }

  /// Mencari metadata preset berdasarkan `assetPath`.
  static MenuPresetAsset? findByAssetPath(String path) {
    final trimmed = path.trim();
    for (final preset in presets) {
      if (preset.assetPath == trimmed) return preset;
    }
    return null;
  }
}
