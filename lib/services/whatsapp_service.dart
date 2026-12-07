import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

class WhatsAppService {
  static Future<void> sendLedgerText({
    required String userId,
    required String userName,
    required String phone,
    required double currentBalance,
  }) async {
    try {
      Get.snackbar(
        "جاري التحضير",
        "يتم الآن تجهيز رسالة الواتساب...",
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );

      // 1. جلب العمليات من قاعدة البيانات (آخر 5 عمليات فقط لتكون الرسالة خفيفة)
      QuerySnapshot snap =
          await FirebaseFirestore.instance
              .collection('transactions')
              .where('user_id', isEqualTo: userId)
              .orderBy('date', descending: true)
              .limit(5)
              .get();

      // 2. صياغة الرصيد
      String balanceText =
          currentBalance > 0
              ? "عليك ${currentBalance.abs()} ريال"
              : (currentBalance < 0
                  ? "لك ${currentBalance.abs()} ريال"
                  : "مصفر (0)");

      // 3. كتابة نص الرسالة
      String message = "مرحباً $userName،\n\n";
      message += "📊 *كشف حساب مختصر*\n";
      message += "الرصيد النهائي: *$balanceText*\n";
      message += "----------------------\n";

      if (snap.docs.isEmpty) {
        message += "لا توجد عمليات مسجلة.\n";
      } else {
        message += "آخر العمليات المسجلة:\n";
        for (var doc in snap.docs) {
          var trans = doc.data() as Map<String, dynamic>;
          bool isDebt = trans['type'] == 'debt';
          double amount = (trans['amount'] as num).toDouble();
          String action = isDebt ? "🔴 عليه (سحب/أعمال)" : "🟢 له (تسديد/مواد)";
          message += "▪️ ${trans['note']} | $amount ريال ($action)\n";
        }
      }
      message += "----------------------\n";
      message += "تم الإرسال عبر نظام إدارة المقاولات.";

      // 4. تشفير النص وتعديل رقم الهاتف (لليمن نضيف 967)
      String encodedMessage = Uri.encodeComponent(message);
      String formattedPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
      if (formattedPhone.length == 9 && formattedPhone.startsWith('7')) {
        formattedPhone = '967$formattedPhone';
      }

      // 5. فتح الواتساب
      Uri waUri;
      if (Platform.isAndroid) {
        waUri = Uri.parse(
          'whatsapp://send?phone=$formattedPhone&text=$encodedMessage',
        );
      } else {
        waUri = Uri.parse('https://wa.me/$formattedPhone?text=$encodedMessage');
      }

      if (await canLaunchUrl(waUri)) {
        await launchUrl(waUri);
      } else {
        Get.snackbar(
          "خطأ",
          "تطبيق واتساب غير مثبت أو الرقم غير صحيح",
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        "خطأ",
        "حدث خطأ أثناء التجهيز",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }
}
