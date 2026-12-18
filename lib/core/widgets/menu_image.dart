import 'dart:convert';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/menu_asset_catalog.dart';

/// Displays a product/menu image from a bundled local asset (`assets/...`),
/// an inline Base64 Data URI (`data:image/...;base64,...`), or a network URL.
/// When `menuName` is provided, legacy generic placeholder URLs automatically
/// upgrade to matching Jurnalku branded cup assets.
class MenuImage extends StatelessWidget {
  static final Map<String, Uint8List> _decodedCache = {};

  final String imageUrl;
  final String? menuName;
  final String? category;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;

  const MenuImage({
    super.key,
    required this.imageUrl,
    this.menuName,
    this.category,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
  });

  Widget _buildFallback() {
    if (placeholder != null) return placeholder!;
    return Container(
      width: width,
      height: height,
      color: AppTheme.bgCardElevated,
      child: const Center(
        child: Icon(
          Icons.coffee_rounded,
          color: AppTheme.textDim,
          size: 28,
        ),
      ),
    );
  }

  Uint8List? _decodeDataUri(String uri) {
    final cached = _decodedCache[uri];
    if (cached != null) return cached;

    try {
      final commaIndex = uri.indexOf(',');
      if (commaIndex == -1 || commaIndex + 1 >= uri.length) return null;
      final base64Part = uri.substring(commaIndex + 1).trim();
      final bytes = base64Decode(base64Part);
      if (_decodedCache.length >= 100) {
        _decodedCache.remove(_decodedCache.keys.first);
      }
      _decodedCache[uri] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolved = MenuAssetCatalog.resolveImageSource(
      imageUrl: imageUrl,
      menuName: menuName,
      category: category,
    );
    if (resolved.isEmpty) {
      return _buildFallback();
    }

    final int targetCacheWidth =
        (width != null && width!.isFinite && width! > 0)
            ? (width! * 2.5).round().clamp(120, 640)
            : 480;

    if (MenuAssetCatalog.isLocalAsset(resolved)) {
      return Image.asset(
        resolved,
        width: width,
        height: height,
        cacheWidth: targetCacheWidth,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _buildFallback(),
      );
    }

    if (resolved.startsWith('data:image')) {
      final bytes = _decodeDataUri(resolved);
      if (bytes == null || bytes.isEmpty) {
        return _buildFallback();
      }
      return Image.memory(
        bytes,
        width: width,
        height: height,
        cacheWidth: targetCacheWidth,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _buildFallback(),
      );
    }

    return CachedNetworkImage(
      imageUrl: resolved,
      width: width,
      height: height,
      memCacheWidth: targetCacheWidth,
      fit: fit,
      placeholder: (_, __) => _buildFallback(),
      errorWidget: (_, __, ___) => _buildFallback(),
    );
  }
}
