import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';
import '../models/menu_item_model.dart';
import 'auth_provider.dart';

class TransactionProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<TransactionModel> _transactions = [];
  bool _isLoading = true;
  String? _error;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  String? _activeUid;

  List<TransactionModel> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<TransactionModel> get todaysTransactions {
    final today = DateTime.now();
    return _transactions.where((t) {
      return t.createdAt.year == today.year &&
          t.createdAt.month == today.month &&
          t.createdAt.day == today.day;
    }).toList();
  }

  int get totalOmzetToday =>
      todaysTransactions.fold(0, (total, t) => total + t.totalAmount);
  int get totalTransactionsToday => todaysTransactions.length;

  // Weekly transactions (past 7 days)
  List<TransactionModel> get weeklyTransactions {
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    return _transactions.where((t) => t.createdAt.isAfter(sevenDaysAgo)).toList();
  }

  int get totalOmzetThisWeek =>
      weeklyTransactions.fold(0, (total, t) => total + t.totalAmount);

  // Monthly transactions (current month)
  List<TransactionModel> get monthlyTransactions {
    final now = DateTime.now();
    return _transactions.where((t) {
      return t.createdAt.year == now.year && t.createdAt.month == now.month;
    }).toList();
  }

  int get totalOmzetThisMonth =>
      monthlyTransactions.fold(0, (total, t) => total + t.totalAmount);

  List<TransactionModel> forCart(String cartId) {
    if (cartId.trim().isEmpty) return [];
    return todaysTransactions.where((t) => t.cartId == cartId).toList();
  }

  int omzetForCart(String cartId) =>
      forCart(cartId).fold(0, (total, t) => total + t.totalAmount);

  TransactionProvider();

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
    _sub = _db
        .collection('transactions')
        .snapshots()
        .listen((snap) {
      _transactions = snap.docs
          .map((d) => TransactionModel.fromMap(d.id, d.data()))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _isLoading = false;
      notifyListeners();
    }, onError: (err) {
      _listening = false;
      _isLoading = false;
      _error = err.toString();
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  /// Atomic transaction: verifies & deducts cart stock and adds the transaction record.
  Future<TransactionModel> addTransactionWithStockDeduction({
    required TransactionModel tx,
    required Map<String, int> deductMap,
  }) async {
    _error = null;
    final cartStocksRef = _db.collection('stock').doc('cartStocks');
    final txRef = _db.collection('transactions').doc();

    try {
      await _db.runTransaction((transaction) async {
        final cartStocksDoc = await transaction.get(cartStocksRef);
        final cartStocksData = cartStocksDoc.exists
            ? Map<String, dynamic>.from(cartStocksDoc.data() ?? {})
            : <String, dynamic>{};

        final cartMap = cartStocksData[tx.cartId] is Map
            ? Map<String, dynamic>.from(cartStocksData[tx.cartId] as Map)
            : <String, dynamic>{};

        deductMap.forEach((menuId, qty) {
          final current = (cartMap[menuId] as num?)?.toInt() ?? 0;
          if (current < qty) {
            throw Exception(
              'Stok tidak mencukupi untuk salah satu menu (tersedia: $current cup, diminta: $qty cup)',
            );
          }
          cartMap[menuId] = current - qty;
        });

        cartStocksData[tx.cartId] = cartMap;
        transaction.set(cartStocksRef, cartStocksData, SetOptions(merge: true));
        final cartStockDocRef = _db.collection('cart_stocks').doc(tx.cartId);
        transaction.set(cartStockDocRef, cartMap, SetOptions(merge: true));
        transaction.set(txRef, tx.toMap());
      });

      final savedModel = TransactionModel.fromMap(txRef.id, tx.toMap());
      if (!_transactions.any((t) => t.id == savedModel.id)) {
        _transactions.insert(0, savedModel);
      }
      notifyListeners();
      return savedModel;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<TransactionModel> addTransaction(TransactionModel tx) async {
    _error = null;
    try {
      final ref = await _db.collection('transactions').add(tx.toMap());
      final savedModel = TransactionModel.fromMap(ref.id, tx.toMap());
      _transactions.insert(0, savedModel);
      notifyListeners();
      return savedModel;
    } catch (e) {
      _error = e.toString();
      // Fallback: add locally
      final generatedId = 'TX-${DateTime.now().millisecondsSinceEpoch}';
      final newModel = TransactionModel(
        id: generatedId,
        cartId: tx.cartId,
        cartName: tx.cartName,
        sellerId: tx.sellerId,
        sellerName: tx.sellerName,
        items: tx.items,
        totalAmount: tx.totalAmount,
        paymentMethod: tx.paymentMethod,
        cashAmount: tx.cashAmount,
        changeAmount: tx.changeAmount,
        status: tx.status,
        createdAt: tx.createdAt,
      );
      _transactions.insert(0, newModel);
      notifyListeners();
      return newModel;
    }
  }

  // Best selling analysis
  Map<String, int> get bestSellingItems => bestSellingFor(todaysTransactions);

  Map<String, int> bestSellingFor(List<TransactionModel> txs) {
    final map = <String, int>{};
    for (final tx in txs) {
      for (final item in tx.items) {
        map[item.name] = (map[item.name] ?? 0) + item.qty;
      }
    }
    return Map.fromEntries(
      map.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );
  }

  // Best performing carts analysis (Cart Name/ID -> total omzet)
  List<MapEntry<String, int>> get bestPerformingCarts => bestPerformingCartsFor(_transactions);

  List<MapEntry<String, int>> bestPerformingCartsFor(
    List<TransactionModel> txs, {
    List<CartModel>? existingCarts,
  }) {
    final map = <String, int>{};
    for (final tx in txs) {
      if (existingCarts != null) {
        // Only include if the cart currently exists in existingCarts (omit deleted carts)
        CartModel? matched;
        for (final c in existingCarts) {
          if (c.id == tx.cartId ||
              (tx.cartName.isNotEmpty &&
                  c.name.trim().toLowerCase() == tx.cartName.trim().toLowerCase())) {
            matched = c;
            break;
          }
        }
        if (matched == null) continue; // Cart was deleted, omit from ranking
        final label = matched.name;
        map[label] = (map[label] ?? 0) + tx.totalAmount;
      } else {
        final label = tx.cartName.isNotEmpty
            ? tx.cartName
            : (tx.cartId.isNotEmpty ? tx.cartId : 'Gerobak');
        map[label] = (map[label] ?? 0) + tx.totalAmount;
      }
    }
    return map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }
}
