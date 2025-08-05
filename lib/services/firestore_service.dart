import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  // ─────────────────────────────────────────────────────────────
  // 📌 SHOPS
  // ─────────────────────────────────────────────────────────────
  Future<void> addShop({
    required String shopId,
    required String name,
    required double latitude,
    required double longitude,
    required String ownerEmail,
    required String ownerName,
    required String status,
    required String imageUrl,
  }) async {
    await _db.collection('shops').doc(shopId).set({
      'id': shopId,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'ownerEmail': ownerEmail,
      'ownerName': ownerName,
      'status': status,
      'imageUrl': imageUrl,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await createOrUpdateShopOwner(email: ownerEmail, name: ownerName);
  }

  Future<List<Map<String, dynamic>>> getAllShops() async {
    final query = await _db.collection('shops').get();
    return query.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  Future<Map<String, dynamic>?> getShopByOwnerEmail(String email) async {
    final query = await _db
        .collection('shops')
        .where('ownerEmail', isEqualTo: email)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      return query.docs.first.data();
    }
    return null;
  }

  // ─────────────────────────────────────────────────────────────
  // 📌 DISCOUNTS
  // ─────────────────────────────────────────────────────────────
  Future<void> addDiscount({
    required String discountId,
    required String shopId,
    required String productType,
    required String description,
    required DateTime validUntil,
    required String discountType,
    required String discountValue,
    required int originalPrice,
    int? discountedPrice,
  }) async {
    final discountData = {
      'id': discountId,
      'shopId': shopId,
      'productType': productType,
      'description': description,
      'validUntil': validUntil.toIso8601String(),
      'discountType': discountType,
      'discountValue': discountValue,
      'originalPrice': originalPrice,
      'timestamp': FieldValue.serverTimestamp(),
    };

    if (discountedPrice != null) {
      discountData['discountedPrice'] = discountedPrice;
    }

    await _db.collection('discounts').doc(discountId).set(discountData);
  }

  Future<List<Map<String, dynamic>>> getDiscounts() async {
    final query = await _db.collection('discounts').get();
    return query.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  Future<List<Map<String, dynamic>>> getDiscountsForShop(String shopId) async {
    final query = await _db
        .collection('discounts')
        .where('shopId', isEqualTo: shopId)
        .get();

    return query.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  Future<void> deleteDiscount(String discountId) async {
    await _db.collection('discounts').doc(discountId).delete();
  }

  Future<void> updateDiscount({
    required String discountId,
    String? productType,
    String? description,
    DateTime? validUntil,
    int? originalPrice,
    int? discountedPrice,
  }) async {
    Map<String, dynamic> updates = {};
    if (productType != null) updates['productType'] = productType;
    if (description != null) updates['description'] = description;
    if (validUntil != null) updates['validUntil'] = validUntil.toIso8601String();
    if (originalPrice != null) updates['originalPrice'] = originalPrice;
    if (discountedPrice != null) updates['discountedPrice'] = discountedPrice;

    await _db.collection('discounts').doc(discountId).update(updates);
  }

  Future<List<Map<String, dynamic>>> filterDiscountsByDate({
    required String shopId,
    required DateTime from,
    required DateTime to,
  }) async {
    final query = await _db
        .collection('discounts')
        .where('shopId', isEqualTo: shopId)
        .where('validUntil', isGreaterThanOrEqualTo: from.toIso8601String())
        .where('validUntil', isLessThanOrEqualTo: to.toIso8601String())
        .get();

    return query.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  // ─────────────────────────────────────────────────────────────
  // 📌 SHOP OWNERS
  // ─────────────────────────────────────────────────────────────
  Future<void> createOrUpdateShopOwner({
    required String email,
    String name = '',
  }) async {
    final docRef = _db.collection('shopOwners').doc(email);
    final snapshot = await docRef.get();

    if (snapshot.exists) {
      final current = snapshot.data()!;
      final count = current['numberOfShops'] ?? 0;
      await docRef.update({
        'numberOfShops': count + 1,
      });
    } else {
      await docRef.set({
        'email': email,
        'name': name,
        'numberOfShops': 1,
      });
    }
  }

  Future<Map<String, dynamic>?> getShopOwner(String email) async {
    final doc = await _db.collection('shopOwners').doc(email).get();
    return doc.exists ? doc.data() as Map<String, dynamic> : null;
  }
}
