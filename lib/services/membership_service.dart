import 'package:cloud_firestore/cloud_firestore.dart';

class MembershipService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Get all membership plans (live)
  Stream<QuerySnapshot> getMembershipPlans() {
    return _db.collection('membership').snapshots();
  }
}