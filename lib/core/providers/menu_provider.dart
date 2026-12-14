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
    final previous = List<MenuItemModel>.from(_items);
    _items.removeWhere((m) => m.id == cleanId);
    notifyListeners();
    try {
      await _db.collection('menus').doc(cleanId).delete();
    } catch (e) {
      _items = previous;
      _error = 'Gagal menghapus menu: $e';
      notifyListeners();
      rethrow;
    }
  }
}
