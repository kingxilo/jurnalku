import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AuthStatus _status = AuthStatus.initial;
  UserModel? _currentUser;
  String? _errorMessage;
  bool _isSessionVerified = false;
  bool _suppressAuthListener = false;
  StreamSubscription<User?>? _authSub;

  AuthStatus get status => _status;
  UserModel? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _currentUser != null;
  bool get isSessionVerified => _isSessionVerified;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isPenjual => _currentUser?.isPenjual ?? false;

  AuthProvider() {
    _init();
  }

  Future<void> _saveCachedProfile(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cached_user_profile', jsonEncode(user.toMap()));
    } catch (_) {}
  }

  Future<void> _clearCachedProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cached_user_profile');
    } catch (_) {}
  }

  void _init() async {
    // 1. Instantly restore cached user profile to eliminate startup lag
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString('cached_user_profile');
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final map = jsonDecode(cachedJson) as Map<String, dynamic>;
        final uid = (map['id'] ?? map['uid'] ?? '').toString();
        if (uid.isNotEmpty) {
          _currentUser = UserModel.fromMap(uid, map);
          _status = AuthStatus.authenticated;
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error restoring cached user: $e');
    }

    // 2. Listen to Firebase auth changes to keep data synchronized
    _authSub = _auth.authStateChanges().listen((User? user) async {
      if (_suppressAuthListener) return;
      if (user == null) {
        _currentUser = null;
        _status = AuthStatus.unauthenticated;
        await _clearCachedProfile();
        _isSessionVerified = true;
      } else {
        final ok = await _loadUserData(user.uid, user.email);
        if (!ok && _errorMessage == 'Akun ini dinonaktifkan oleh Admin.') {
          _suppressAuthListener = true;
          try {
            await _auth.signOut();
          } finally {
            _suppressAuthListener = false;
          }
          _currentUser = null;
          _status = AuthStatus.unauthenticated;
          await _clearCachedProfile();
        }
        _isSessionVerified = true;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<bool> _loadUserData(String uid, String? email) async {
    try {
      final cleanEmail = (email ?? '').trim().toLowerCase();
      Map<String, dynamic>? data;

      // 1. Coba baca berdasarkan UID langsung
      final doc = await _db.collection('users').doc(uid).get();

      if (doc.exists && doc.data() != null) {
        data = Map<String, dynamic>.from(doc.data()!);
      } else {
        // 2. Jika tidak ditemukan via doc(uid), cari berdasarkan field email di collection users
        DocumentSnapshot<Map<String, dynamic>>? matchedDoc;
        if (cleanEmail.isNotEmpty) {
          final querySnap = await _db
              .collection('users')
              .where('email', isEqualTo: cleanEmail)
              .limit(1)
              .get();

          if (querySnap.docs.isNotEmpty) {
            matchedDoc = querySnap.docs.first;
          } else if (email != null && email.trim() != cleanEmail) {
            final querySnapOrig = await _db
                .collection('users')
                .where('email', isEqualTo: email.trim())
                .limit(1)
                .get();
            if (querySnapOrig.docs.isNotEmpty) {
              matchedDoc = querySnapOrig.docs.first;
            }
          }

          // Fallback scan jika tersimpan dengan spasi atau casing berbeda
          if (matchedDoc == null) {
            final allSnap = await _db.collection('users').limit(100).get();
            for (final d in allSnap.docs) {
              final dEmail =
                  (d.data()['email'] as String?)?.trim().toLowerCase() ?? '';
              if (dEmail.isNotEmpty && dEmail == cleanEmail) {
                matchedDoc = d;
                break;
              }
            }
          }
        }

        if (matchedDoc != null && matchedDoc.data() != null) {
          data = Map<String, dynamic>.from(matchedDoc.data()!);
          // Sinkronisasi data ke doc(uid) agar query berikutnya instan
          data['id'] = uid;
          data['uid'] = uid;
          await _db
              .collection('users')
              .doc(uid)
              .set(data, SetOptions(merge: true));
          // Hapus dokumen lama jika ID berbeda agar tidak menduplikasi data barista
          if (matchedDoc.id != uid) {
            await matchedDoc.reference.delete().catchError((_) {});
          }
        } else {
          // 3. User valid di Firebase Auth tapi belum punya profil Firestore:
          // Buat otomatis profil seller agar tidak terkunci keluar
          final defaultName = cleanEmail.contains('@')
              ? cleanEmail.split('@')[0]
              : 'Barista';
          final autoData = <String, dynamic>{
            'id': uid,
            'uid': uid,
            'name': defaultName,
            'email': cleanEmail.isNotEmpty ? cleanEmail : (email ?? ''),
            'role': 'seller',
            'cartId': '',
            'status': 'Aktif',
            'rating': 5.0,
            'joinedDate': DateTime.now().toIso8601String().split('T')[0],
          };
          await _db.collection('users').doc(uid).set(autoData);
          data = autoData;
        }
      }

      final rawRole = (data['role'] as String?)?.trim().toLowerCase() ?? '';

      // Normalisasi role: 'admin' tetap admin, selain itu (seller, penjual, barista, kasir, dsb) adalah seller
      final effectiveRole = (rawRole == 'admin') ? 'admin' : 'seller';

      // Validasi Status Akun (jika dinonaktifkan)
      final accountStatus =
          (data['status'] as String?)?.trim().toLowerCase() ?? 'aktif';
      if (accountStatus == 'nonaktif') {
        _errorMessage = 'Akun ini dinonaktifkan oleh Admin.';
        _currentUser = null;
        _status = AuthStatus.unauthenticated;
        return false;
      }

      data['role'] = effectiveRole;
      data['id'] = data['id'] ?? uid;
      if (data['email'] == null || data['email'].toString().isEmpty) {
        data['email'] = cleanEmail.isNotEmpty ? cleanEmail : (email ?? '');
      }

      // Pastikan sesi Firebase Auth masih milik uid ini sebelum menyimpan state lokal
      if (_auth.currentUser?.uid != uid) {
        return false;
      }

      _currentUser = UserModel.fromMap(uid, data);
      _status = AuthStatus.authenticated;
      _errorMessage = null;

      // Save to cache for instant subsequent launches
      await _saveCachedProfile(_currentUser!);

      return true;
    } catch (e) {
      _status = AuthStatus.error;
      _errorMessage = 'Gagal memuat data pengguna: $e';
      return false;
    }
  }

  /// Switch active role
  Future<void> switchRole(String newRole) async {
    if (_currentUser == null) return;
    try {
      _currentUser = _currentUser!.copyWith(role: newRole);
      await _db
          .collection('users')
          .doc(_currentUser!.uid)
          .set({'role': newRole}, SetOptions(merge: true));
      await _saveCachedProfile(_currentUser!);
      notifyListeners();
    } catch (_) {}
  }

  /// Update assigned cart ID for current user
  Future<void> updateCartAssignment(String cartId) async {
    if (_currentUser == null) return;
    try {
      _currentUser = _currentUser!.copyWith(cartId: cartId);
      await _db.collection('users').doc(_currentUser!.uid).set({
        'cartId': cartId,
      }, SetOptions(merge: true));
      await _saveCachedProfile(_currentUser!);
      notifyListeners();
    } catch (_) {}
  }

  /// Login with email and password
  Future<bool> signIn(String email, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    _suppressAuthListener = true;
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        // Ambil Firebase UID dan data user dari Firestore users/{UID}
        final ok = await _loadUserData(user.uid, user.email ?? email.trim());
        if (!ok) {
          // Jika data users/{UID} tidak ditemukan / dinonaktifkan: logout kembali
          await _auth.signOut();
          await _clearCachedProfile();
          _currentUser = null;
          _status = AuthStatus.unauthenticated;
          _isSessionVerified = true;
          _errorMessage = _errorMessage ?? 'Data akun tidak ditemukan.';
          notifyListeners();
          return false;
        }
        _status = AuthStatus.authenticated;
        _isSessionVerified = true;
        _errorMessage = null;
        notifyListeners();
        return true;
      }
      _status = AuthStatus.unauthenticated;
      _isSessionVerified = true;
      _errorMessage = 'Email atau password salah.';
      notifyListeners();
      return false;
    } on FirebaseAuthException catch (e) {
      _status = AuthStatus.unauthenticated;
      _isSessionVerified = true;
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential' ||
          e.code == 'invalid-email') {
        _errorMessage = 'Email atau password salah.';
      } else if (e.code == 'user-disabled') {
        _errorMessage = 'Akun dinonaktifkan.';
      } else if (e.code == 'too-many-requests') {
        _errorMessage = 'Terlalu banyak percobaan. Coba lagi nanti.';
      } else {
        _errorMessage = 'Email atau password salah.';
      }
      notifyListeners();
      return false;
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      _isSessionVerified = true;
      _errorMessage = _errorMessage ?? 'Email atau password salah.';
      notifyListeners();
      return false;
    } finally {
      _suppressAuthListener = false;
    }
  }

  /// Register a new user (Penjual or Admin)
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role, // 'seller' or 'admin'
    String? adminCode,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final cleanName = name.trim();
    final cleanEmail = email.trim();

    // Verifikasi kode admin
    if (role == 'admin') {
      if (adminCode?.trim() != 'KOPIADMIN26#') {
        _status = AuthStatus.unauthenticated;
        _errorMessage = 'Kode Admin tidak valid.';
        notifyListeners();
        return false;
      }
    }

    _suppressAuthListener = true;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final uid = credential.user!.uid;

      try {
        await credential.user?.updateDisplayName(cleanName);
      } catch (_) {}

      // Format data Firestore sesuai spesifikasi:
      // Seller: { "id": UID, "name": nama, "email": email, "role": "seller", "cartId": "" }
      // Admin: { "id": UID, "name": nama, "email": email, "role": "admin" }
      final Map<String, dynamic> userData;
      if (role == 'admin') {
        userData = {
          'id': uid,
          'name': cleanName,
          'email': cleanEmail,
          'role': 'admin',
        };
      } else {
        userData = {
          'id': uid,
          'name': cleanName,
          'email': cleanEmail,
          'role': 'seller',
          'cartId': '',
        };
      }

      await _db.collection('users').doc(uid).set(userData);

      // Setelah register berhasil: kembali ke halaman Login (logout session baru)
      await _auth.signOut();
      await _clearCachedProfile();
      _currentUser = null;
      _status = AuthStatus.unauthenticated;
      _isSessionVerified = true;
      _errorMessage = null;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _status = AuthStatus.unauthenticated;
      if (e.code == 'email-already-in-use') {
        _errorMessage = 'Email sudah digunakan.';
      } else if (e.code == 'weak-password') {
        _errorMessage = 'Password minimal 6 karakter.';
      } else if (e.code == 'invalid-email') {
        _errorMessage = 'Format email tidak valid.';
      } else {
        _errorMessage = _mapAuthError(e.code);
      }
      notifyListeners();
      return false;
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Gagal membuat akun: $e';
      notifyListeners();
      return false;
    } finally {
      _suppressAuthListener = false;
    }
  }

  /// Register a new Barista by Admin without logging out the Admin
  Future<String?> registerBaristaByAdmin({
    required String email,
    required String password,
    required String name,
    String? phone,
    String? cartId,
    String status = 'Aktif',
  }) async {
    final cleanEmail = email.trim();
    final cleanPassword = password.trim();
    final cleanName = name.trim();

    final tempAppName = 'BaristaWorker_${DateTime.now().millisecondsSinceEpoch}';
    FirebaseApp? tempApp;
    try {
      tempApp = await Firebase.initializeApp(
        name: tempAppName,
        options: Firebase.app().options,
      );

      final userCred = await FirebaseAuth.instanceFor(app: tempApp)
          .createUserWithEmailAndPassword(
        email: cleanEmail,
        password: cleanPassword,
      );

      final newUid = userCred.user!.uid;
      final newSeller = UserModel(
        uid: newUid,
        email: cleanEmail,
        name: cleanName,
        role: 'seller',
        cartId: (cartId != null && cartId.isNotEmpty) ? cartId : '',
        phone: phone?.trim(),
        status: status,
        rating: 5.0,
        joinedDate: DateTime.now().toIso8601String().split('T')[0],
      );

      await _db.collection('users').doc(newUid).set(newSeller.toMap());
      await FirebaseAuth.instanceFor(app: tempApp).signOut();
      return newUid;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e.code);
      rethrow;
    } catch (e) {
      _errorMessage = 'Gagal membuat akun barista: $e';
      rethrow;
    } finally {
      if (tempApp != null) {
        await tempApp.delete();
      }
    }
  }

  /// Provision Auth credentials for an existing barista who has no Auth account yet
  Future<String> provisionAuthForExistingBarista({
    required String oldDocUid,
    required String email,
    required String password,
    required UserModel seller,
  }) async {
    final cleanEmail = email.trim();
    final cleanPassword = password.trim();

    final tempAppName = 'BaristaProvision_${DateTime.now().millisecondsSinceEpoch}';
    FirebaseApp? tempApp;
    try {
      tempApp = await Firebase.initializeApp(
        name: tempAppName,
        options: Firebase.app().options,
      );

      final userCred = await FirebaseAuth.instanceFor(app: tempApp)
          .createUserWithEmailAndPassword(
        email: cleanEmail,
        password: cleanPassword,
      );

      final newAuthUid = userCred.user!.uid;
      
      final updatedSeller = seller.copyWith(
        uid: newAuthUid,
        email: cleanEmail,
      );
      await _db.collection('users').doc(newAuthUid).set(updatedSeller.toMap());
      
      if (oldDocUid != newAuthUid) {
        await _db.collection('users').doc(oldDocUid).delete();
      }

      await FirebaseAuth.instanceFor(app: tempApp).signOut();
      return newAuthUid;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e.code);
      rethrow;
    } finally {
      if (tempApp != null) {
        await tempApp.delete();
      }
    }
  }

  /// Register a new user (Admin use case for adding penjual)
  Future<bool> registerUser({
    required String email,
    required String password,
    required String name,
    required String role,
    String? cartId,
    String? phone,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      if (credential.user != null) {
        final uid = credential.user!.uid;
        final user = UserModel(
          uid: uid,
          email: email.trim(),
          name: name.trim(),
          role: role,
          cartId: cartId,
          phone: phone,
          joinedDate: DateTime.now().toIso8601String().split('T')[0],
        );

        await _db.collection('users').doc(uid).set(user.toMap());
        return true;
      }
      return false;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _mapAuthError(e.code);
      return false;
    } catch (e) {
      _errorMessage = 'Gagal mendaftarkan pengguna.';
      return false;
    }
  }

  void syncUserModel(UserModel updated) {
    if (_currentUser?.uid == updated.uid) {
      _currentUser = updated;
      _saveCachedProfile(updated);
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _suppressAuthListener = true;
    try {
      await _auth.signOut();
    } finally {
      _suppressAuthListener = false;
    }
    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    _isSessionVerified = true;
    await _clearCachedProfile();
    notifyListeners();
  }

  Future<void> sendPasswordReset(String email) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) {
      throw 'Alamat email tidak boleh kosong.';
    }
    try {
      await _auth.sendPasswordResetEmail(email: cleanEmail);
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          throw 'Email ($cleanEmail) belum terdaftar di sistem.';
        case 'invalid-email':
          throw 'Format email tidak valid.';
        case 'too-many-requests':
          throw 'Terlalu banyak permintaan reset. Silakan coba lagi beberapa saat lagi.';
        default:
          throw _mapAuthError(e.code);
      }
    } catch (e) {
      throw 'Gagal mengirim link reset password: $e';
    }
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'Email tidak terdaftar.';
      case 'wrong-password':
        return 'Password salah.';
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'user-disabled':
        return 'Akun dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      case 'email-already-in-use':
        return 'Email sudah digunakan.';
      case 'weak-password':
        return 'Password minimal 6 karakter.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      default:
        return 'Terjadi kesalahan: $code';
    }
  }
}
