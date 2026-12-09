import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/menu_item_model.dart';
import '../models/user_model.dart';
import 'auth_provider.dart';

class CartManagementProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<CartModel> _carts = [];
  bool _isLoading = true;
  String? _error;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  String? _activeUid;

  List<CartModel> get carts => _carts;
  bool get isLoading => _isLoading;
  String? get error => _error;

  CartManagementProvider();

  CartModel? findById(String id) {
    if (id.trim().isEmpty) return null;
    try {
      return _carts.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Resolve the active cart strictly assigned to [user] without falling back to another seller's cart.
  CartModel? resolveActiveCart(UserModel? user) {
    if (user == null) return null;
    final assignedId = user.cartId?.trim() ?? '';
    if (assignedId.isNotEmpty) {
      final byId = findById(assignedId);
      if (byId != null) return byId;
    }
    for (final c in _carts) {
      if (c.sellerId.isNotEmpty && c.sellerId == user.uid) {
        return c;
      }
    }
    return null;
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

    // Bersihkan gerobak dummy lama jika ada di Firestore agar data mulai dari 0 murni
    _purgeLegacyDummyCarts();

    _sub = _db.collection('carts').snapshots().listen((snap) {
      if (snap.docs.isEmpty) {
        _carts = [];
        _isLoading = false;
        notifyListeners();
      } else {
        _carts =
            snap.docs.map((d) => CartModel.fromMap(d.id, d.data())).toList();
        _isLoading = false;
        notifyListeners();
      }
    }, onError: (err) {
      _listening = false;
      _isLoading = false;
      _error = 'Gagal memuat data gerobak: $err';
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  /// Bersihkan gerobak default bawaan (dummy) dari Firebase secara otomatis
  /// agar database pengguna benar-benar mulai dari 0 tanpa dummy bawaan
  Future<void> _purgeLegacyDummyCarts() async {
    final legacyDummyNames = [
      'Gerobak 01 - Sudirman',
      'Gerobak 02 - Blok M',
      'Gerobak 03 - Kuningan',
    ];

    try {
      final snap = await _db.collection('carts').get();
      for (final doc in snap.docs) {
        final name = doc.data()['name'] as String? ?? '';
        if (legacyDummyNames.contains(name.trim())) {
          await deleteCart(doc.id);
        }
      }
    } catch (_) {
      // Abaikan jika offline / permission belum aktif
    }
  }

  /// Tambah data gerobak baru ke Firestore dan sinkron lokal seketika
  Future<String> addCart(CartModel cart) async {
    _error = null;
    try {
      final docRef = await _db.collection('carts').add({
        ...cart.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final newCart = CartModel(
        id: docRef.id,
        name: cart.name,
        location: cart.location,
        sellerId: cart.sellerId,
        sellerName: cart.sellerName,
        status: cart.status,
        shift: cart.shift,
      );
      if (!_carts.any((c) => c.id == docRef.id)) {
        _carts.add(newCart);
        notifyListeners();
      }
      return docRef.id;
    } catch (e) {
      _error = 'Gagal menambah gerobak: $e';
      notifyListeners();
      rethrow;
    }
  }

  /// Update data gerobak di Firestore dan sinkron lokal seketika
  Future<void> updateCart(CartModel cart) async {
    if (cart.id.trim().isEmpty) return;
    _error = null;
    final cleanId = cart.id.trim();
    final idx = _carts.indexWhere((c) => c.id == cleanId);
    final CartModel? previous = idx != -1 ? _carts[idx] : null;
    if (idx != -1) {
      _carts[idx] = cart;
      notifyListeners();
    }
    try {
      await _db.collection('carts').doc(cleanId).set({
        ...cart.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      if (previous != null) {
        final rollbackIdx = _carts.indexWhere((c) => c.id == cleanId);
        if (rollbackIdx != -1) {
          _carts[rollbackIdx] = previous;
        }
      }
      _error = 'Gagal memperbarui gerobak: $e';
      notifyListeners();
      rethrow;
    }
  }

  /// Hapus gerobak dari Firestore beserta stok terkait dan sinkron lokal seketika
  Future<void> deleteCart(String id) async {
    if (id.trim().isEmpty) return;
    _error = null;
    _carts.removeWhere((c) => c.id == id.trim());
    notifyListeners();
    try {
      await _db.collection('carts').doc(id.trim()).delete();
      await _db
          .collection('cart_stocks')
          .doc(id.trim())
          .delete()
          .catchError((_) {});
      await _db
          .collection('cart_menu_status')
          .doc(id.trim())
          .delete()
          .catchError((_) {});
    } catch (e) {
      _error = 'Gagal menghapus gerobak: $e';
      notifyListeners();
      rethrow;
    }
  }

  /// Hapus seluruh gerobak dari Firestore dan bersihkan data
  Future<void> clearAllCarts() async {
    _error = null;
    try {
      final snap = await _db.collection('carts').get();
      final batch = _db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      _carts = [];
      notifyListeners();
    } catch (e) {
      _error = 'Gagal membersihkan gerobak: $e';
      notifyListeners();
      rethrow;
    }
  }
}
