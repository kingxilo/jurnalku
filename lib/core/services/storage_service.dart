import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  static const int _maxFirestoreRawBytes = 500 * 1024; // ~667 KB in Base64 (< 1 MB Firestore limit)

  /// Pick an image from gallery or camera with lightweight compression
  Future<XFile?> pickImage({ImageSource source = ImageSource.gallery}) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 75,
      );
      return file;
    } catch (e) {
      debugPrint('Error picking image: $e');
      return null;
    }
  }

  String _extractExtension(XFile imageFile) {
    final rawName = imageFile.name.toLowerCase();
    final dotIdx = rawName.lastIndexOf('.');
    if (dotIdx != -1 && dotIdx + 1 < rawName.length) {
      final ext = rawName.substring(dotIdx + 1);
      if (ext == 'jpg' || ext == 'jpeg' || ext == 'png' || ext == 'webp') {
        return ext;
      }
    }
    final mime = (imageFile.mimeType ?? '').toLowerCase();
    if (mime.contains('png')) return 'png';
    if (mime.contains('webp')) return 'webp';
    return 'jpg';
  }

  String _mimeTypeForExtension(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  Future<String> _encodeCompactDataUri(Uint8List bytes, String mimeType) async {
    if (bytes.length <= _maxFirestoreRawBytes) {
      return 'data:$mimeType;base64,${base64Encode(bytes)}';
    }

    // Downscale oversized images (e.g. picked on Web/Desktop where image_picker may skip resizing)
    for (final targetWidth in [360, 260, 180]) {
      try {
        final codec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: targetWidth,
        );
        final frame = await codec.getNextFrame();
        final byteData =
            await frame.image.toByteData(format: ui.ImageByteFormat.png);
        frame.image.dispose();
        codec.dispose();
        if (byteData != null) {
          final resized = byteData.buffer.asUint8List();
          if (resized.length <= _maxFirestoreRawBytes || targetWidth == 180) {
            return 'data:image/png;base64,${base64Encode(resized)}';
          }
        }
      } catch (e) {
        debugPrint('Image downscale warning ($targetWidth): $e');
      }
    }

    throw Exception(
      'Ukuran foto terlalu besar. Pilih foto berukuran lebih kecil.',
    );
  }

  /// Upload menu image to Firebase Storage, with automatic fallback to a compact
  /// Base64 Data URI stored in Firestore when Firebase Storage is unavailable.
  Future<String> uploadMenuImage(
    XFile imageFile, {
    Uint8List? preloadedBytes,
    String? customMenuId,
  }) async {
    final Uint8List bytes = preloadedBytes ?? await imageFile.readAsBytes();
    if (bytes.isEmpty) {
      throw Exception('File gambar kosong atau tidak terbaca.');
    }

    final ext = _extractExtension(imageFile);
    final mimeType = _mimeTypeForExtension(ext);
    final cleanId = (customMenuId != null && customMenuId.trim().isNotEmpty)
        ? customMenuId.trim()
        : const Uuid().v4();
    final fileName = 'menu_${cleanId}_${DateTime.now().millisecondsSinceEpoch}.$ext';

    // 1. Primary attempt: Firebase Storage (with timeout so it never hangs)
    try {
      final ref = _storage.ref().child('menus').child(fileName);
      final metadata = SettableMetadata(
        contentType: mimeType,
        customMetadata: {'uploadedAt': DateTime.now().toIso8601String()},
      );

      final uploadTask = await ref
          .putData(bytes, metadata)
          .timeout(const Duration(seconds: 10));
      final downloadUrl = await uploadTask.ref
          .getDownloadURL()
          .timeout(const Duration(seconds: 10));
      if (downloadUrl.isNotEmpty) {
        return downloadUrl;
      }
    } catch (e) {
      debugPrint(
        'Firebase Storage tidak tersedia ($e), menyimpan foto langsung ke Firestore.',
      );
    }

    // 2. Fallback: compact Base64 Data URI saved in Firestore document
    return _encodeCompactDataUri(bytes, mimeType);
  }
}
