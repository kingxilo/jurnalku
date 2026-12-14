import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionItem {
  final String menuId;
  final String name;
  final int price;
  final int qty;
  final String sugar;
  final String ice;

  const TransactionItem({
    required this.menuId,
    required this.name,
    required this.price,
    required this.qty,
    this.sugar = 'Normal',
    this.ice = 'Normal',
  });

  int get subtotal => price * qty;

  TransactionItem copyWith({
    String? menuId,
    String? name,
    int? price,
    int? qty,
    String? sugar,
    String? ice,
  }) {
    return TransactionItem(
      menuId: menuId ?? this.menuId,
      name: name ?? this.name,
      price: price ?? this.price,
      qty: qty ?? this.qty,
      sugar: sugar ?? this.sugar,
      ice: ice ?? this.ice,
    );
  }

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      menuId: map['menuId'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] ?? 0).toInt(),
      qty: (map['qty'] ?? 1).toInt(),
      sugar: map['sugar'] ?? 'Normal',
      ice: map['ice'] ?? 'Normal',
    );
  }

  Map<String, dynamic> toMap() => {
        'menuId': menuId,
        'name': name,
        'price': price,
        'qty': qty,
        'sugar': sugar,
        'ice': ice,
      };
}

class TransactionModel {
  final String id;
  final String cartId;
  final String cartName;
  final String sellerId;
  final String sellerName;
  final List<TransactionItem> items;
  final int totalAmount;
  final String paymentMethod;
  final int cashAmount;
  final int changeAmount;
  final String status;
  final DateTime createdAt;

  const TransactionModel({
    required this.id,
    required this.cartId,
    required this.cartName,
    required this.sellerId,
    required this.sellerName,
    required this.items,
    required this.totalAmount,
    required this.paymentMethod,
    this.cashAmount = 0,
    this.changeAmount = 0,
    this.status = 'Selesai',
    required this.createdAt,
  });

  int get totalQty => items.fold(0, (total, item) => total + item.qty);

  factory TransactionModel.fromMap(String id, Map<String, dynamic> map) {
    return TransactionModel(
      id: id,
      cartId: map['cartId'] ?? '',
      cartName: map['cartName'] ?? '',
      sellerId: map['sellerId'] ?? '',
      sellerName: map['sellerName'] ?? '',
      items: ((map['items'] as List?) ?? [])
          .map((i) => TransactionItem.fromMap(Map<String, dynamic>.from(i)))
          .toList(),
      totalAmount: (map['totalAmount'] ?? 0).toInt(),
      paymentMethod: map['paymentMethod'] ?? 'QRIS',
      cashAmount: (map['cashAmount'] ?? 0).toInt(),
      changeAmount: (map['changeAmount'] ?? 0).toInt(),
      status: map['status'] ?? 'Selesai',
      createdAt: _parseDate(map['createdAt']),
    );
  }

  static DateTime _parseDate(dynamic val) {
    if (val == null) return DateTime.now();
    if (val is Timestamp) return val.toDate();
    if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
    if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
    return DateTime.now();
  }

  Map<String, dynamic> toMap() => {
        'cartId': cartId,
        'cartName': cartName,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'items': items.map((i) => i.toMap()).toList(),
        'totalAmount': totalAmount,
        'paymentMethod': paymentMethod,
        'cashAmount': cashAmount,
        'changeAmount': changeAmount,
        'status': status,
        'createdAt': Timestamp.fromDate(createdAt),
        'createdAtMillis': createdAt.millisecondsSinceEpoch,
      };
}

// Refill Request Model
class RefillRequestModel {
  final String id;
  final String cartId;
  final String cartName;
  final String sellerId;
  final String sellerName;
  final String menuId;
  final String menuName;
  final int qtyRequested;
  final String status; // 'Menunggu' | 'Disetujui' | 'Ditolak'
  final DateTime createdAt;

  const RefillRequestModel({
    required this.id,
    required this.cartId,
    required this.cartName,
    required this.sellerId,
    required this.sellerName,
    required this.menuId,
    required this.menuName,
    required this.qtyRequested,
    this.status = 'Menunggu',
    required this.createdAt,
  });

  factory RefillRequestModel.fromMap(String id, Map<String, dynamic> map) {
    return RefillRequestModel(
      id: id,
      cartId: map['cartId'] ?? '',
      cartName: map['cartName'] ?? '',
      sellerId: map['sellerId'] ?? '',
      sellerName: map['sellerName'] ?? '',
      menuId: map['menuId'] ?? '',
      menuName: map['menuName'] ?? '',
      qtyRequested: (map['qtyRequested'] ?? 0).toInt(),
      status: map['status'] ?? 'Menunggu',
      createdAt: TransactionModel._parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'cartId': cartId,
        'cartName': cartName,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'menuId': menuId,
        'menuName': menuName,
        'qtyRequested': qtyRequested,
        'status': status,
        'createdAt': Timestamp.fromDate(createdAt),
        'createdAtMillis': createdAt.millisecondsSinceEpoch,
      };
}
