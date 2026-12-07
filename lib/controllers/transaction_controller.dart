import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TransactionController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  RxBool isLoading = false.obs;

  // دالة إضافة عملية جديدة (دين أو تسديد)
  Future<void> addTransaction({
    required String userId,
    required double amount,
    required String type, // 'debt' أو 'payment'
    required String note,
  }) async {
    try {
      isLoading.value = true;

      // 1. جلب معرف المدير (العزل السحابي)
      String? adminId = _auth.currentUser?.uid;
      if (adminId == null) throw Exception("لا يوجد مستخدم مسجل الدخول");

      DocumentReference transactionRef =
          _firestore
              .collection('admins')
              .doc(adminId)
              .collection('transactions')
              .doc();

      DocumentReference userRef = _firestore
          .collection('admins')
          .doc(adminId)
          .collection('users')
          .doc(userId);

      await _firestore.runTransaction((transaction) async {
        DocumentSnapshot userSnapshot = await transaction.get(userRef);
        if (!userSnapshot.exists) throw Exception("حساب المستخدم غير موجود!");

        Map<String, dynamic> userData =
            userSnapshot.data() as Map<String, dynamic>;

        double currentBalance = (userData['balance'] ?? 0.0).toDouble();
        double newBalance =
            type == 'debt' ? currentBalance + amount : currentBalance - amount;

        Map<String, dynamic> transactionData = {
          'user_id': userId,
          'amount': amount,
          'type': type,
          'note': note,
          'balance_after': newBalance,
          'date': FieldValue.serverTimestamp(),
        };

        // حفظ العملية وتحديث الرصيد
        transaction.set(transactionRef, transactionData);
        transaction.update(userRef, {'balance': newBalance});
      });

      // إغلاق النافذة وإظهار رسالة النجاح
      Get.back();
      Get.snackbar(
        "نجاح",
        "تم تسجيل العملية بنجاح",
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );

      // 💡 (تم حذف كود إرسال الـ SMS من هنا لكي تتولى شاشة LedgerScreen المهمة بناءً على المربع الذي تختاره)
    } catch (e) {
      Get.snackbar(
        "خطأ",
        e.toString().contains("مستخدم")
            ? e.toString()
            : "حدث خطأ أثناء تسجيل العملية",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
