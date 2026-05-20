import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/member_status.dart';
import '../models/gym_invoice.dart';
import '../models/gym_member.dart';

class InvoiceSummary {
  const InvoiceSummary({
    required this.revenueThisMonth,
    required this.pendingAmount,
    required this.pendingCount,
  });

  final double revenueThisMonth;
  final double pendingAmount;
  final int pendingCount;
}

class InvoicesRepository {
  InvoicesRepository({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  /// Same as web: collectionGroup invoices where gymId == gymUid
  Stream<List<GymInvoice>> watchGymInvoices(String gymUid) {
    return _db
        .collectionGroup('invoices')
        .where('gymId', isEqualTo: gymUid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => GymInvoice.fromDoc(d.id, d.data())).toList());
  }

  Stream<List<GymInvoice>> watchMemberInvoices(String gymUid, String memberId) {
    return _db
        .collection('gyms')
        .doc(gymUid)
        .collection('members')
        .doc(memberId)
        .collection('invoices')
        .snapshots()
        .map((s) {
      final list = s.docs.map((d) => GymInvoice.fromDoc(d.id, d.data())).toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  Future<InvoiceSummary> fetchSummary(String gymUid, {List<GymMember>? members}) async {
    final snap = await _db.collectionGroup('invoices').where('gymId', isEqualTo: gymUid).get();
    final invoices = snap.docs.map((d) => GymInvoice.fromDoc(d.id, d.data())).toList();
    final memberList = members ??
        (await _db.collection('gyms').doc(gymUid).collection('members').limit(300).get())
            .docs
            .map((d) => GymMember.fromDoc(d.id, d.data()))
            .toList();
    return _summaryFromInvoices(invoices, memberList);
  }

  InvoiceSummary _summaryFromInvoices(List<GymInvoice> invoices, List<GymMember> memberList) {
    final expired = expiredMemberIds(memberList);
    final now = DateTime.now();
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    double revenue = 0;
    double pending = 0;
    var pendingCount = 0;

    for (final inv in invoices) {
      if (!expired.contains(inv.memberId) && inv.createdAt != null) {
        final key = '${inv.createdAt!.year}-${inv.createdAt!.month.toString().padLeft(2, '0')}';
        if (key == monthKey) revenue += inv.paidAmount;
      }
      if (inv.amountDue > 0 && inv.status != 'paid') {
        pending += inv.amountDue;
        pendingCount++;
      }
    }
    return InvoiceSummary(
      revenueThisMonth: revenue,
      pendingAmount: pending,
      pendingCount: pendingCount,
    );
  }

  Future<String> createInvoice({
    required String gymUid,
    required String memberId,
    required String dueDate,
    required double total,
    double paidAmount = 0,
    String? paymentMethod,
    String? paymentReference,
  }) async {
    final memberSnap = await _db.collection('gyms').doc(gymUid).collection('members').doc(memberId).get();
    if (!memberSnap.exists) throw Exception('Member not found');
    final member = memberSnap.data()!;
    final amountDue = (total - paidAmount).clamp(0, double.infinity);
    final status = amountDue <= 0
        ? 'paid'
        : paidAmount > 0
            ? 'partial'
            : 'unpaid';
    final invNum =
        'INV-${DateTime.now().toIso8601String().substring(0, 10).replaceAll('-', '')}-${DateTime.now().millisecond.toRadixString(36).toUpperCase()}';

    final ref = await _db
        .collection('gyms')
        .doc(gymUid)
        .collection('members')
        .doc(memberId)
        .collection('invoices')
        .add({
      'gymId': gymUid,
      'memberId': memberId,
      'memberName': member['fullName'] ?? 'Member',
      'memberCode': member['memberCode'],
      'invoiceNumber': invNum,
      'dueDate': dueDate,
      'total': total,
      'paidAmount': paidAmount,
      'amountDue': amountDue,
      'status': status,
      'paymentMethod': paymentMethod,
      'paymentReference': paymentReference,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (paidAmount > 0) {
      await _db.collection('gyms').doc(gymUid).collection('members').doc(memberId).update({
        'lastPaymentAmount': paidAmount,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return ref.id;
  }

  Future<void> recordPayment({
    required String gymUid,
    required String memberId,
    required String invoiceId,
    required double amount,
    String? method,
    String? reference,
  }) async {
    final ref = _db
        .collection('gyms')
        .doc(gymUid)
        .collection('members')
        .doc(memberId)
        .collection('invoices')
        .doc(invoiceId);
    final snap = await ref.get();
    if (!snap.exists) throw Exception('Invoice not found');
    final data = snap.data()!;
    final total = (data['total'] as num?)?.toDouble() ?? 0;
    final prevPaid = (data['paidAmount'] as num?)?.toDouble() ?? 0;
    final paidAmount = prevPaid + amount;
    final amountDue = (total - paidAmount).clamp(0, double.infinity);
    final status = amountDue <= 0 ? 'paid' : 'partial';
    await ref.update({
      'paidAmount': paidAmount,
      'amountDue': amountDue,
      'status': status,
      if (method != null) 'paymentMethod': method,
      if (reference != null) 'paymentReference': reference,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await _db.collection('gyms').doc(gymUid).collection('members').doc(memberId).update({
      'lastPaymentAmount': amount,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
