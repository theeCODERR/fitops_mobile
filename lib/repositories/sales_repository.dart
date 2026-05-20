import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/analytics_service.dart';

class SalesRepository {
  SalesRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  Stream<List<SaleRow>> watchPosSales(String gymUid) {
    return _db
        .collection('gyms')
        .doc(gymUid)
        .collection('pos_sales')
        .orderBy('createdAt', descending: true)
        .limit(500)
        .snapshots()
        .map((s) => s.docs.map(_mapSale).toList());
  }

  Stream<List<SaleRow>> watchCafeSales(String gymUid) {
    return _db
        .collection('gyms')
        .doc(gymUid)
        .collection('cafe_sales')
        .orderBy('createdAt', descending: true)
        .limit(500)
        .snapshots()
        .map((s) => s.docs.map(_mapSale).toList());
  }

  SaleRow _mapSale(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    DateTime? created;
    final raw = data['createdAt'];
    if (raw is Timestamp) created = raw.toDate();
    return SaleRow(
      total: (data['total'] as num?)?.toDouble() ?? 0,
      createdAt: created,
      invoiceId: data['invoiceId'] as String?,
    );
  }
}
