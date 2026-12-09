// lib/core/models/user_model.dart
class UserModel {
  final String uid;
  final String email;
  final String name;
  final String role; // 'admin' | 'penjual'
  final String? cartId;
  final String? phone;
  final double rating;
  final String status;
  final String joinedDate;

  const UserModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.cartId,
    this.phone,
    this.rating = 5.0,
    this.status = 'Aktif',
    this.joinedDate = '',
  });

  String get id => uid;
  bool get isAdmin => role.toLowerCase() == 'admin';
  bool get isSeller =>
      role.toLowerCase() == 'seller' || role.toLowerCase() == 'penjual';
  bool get isPenjual => isSeller;

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    final rawCartId = map['cartId'];
    final idVal = (map['id'] ?? uid).toString().trim();
    final roleVal = (map['role'] ?? 'seller').toString().trim().toLowerCase();
    return UserModel(
      uid: idVal.isNotEmpty ? idVal : uid,
      email: (map['email'] ?? '').toString().trim(),
      name: (map['name'] ?? '').toString().trim(),
      role: roleVal,
      cartId: (rawCartId != null && rawCartId.toString().trim().isNotEmpty)
          ? rawCartId.toString().trim()
          : null,
      phone: map['phone']?.toString(),
      rating: (map['rating'] ?? 5.0).toDouble(),
      status: (map['status'] ?? 'Aktif').toString(),
      joinedDate: (map['joinedDate'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'id': uid,
      'name': name,
      'email': email,
      'role': role,
    };
    if (role.toLowerCase() == 'admin') {
      if (cartId != null && cartId!.trim().isNotEmpty) {
        map['cartId'] = cartId;
      }
    } else {
      map['cartId'] = (cartId == null || cartId!.trim().isEmpty) ? '' : cartId;
    }
    if (phone != null && phone!.trim().isNotEmpty) {
      map['phone'] = phone;
    }
    map['rating'] = rating;
    map['status'] = status;
    if (joinedDate.isNotEmpty) {
      map['joinedDate'] = joinedDate;
    }
    return map;
  }

  static const _sentinel = Object();

  UserModel copyWith({
    String? uid,
    String? email,
    String? name,
    String? role,
    Object? cartId = _sentinel,
    bool clearCartId = false,
    Object? phone = _sentinel,
    bool clearPhone = false,
    double? rating,
    String? status,
    String? joinedDate,
  }) {
    final resolvedCartId = clearCartId
        ? null
        : (identical(cartId, _sentinel)
            ? this.cartId
            : (cartId == null || (cartId is String && cartId.trim().isEmpty)
                ? null
                : cartId.toString()));

    final resolvedPhone = clearPhone
        ? null
        : (identical(phone, _sentinel)
            ? this.phone
            : (phone == null || (phone is String && phone.trim().isEmpty)
                ? null
                : phone.toString()));

    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      cartId: resolvedCartId,
      phone: resolvedPhone,
      rating: rating ?? this.rating,
      status: status ?? this.status,
      joinedDate: joinedDate ?? this.joinedDate,
    );
  }
}
