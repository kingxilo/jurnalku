import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/menu_item_model.dart';
import 'auth_provider.dart';

class MenuProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<MenuItemModel> _items = [];
  bool _isLoading = true;
  String? _error;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  String? _activeUid;

  List<MenuItemModel> get items => _items;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<MenuItemModel> get availableItems =>
      _items.where((m) => m.available).toList();

  List<MenuItemModel> byCategory(String cat) =>
      cat == 'Semua' ? _items : _items.where((m) => m.category == cat).toList();

  MenuProvider();

  MenuItemModel? findById(String id) {
    try {
      return _items.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }

  bool _listening = false;

  void updateAuth(AuthProvider auth) {
    if (!auth.isLoggedIn) {
      _stopListening();
      return;
    }
    final uid = auth.currentUser?.uid;
    if (!_listening || _error != null || _activeUid != uid) {
      _activeUid = uid;
      _restartListening();
    }
  }

  Future<void> refresh() async {
    if (_activeUid != null) {
      _restartListening();
    }
  }

  void _stopListening() {
    _sub?.cancel();
    _sub = null;
    _listening = false;
    _activeUid = null;
    _error = null;
  }

  void _restartListening() {
    _sub?.cancel();
    _sub = null;
    _listening = false;
    _startListening();
  }

  void _startListening() {
    if (_listening) return;
    _listening = true;
    _error = null;
    _sub = _db.collection('menus').orderBy('name').snapshots().listen((snap) {
      if (snap.docs.isEmpty) {
        _items = [];
        _isLoading = false;
        notifyListeners();
      } else {
        _items =
            snap.docs.map((d) => MenuItemModel.fromMap(d.id, d.data())).toList();
        _isLoading = false;
        notifyListeners();
      }
    }, onError: (err) {
      _listening = false;
      _isLoading = false;
      _error = 'Gagal memuat data menu: $err';
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _seedDefaultMenus() async {
    final defaults = [
      {
        'name': 'Kopi Susu Gula Aren',
        'category': 'Espresso Based',
        'price': 15000,
        'cost': 6500,
        'description':
            'Espresso blend mantap dengan susu segar dan gula aren asli.',
        'imageUrl':
            'https://images.unsplash.com/photo-1541167760496-1628856ab772?w=500',
        'available': true,
      },
      {
        'name': 'Americano Dingin',
        'category': 'Espresso Based',
        'price': 12000,
        'cost': 4500,
        'description': 'Double shot espresso dingin yang segar dan pekat.',
        'imageUrl':
            'https://images.unsplash.com/photo-1517701604599-bb29b565090c?w=500',
        'available': true,
      },
      {
        'name': 'Caramel Macchiato',
        'category': 'Espresso Based',
        'price': 18000,
        'cost': 8000,
        'description':
            'Susu vanilla manis dengan siraman espresso dan saus karamel.',
        'imageUrl':
            'https://images.unsplash.com/photo-1485808191679-5f86510681a2?w=500',
        'available': true,
      },
      {
        'name': 'Matcha Latte Creamy',
        'category': 'Non-Coffee',
        'price': 16000,
        'cost': 7000,
        'description': 'Bubuk matcha murni dipadu susu segar gurih.',
        'imageUrl':
            'https://images.unsplash.com/photo-1536256263959-770b48d82b0a?w=500',
        'available': true,
      },
      {
        'name': 'Cokelat Klasik',
        'category': 'Non-Coffee',
        'price': 14000,
        'cost': 6000,
        'description': 'Cokelat Belgia lezat disajikan dingin menyegarkan.',
        'imageUrl':
            'https://images.unsplash.com/photo-1542990253-0d0f5be5f0ed?w=500',
        'available': true,
      },
      {
        'name': 'Croissant Butter',
        'category': 'Snack',
        'price': 12000,
        'cost': 6000,
        'description': 'Roti croissant renyah dengan aroma mentega wangi.',
        'imageUrl':
            'https://images.unsplash.com/photo-1555507036-ab1f4038808a?w=500',
        'available': true,
      },
    ];

    for (final item in defaults) {
      await _db.collection('menus').add({
        ...item,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Tambah menu baru langsung ke Firestore dan sinkron lokal seketika
  Future<String> addItem(MenuItemModel item) async {
    _error = null;
    try {
      final docRef = await _db.collection('menus').add({
        ...item.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final newItem = item.copyWith(id: docRef.id);
      if (!_items.any((m) => m.id == docRef.id)) {
        _items.add(newItem);
        notifyListeners();
      }
      return docRef.id;
    } catch (e) {
      _error = 'Gagal menambah menu: $e';
      notifyListeners();
      rethrow;
    }
  }

  /// Update data menu di Firestore dan sinkron lokal seketika
  Future<void> updateItem(MenuItemModel item) async {
    final cleanId = item.id.trim();
    if (cleanId.isEmpty) {
      throw Exception('ID menu tidak valid.');
    }
    _error = null;
    final idx = _items.indexWhere((m) => m.id == cleanId);
    final MenuItemModel? previous = idx != -1 ? _items[idx] : null;
    if (idx != -1) {
      _items[idx] = item;
      notifyListeners();
    }
    try {
      await _db.collection('menus').doc(cleanId).set({
        ...item.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      if (previous != null) {
        final rollbackIdx = _items.indexWhere((m) => m.id == cleanId);
        if (rollbackIdx != -1) {
          _items[rollbackIdx] = previous;
        }
      }
      _error = 'Gagal mengubah menu: $e';
      notifyListeners();
      rethrow;
    }
  }

  /// Hapus menu secara permanen dari Firestore dan sinkron lokal seketika
  Future<void> deleteItem(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return;
    _error = null;
    _items.removeWhere((m) => m.id == cleanId);
    notifyListeners();
    try {
      await _db.collection('menus').doc(cleanId).delete();
    } catch (e) {
      _error = 'Gagal menghapus menu: $e';
      notifyListeners();
      rethrow;
    }
  }

  /// Reset dan pulihkan menu default (jika diperlukan oleh Admin)
  Future<void> resetToDefaultMenus() async {
    _error = null;
    try {
      // Hapus menu yang ada
      final snap = await _db.collection('menus').get();
      final batch = _db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      // Seed ulang default
      await _seedDefaultMenus();
    } catch (e) {
      _error = 'Gagal mereset menu: $e';
      notifyListeners();
      rethrow;
    }
  }
}
