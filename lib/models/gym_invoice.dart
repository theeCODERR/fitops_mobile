import 'package:cloud_firestore/cloud_firestore.dart';

class GymInvoice {
  const GymInvoice({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.invoiceNumber,
    required this.dueDate,
    required this.total,
    required this.paidAmount,
    required this.amountDue,
    required this.status,
    this.memberCode,
    this.paymentMethod,
    this.paymentReference,
    this.createdAt,
  });

  final String id;
  final String memberId;
  final String memberName;
  final String? memberCode;
  final String invoiceNumber;
  final String dueDate;
  final double total;
  final double paidAmount;
  final double amountDue;
  final String status;
  final String? paymentMethod;
  final String? paymentReference;
  final DateTime? createdAt;

  factory GymInvoice.fromDoc(String id, Map<String, dynamic> data) {
    DateTime? created;
    final raw = data['createdAt'];
    if (raw is Timestamp) created = raw.toDate();

    return GymInvoice(
      id: id,
      memberId: '${data['memberId'] ?? ''}',
      memberName: '${data['memberName'] ?? 'Member'}',
      memberCode: data['memberCode'] as String?,
      invoiceNumber: '${data['invoiceNumber'] ?? id}',
      dueDate: '${data['dueDate'] ?? ''}',
      total: (data['total'] as num?)?.toDouble() ?? 0,
      paidAmount: (data['paidAmount'] as num?)?.toDouble() ?? 0,
      amountDue: (data['amountDue'] as num?)?.toDouble() ?? 0,
      status: '${data['status'] ?? 'unpaid'}',
      paymentMethod: data['paymentMethod'] as String?,
      paymentReference: data['paymentReference'] as String?,
      createdAt: created,
    );
  }
}
