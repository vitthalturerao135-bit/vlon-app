import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> seedFirestoreData() async {
  final db = FirebaseFirestore.instance;

  // ---------- PRICING ----------
  await db.collection('pricing').doc('wash_fold').set({
    'title': 'Wash & Fold',
    'items': [
      {'name': 'Regular wear', 'unit': 'kg', 'price': 49},
      {'name': 'Bedsheets & linen', 'unit': 'piece', 'price': 60},
    ],
  });

  await db.collection('pricing').doc('dry_clean').set({
    'title': 'Dry Clean',
    'items': [
      {'name': 'Shirt / T-shirt', 'unit': 'piece', 'price': 79},
      {'name': 'Trouser / Jeans', 'unit': 'piece', 'price': 99},
      {'name': 'Suit (2-piece)', 'unit': 'piece', 'price': 299},
      {'name': 'Saree', 'unit': 'piece', 'price': 199},
    ],
  });

  await db.collection('pricing').doc('iron_only').set({
    'title': 'Iron Only',
    'items': [
      {'name': 'Shirt / T-shirt', 'unit': 'piece', 'price': 15},
      {'name': 'Trouser / Jeans', 'unit': 'piece', 'price': 15},
      {'name': 'Saree', 'unit': 'piece', 'price': 30},
    ],
  });

  await db.collection('pricing').doc('steam_press').set({
    'title': 'Steam Press',
    'items': [
      {'name': 'Shirt / T-shirt', 'unit': 'piece', 'price': 20},
      {'name': 'Trouser / Jeans', 'unit': 'piece', 'price': 20},
      {'name': 'Kurta', 'unit': 'piece', 'price': 25},
    ],
  });

  // ---------- MEMBERSHIP ----------
  // Field names here match MembershipPlan.fromFirestore in
  // lib/screens/membership_screen.dart: name, monthlyPrice, tagline,
  // benefits, isRecommended.
  await db.collection('membership').doc('basic').set({
    'name': 'Basic',
    'monthlyPrice': 299,
    'tagline': 'For occasional laundry needs',
    'benefits': [
      '10% off on all orders',
      'Free pickup & delivery',
    ],
    'isRecommended': false,
  });

  await db.collection('membership').doc('pro').set({
    'name': 'Pro',
    'monthlyPrice': 599,
    'tagline': 'Best for regular users',
    'benefits': [
      '20% off on all orders',
      'Free pickup & delivery',
      'Priority scheduling',
    ],
    'isRecommended': true,
  });

  await db.collection('membership').doc('premium').set({
    'name': 'Premium',
    'monthlyPrice': 999,
    'tagline': 'Unlimited laundry, zero hassle',
    'benefits': [
      '30% off on all orders',
      'Free pickup & delivery',
      'Priority scheduling',
      'Dedicated support',
    ],
    'isRecommended': false,
  });

  // ignore: avoid_print
  print('✅ Firestore seeding complete!');
}