import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import 'auth_provider.dart';

class SellerProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<UserModel> _sellers = [];
  bool _isLoading = true;
  String? _error;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  String? _activeUid;

  List<UserModel> get sellers => _sellers;
  bool get isLoading => _isLoading;
  String? get error => _error;

  SellerProvider();

  UserModel? findById(String uid) {
    if (uid.trim().isEmpty) return null;
    try {
      return _sellers.firstWhere((s) => s.uid == uid);
    } catch (_) {
      return null;
    }
  }

  UserModel? findByCartId(String cartId) {
    if (cartId.trim().isEmpty) return null;
    try {
      return _sellers.firstWhere((s) => s.cartId == cartId);
    } catch (_) {
      return null;
    }
  }

  bool _listening = false;

  void updateAuth(AuthProvider auth) {
    // Hanya Admin yang memerlukan daftar seluruh barista/penjual
    if (!auth.isLoggedIn || !auth.isAdmin) {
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
    _sellers = [];
    _isLoading = false;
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
    _sub = _db.collection('users').snapshots().listen((snap) {
      _sellers = snap.docs
          .map((d) => UserModel.fromMap(d.id, d.data()))
          .where((u) => u.role.toLowerCase() != 'admin')
          .toList();
      _isLoading = false;
      notifyListeners();
    }, onError: (err) {
      _listening = false;
      _isLoading = false;
      _error = 'Gagal memuat data barista: $err';
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  /// Tambah data barista ke Firestore dan sinkron lokal seketika
  Future<void> addSeller(UserModel seller) async {
    _error = null;
    final previous = List<UserModel>.from(_sellers);
    final idx = _sellers.indexWhere((s) => s.uid == seller.uid);
    if (idx != -1) {
      _sellers[idx] = seller;
    } else {
      _sellers.add(seller);
    }
    notifyListeners();

    try {
      await _db.collection('users').doc(seller.uid).set({
        ...seller.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      _sellers = previous;
      _error = 'Gagal menambahkan barista: $e';
      notifyListeners();
      rethrow;
    }
  }

  /// Update data barista di Firestore dan sinkron lokal seketika
  Future<void> updateSeller(UserModel seller) async {
    _error = null;
    final previous = List<UserModel>.from(_sellers);
    final idx = _sellers.indexWhere((s) => s.uid == seller.uid);
    if (idx != -1) {
      _sellers[idx] = seller;
      notifyListeners();
    }

    try {
      await _db.collection('users').doc(seller.uid).set({
        ...seller.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      _sellers = previous;
      _error = 'Gagal memperbarui barista: $e';
      notifyListeners();
      rethrow;
    }
  }

  /// Hapus barista secara permanen dari Firestore dan sinkron lokal seketika
  Future<void> deleteSeller(String uid) async {
    _error = null;
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return;
    final previous = List<UserModel>.from(_sellers);
    _sellers.removeWhere((s) => s.uid == cleanUid);
    notifyListeners();

    try {
      await _db.collection('users').doc(cleanUid).delete();
    } catch (e) {
      _sellers = previous;
      _error = 'Gagal menghapus barista: $e';
      notifyListeners();
      rethrow;
    }
  }
}
