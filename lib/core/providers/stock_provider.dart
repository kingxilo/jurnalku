import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';
import 'auth_provider.dart';

class StockProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // cartStocks: { cartId: { menuId: qty } }
  final Map<String, Map<String, int>> _cartStocks = {};

  // warehouseStock: { menuId: qty }
  Map<String, int> _warehouseStock = {};

  // menuAvailability: { cartId: { menuId: bool } }
  final Map<String, Map<String, bool>> _menuAvailability = {};

  // Refill requests
  List<RefillRequestModel> _refillRequests = [];
  String? _error;
  final List<StreamSubscription<dynamic>> _subs = [];
  String? _activeUid;

  Map<String, Map<String, int>> get cartStocks => _cartStocks;
  Map<String, int> get warehouseStock => _warehouseStock;
  Map<String, Map<String, bool>> get menuAvailability => _menuAvailability;
  List<RefillRequestModel> get refillRequests => _refillRequests;
  String? get error => _error;

  List<RefillRequestModel> get pendingRefillRequests =>
      _refillRequests.where((r) => r.status == 'Menunggu').toList();

  int getCartStock(String cartId, String menuId) {
    if (cartId.isEmpty) return 0;
    final cartMap = _cartStocks[cartId];
    if (cartMap != null && cartMap.containsKey(menuId)) {
      return cartMap[menuId]!;
    }
    return 0;
  }

  bool isMenuAvailable(String cartId, String menuId) =>
      (_menuAvailability[cartId] ?? {})[menuId] ?? true;

  Map<String, int> getCartStockMap(String cartId) {
    if (_cartStocks.containsKey(cartId)) {
      return Map<String, int>.from(_cartStocks[cartId]!);
    }
    return {};
  }

  StockProvider();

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
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _listening = false;
    _activeUid = null;
    _error = null;
  }

  void _restartListening() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _listening = false;
    _startListening();
  }

  void _startListening() {
    if (_listening) return;
    _listening = true;
    _error = null;

    _subs.add(_db.collection('stock').doc('warehouse').snapshots().listen((snap) {
      if (snap.exists && snap.data() != null) {
        final data = snap.data()!;
        _warehouseStock = {};
        data.forEach((k, v) {
          if (v is num) {
            _warehouseStock[k] = v.toInt();
          }
        });
        notifyListeners();
      }
    }, onError: (e) {
      _listening = false;
      _error = e.toString();
    }));

    _subs.add(_db.collection('stock').doc('cartStocks').snapshots().listen((snap) {
      if (snap.exists && snap.data() != null) {
        snap.data()!.forEach((cartId, stockData) {
          if (stockData is Map) {
            final parsed = <String, int>{};
            stockData.forEach((k, v) {
              if (v is num) {
                parsed[k.toString()] = v.toInt();
              }
            });
            _cartStocks[cartId] = parsed;
          }
        });
        notifyListeners();
      }
    }, onError: (e) {
      _listening = false;
      _error = e.toString();
    }));

    // Also listen to cart_stocks collection if data is structured per cart document
    _subs.add(_db.collection('cart_stocks').snapshots().listen((snap) {
      if (snap.docs.isNotEmpty) {
        for (var doc in snap.docs) {
          final stockData = doc.data();
          final stockMap = <String, int>{};
          stockData.forEach((k, v) {
            if (v is num) {
              stockMap[k] = v.toInt();
            }
          });
          if (stockMap.isNotEmpty) {
            _cartStocks[doc.id] = stockMap;
          }
        }
        notifyListeners();
      }
    }, onError: (e) {
      _listening = false;
      _error = e.toString();
    }));

    // Listen to cart_menu_status collection (per-cart menu status)
    _subs.add(_db.collection('cart_menu_status').snapshots().listen((snap) {
      if (snap.docs.isNotEmpty) {
        for (var doc in snap.docs) {
          final cartId = doc.id;
          final avData = doc.data();
          final cartMap = _menuAvailability.putIfAbsent(cartId, () => {});
          avData.forEach((k, v) {
            if (v is bool) {
              cartMap[k] = v;
            }
          });
        }
        notifyListeners();
      }
    }, onError: (e) {
      _listening = false;
      _error = e.toString();
    }));

    _subs.add(_db.collection('stock').doc('availability').snapshots().listen((snap) {
      if (snap.exists && snap.data() != null) {
        snap.data()!.forEach((cartId, avData) {
          if (avData is Map) {
            final target = _menuAvailability.putIfAbsent(cartId, () => {});
            avData.forEach((k, v) {
              if (v is bool) target[k.toString()] = v;
            });
          }
        });
        notifyListeners();
      }
    }, onError: (e) {
      _listening = false;
      _error = e.toString();
    }));

    _subs.add(_db
        .collection('refillRequests')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snap) {
      _refillRequests = snap.docs
          .map((d) => RefillRequestModel.fromMap(d.id, d.data()))
          .toList();
      notifyListeners();
    }, onError: (e) {
      _listening = false;
      _error = e.toString();
    }));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    super.dispose();
  }

  Future<void> toggleMenuAvailability(String cartId, String menuId) async {
    final cleanCartId = cartId.trim();
    if (cleanCartId.isEmpty) {
      throw Exception('Gerobak belum dipilih.');
    }
    final current = isMenuAvailable(cleanCartId, menuId);
    final nextState = !current;
    _menuAvailability.putIfAbsent(cleanCartId, () => {})[menuId] = nextState;
    notifyListeners();
    try {
      // Simpan status per gerobak ke collection cart_menu_status
      await _db.collection('cart_menu_status').doc(cleanCartId).set({
        menuId: nextState,
      }, SetOptions(merge: true));
      // Sinkronisasi juga ke doc availability
      await _db.collection('stock').doc('availability').set({
        cleanCartId: {menuId: nextState}
      }, SetOptions(merge: true));
    } catch (e) {
      _menuAvailability.putIfAbsent(cleanCartId, () => {})[menuId] = current;
      notifyListeners();
      debugPrint('Error toggleMenuAvailability: $e');
      rethrow;
    }
  }

  Future<void> deductCartStock(
      String cartId, Map<String, int> itemsToDeduct) async {
    _error = null;
    final cartStocksRef = _db.collection('stock').doc('cartStocks');
    try {
      await _db.runTransaction((transaction) async {
        final cartStocksDoc = await transaction.get(cartStocksRef);
        final cartStocksData = cartStocksDoc.exists
            ? Map<String, dynamic>.from(cartStocksDoc.data() ?? {})
            : <String, dynamic>{};

        final cartMap = cartStocksData[cartId] is Map
            ? Map<String, dynamic>.from(cartStocksData[cartId] as Map)
            : <String, dynamic>{};

        itemsToDeduct.forEach((menuId, qty) {
          final current = (cartMap[menuId] as num?)?.toInt() ?? 0;
          if (current < qty) {
            throw Exception('Stok tidak mencukupi (tersedia: $current cup, diminta: $qty cup)');
          }
          cartMap[menuId] = current - qty;
        });

        cartStocksData[cartId] = cartMap;
        transaction.set(cartStocksRef, cartStocksData, SetOptions(merge: true));
        final cartStockDocRef = _db.collection('cart_stocks').doc(cartId);
        transaction.set(cartStockDocRef, cartMap, SetOptions(merge: true));
      });
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> transferToCart(
      String cartId, List<Map<String, dynamic>> items) async {
    _error = null;
    final warehouseRef = _db.collection('stock').doc('warehouse');
    final cartStocksRef = _db.collection('stock').doc('cartStocks');

    try {
      await _db.runTransaction((transaction) async {
        final warehouseDoc = await transaction.get(warehouseRef);
        final cartStocksDoc = await transaction.get(cartStocksRef);

        final warehouseData = warehouseDoc.exists
            ? Map<String, dynamic>.from(warehouseDoc.data() ?? {})
            : <String, dynamic>{};
        final cartStocksData = cartStocksDoc.exists
            ? Map<String, dynamic>.from(cartStocksDoc.data() ?? {})
            : <String, dynamic>{};

        final cartMap = cartStocksData[cartId] is Map
            ? Map<String, dynamic>.from(cartStocksData[cartId] as Map)
            : <String, dynamic>{};

        for (final item in items) {
          final menuId = item['menuId'] as String;
          final qty = (item['qty'] as num).toInt();
          final currentWarehouse =
              (warehouseData[menuId] as num?)?.toInt() ?? 0;

          if (currentWarehouse < qty) {
            throw Exception('Stok gudang tidak mencukupi (tersedia: $currentWarehouse cup, diminta: $qty cup)');
          }

          final currentCart = (cartMap[menuId] as num?)?.toInt() ?? 0;
          final newWarehouse = currentWarehouse - qty;
          final newCart = currentCart + qty;

          warehouseData[menuId] = newWarehouse;
          cartMap[menuId] = newCart;
        }

        cartStocksData[cartId] = cartMap;
        transaction.set(warehouseRef, warehouseData, SetOptions(merge: true));
        transaction.set(cartStocksRef, cartStocksData, SetOptions(merge: true));
        final cartStockDocRef = _db.collection('cart_stocks').doc(cartId);
        transaction.set(cartStockDocRef, cartMap, SetOptions(merge: true));
      });
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> addRefillRequest(RefillRequestModel request) async {
    _error = null;
    try {
      await _db.collection('refillRequests').add(request.toMap());
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> approveRefillRequest(String reqId) async {
    _error = null;
    final reqRef = _db.collection('refillRequests').doc(reqId);
    final warehouseRef = _db.collection('stock').doc('warehouse');
    final cartStocksRef = _db.collection('stock').doc('cartStocks');

    try {
      await _db.runTransaction((transaction) async {
        final reqDoc = await transaction.get(reqRef);
        if (!reqDoc.exists) throw Exception('Request refill tidak ditemukan');
        final reqData = reqDoc.data()!;
        if (reqData['status'] != 'Menunggu') {
          throw Exception('Request sudah diproses (${reqData['status']})');
        }

        final cartId = reqData['cartId'] as String;
        final menuId = reqData['menuId'] as String;
        final qty = (reqData['qtyRequested'] as num).toInt();

        final warehouseDoc = await transaction.get(warehouseRef);
        final cartStocksDoc = await transaction.get(cartStocksRef);

        final warehouseData = warehouseDoc.exists
            ? Map<String, dynamic>.from(warehouseDoc.data() ?? {})
            : <String, dynamic>{};
        final cartStocksData = cartStocksDoc.exists
            ? Map<String, dynamic>.from(cartStocksDoc.data() ?? {})
            : <String, dynamic>{};

        final currentWarehouse =
            (warehouseData[menuId] as num?)?.toInt() ?? 0;
        if (currentWarehouse < qty) {
          throw Exception('Stok gudang tidak cukup untuk menyetujui request (sisa: $currentWarehouse cup, diminta: $qty cup)');
        }

        final cartMap = cartStocksData[cartId] is Map
            ? Map<String, dynamic>.from(cartStocksData[cartId] as Map)
            : <String, dynamic>{};
        final currentCart = (cartMap[menuId] as num?)?.toInt() ?? 0;

        warehouseData[menuId] = currentWarehouse - qty;
        cartMap[menuId] = currentCart + qty;
        cartStocksData[cartId] = cartMap;

        transaction.set(warehouseRef, warehouseData, SetOptions(merge: true));
        transaction.set(cartStocksRef, cartStocksData, SetOptions(merge: true));
        final cartStockDocRef = _db.collection('cart_stocks').doc(cartId);
        transaction.set(cartStockDocRef, cartMap, SetOptions(merge: true));
        transaction.update(reqRef, {'status': 'Disetujui'});
      });
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> rejectRefillRequest(String reqId) async {
    _error = null;
    try {
      await _db
          .collection('refillRequests')
          .doc(reqId)
          .update({'status': 'Ditolak'});
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> addWarehouseStock(String menuId, int qty) async {
    final current = _warehouseStock[menuId] ?? 0;
    _warehouseStock[menuId] = current + qty;
    notifyListeners();
    try {
      await _db.collection('stock').doc('warehouse').set(
        {menuId: FieldValue.increment(qty)},
        SetOptions(merge: true),
      );
    } catch (e) {
      _warehouseStock[menuId] = current;
      notifyListeners();
      debugPrint('Error addWarehouseStock: $e');
      rethrow;
    }
  }

  Future<void> setCartStock(String cartId, String menuId, int qty) async {
    _cartStocks.putIfAbsent(cartId, () => {})[menuId] = qty;
    notifyListeners();
    try {
      await _db.collection('stock').doc('cartStocks').set({
        cartId: {menuId: qty}
      }, SetOptions(merge: true));
      await _db.collection('cart_stocks').doc(cartId).set({
        menuId: qty
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error setCartStock: $e');
      rethrow;
    }
  }
}
