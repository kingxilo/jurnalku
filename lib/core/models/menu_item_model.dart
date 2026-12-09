// lib/core/models/menu_item_model.dart
class MenuItemModel {
  final String id;
  final String name;
  final String category;
  final int price;
  final int cost;
  final String description;
  final String imageUrl;
  final bool available;

  const MenuItemModel({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.cost,
    this.description = '',
    this.imageUrl = '',
    this.available = true,
  });

  int get margin => price - cost;
  double get marginPercent => price > 0 ? (margin / price) * 100 : 0;

  factory MenuItemModel.fromMap(String id, Map<String, dynamic> map) {
    return MenuItemModel(
      id: id,
      name: map['name'] ?? '',
      category: map['category'] ?? 'Espresso Based',
      price: (map['price'] ?? 0).toInt(),
      cost: (map['cost'] ?? 0).toInt(),
      description: map['description'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      available: map['available'] ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'price': price,
        'cost': cost,
        'description': description,
        'imageUrl': imageUrl,
        'available': available,
      };

  MenuItemModel copyWith({
    String? id,
    String? name,
    String? category,
    int? price,
    int? cost,
    String? description,
    String? imageUrl,
    bool? available,
  }) {
    return MenuItemModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      cost: cost ?? this.cost,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      available: available ?? this.available,
    );
  }
}

// lib/core/models/cart_model.dart (gerobak)
class CartModel {
  final String id;
  final String name;
  final String location;
  final String sellerId;
  final String sellerName;
  final String status;
  final String shift;

  const CartModel({
    required this.id,
    required this.name,
    required this.location,
    this.sellerId = '',
    this.sellerName = '',
    this.status = 'Online',
    this.shift = '',
  });

  bool get isOnline => status == 'Online';

  factory CartModel.fromMap(String id, Map<String, dynamic> map) {
    return CartModel(
      id: id,
      name: map['name'] ?? '',
      location: map['location'] ?? '',
      sellerId: map['sellerId'] ?? '',
      sellerName: map['sellerName'] ?? '',
      status: map['status'] ?? 'Online',
      shift: map['shift'] ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'location': location,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'status': status,
        'shift': shift,
      };

  static const _sentinel = Object();

  CartModel copyWith({
    String? name,
    String? location,
    Object? sellerId = _sentinel,
    Object? sellerName = _sentinel,
    bool clearSeller = false,
    String? status,
    String? shift,
  }) {
    return CartModel(
      id: id,
      name: name ?? this.name,
      location: location ?? this.location,
      sellerId: clearSeller
          ? ''
          : (identical(sellerId, _sentinel)
              ? this.sellerId
              : (sellerId as String? ?? '')),
      sellerName: clearSeller
          ? ''
          : (identical(sellerName, _sentinel)
              ? this.sellerName
              : (sellerName as String? ?? '')),
      status: status ?? this.status,
      shift: shift ?? this.shift,
    );
  }
}
