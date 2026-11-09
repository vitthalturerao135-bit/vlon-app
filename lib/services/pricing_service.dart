import 'package:cloud_firestore/cloud_firestore.dart';

class PricingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Get all pricing categories (live) — each doc has a `title` and an
  // `items` array, matching PricingScreen's PricingCategory shape.
  Stream<QuerySnapshot> getPricingCategories() {
    return _db.collection('pricing').snapshots();
  }
}