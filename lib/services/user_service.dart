import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Save/update user profile
  Future<void> saveUserProfile({
    required String uid,
    required String name,
    required String email,
    required String phone,
    String role = 'customer',
  }) async {
    await _db.collection('users').doc(uid).set({
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Get user profile
  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    return doc.exists ? doc.data() : null;
  }

  // Get user role only — used at login/splash to decide which
  // home screen (customer/vendor/admin) to route to.
  Future<String> getUserRole(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return 'customer';
    final data = doc.data();
    // trim() guards against stray spaces typed into the Firestore console
    final role = (data?['role'] as String?)?.trim();
    return (role == null || role.isEmpty) ? 'customer' : role;
  }
}