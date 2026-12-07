import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionModel {
  final String id;
  final String userId; // معرف الشخص صاحب الحساب
  final double amount; // المبلغ
  final String type; // نوع العملية: 'debt' (دين/سحب) أو 'payment' (تسديد/دفعة)
  final String note; // ملاحظات (البيان)
  final DateTime date; // التاريخ والوقت

  TransactionModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.type,
    required this.note,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'amount': amount,
      'type': type,
      'note': note,
      'date': Timestamp.fromDate(date),
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map, String docId) {
    return TransactionModel(
      id: docId,
      userId: map['user_id'] ?? '',
      amount: (map['amount'] ?? 0.0).toDouble(),
      type: map['type'] ?? 'debt',
      note: map['note'] ?? '',
      date: (map['date'] as Timestamp).toDate(),
    );
  }
}
