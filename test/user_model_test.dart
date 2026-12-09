import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_jurnal/core/models/user_model.dart';

void main() {
  group('UserModel Role and Serialization Tests', () {
    test('Seller user model creation and serialization', () {
      const seller = UserModel(
        uid: 'uid-seller-1',
        name: 'Budi Barista',
        email: 'budi@kopi.com',
        role: 'seller',
        cartId: 'cart-01',
      );

      expect(seller.id, 'uid-seller-1');
      expect(seller.isAdmin, isFalse);
      expect(seller.isSeller, isTrue);
      expect(seller.isPenjual, isTrue);

      final map = seller.toMap();
      expect(map['id'], 'uid-seller-1');
      expect(map['name'], 'Budi Barista');
      expect(map['email'], 'budi@kopi.com');
      expect(map['role'], 'seller');
      expect(map['cartId'], 'cart-01');

      final fromMap = UserModel.fromMap('uid-seller-1', map);
      expect(fromMap.id, 'uid-seller-1');
      expect(fromMap.role, 'seller');
      expect(fromMap.cartId, 'cart-01');
      expect(fromMap.isSeller, isTrue);
    });

    test('Seller with empty cartId serializes cartId as empty string', () {
      const seller = UserModel(
        uid: 'uid-seller-2',
        name: 'Ani Barista',
        email: 'ani@kopi.com',
        role: 'seller',
      );

      expect(seller.cartId, isNull);
      final map = seller.toMap();
      expect(map['cartId'], '');
    });

    test('Admin user model creation and serialization', () {
      const admin = UserModel(
        uid: 'uid-admin-1',
        name: 'Owner Kopi',
        email: 'owner@kopi.com',
        role: 'admin',
      );

      expect(admin.id, 'uid-admin-1');
      expect(admin.isAdmin, isTrue);
      expect(admin.isSeller, isFalse);
      expect(admin.isPenjual, isFalse);

      final map = admin.toMap();
      expect(map['id'], 'uid-admin-1');
      expect(map['name'], 'Owner Kopi');
      expect(map['email'], 'owner@kopi.com');
      expect(map['role'], 'admin');
      expect(map.containsKey('cartId'), isFalse);

      final fromMap = UserModel.fromMap('uid-admin-1', map);
      expect(fromMap.id, 'uid-admin-1');
      expect(fromMap.role, 'admin');
      expect(fromMap.isAdmin, isTrue);
    });

    test('Legacy penjual role backward compatibility', () {
      final map = {
        'id': 'uid-legacy-1',
        'name': 'Pak Joko',
        'email': 'joko@kopi.com',
        'role': 'penjual',
        'cartId': 'cart-02',
      };

      final legacyUser = UserModel.fromMap('uid-legacy-1', map);
      expect(legacyUser.isSeller, isTrue);
      expect(legacyUser.isPenjual, isTrue);
      expect(legacyUser.isAdmin, isFalse);
    });
  });
}
