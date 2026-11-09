import 'package:cloud_firestore/cloud_firestore.dart';

class AddressService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Add new address for a user
  Future<String> addAddress({
    required String userId,
    required String label,
    required String fullAddress,
    required double lat,
    required double lng,
    bool isDefault = false,
  }) async {
    final docRef = await _db
        .collection('users')
        .doc(userId)
        .collection('addresses')
        .add({
      'label': label,
      'fullAddress': fullAddress,
      'lat': lat,
      'lng': lng,
      'isDefault': isDefault,
    });
    return docRef.id;
  }

  // Get all addresses of a user (live)
  Stream<QuerySnapshot> getUserAddresses(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('addresses')
        .snapshots();
  }

  // Update an address
  Future<void> updateAddress({
    required String userId,
    required String addressId,
    required Map<String, dynamic> updatedData,
  }) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('addresses')
        .doc(addressId)
        .update(updatedData);
  }

  // Delete an address
  Future<void> deleteAddress(String userId, String addressId) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('addresses')
        .doc(addressId)
        .delete();
  }
}