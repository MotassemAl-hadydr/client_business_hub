import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // إضافة مكتبة المصادقة
import 'package:get/get.dart';
import 'package:telephony/telephony.dart';

class WeeklySmsScreen extends StatefulWidget {
  const WeeklySmsScreen({super.key});

  @override
  State<WeeklySmsScreen> createState() => _WeeklySmsScreenState();
}

class _WeeklySmsScreenState extends State<WeeklySmsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Telephony telephony = Telephony.instance;
  bool isSending = false;

  Future<void> sendWeeklySmsToAll() async {
    bool? permissionsGranted = await telephony.requestPhoneAndSmsPermissions;
    if (permissionsGranted == null || !permissionsGranted) {
      Get.snackbar(
        "تنبيه",
        "يجب منح التطبيق صلاحية إرسال الرسائل.",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    setState(() => isSending = true);

    try {
      // جلب معرف المدير לעزل البيانات
      String adminId = FirebaseAuth.instance.currentUser!.uid;

      // 1. جلب جميع المستخدمين التابعين لهذا المدير فقط
      QuerySnapshot usersSnapshot =
          await _firestore
              .collection('admins')
              .doc(adminId)
              .collection('users')
              .get();

      int successCount = 0;

      for (var doc in usersSnapshot.docs) {
        var userData = doc.data() as Map<String, dynamic>;

        String name = userData['name'] ?? 'بدون اسم';
        String phone = userData['phone'] ?? '';
        double balance = (userData['balance'] ?? 0.0).toDouble();
        bool isActive = userData['is_active'] ?? true;
        bool receiveSms = userData['receive_weekly_sms'] == true;

        if (receiveSms == false || isActive == false || phone.isEmpty) {
          continue;
        }

        String balanceText =
            balance > 0
                ? "متبقي عليك: ${balance.abs()} ريال"
                : "متبقي لك: ${balance.abs()} ريال";

        String message =
            "المكرم/$name\nالرصيد النهائي: $balanceText\n(مرسل آلياً)";
        String formattedPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');

        await telephony.sendSms(
          to: formattedPhone,
          message: message,
          statusListener: (SendStatus status) {
            if (status == SendStatus.SENT) {
              print("✅ تم الإرسال للشبكة: $formattedPhone ($name)");
            }
          },
        );
        successCount++;

        await Future.delayed(const Duration(seconds: 3));
      }
      Get.snackbar(
        "اكتملت المهمة",
        "تم إرسال ($successCount) رسالة تقرير أسبوعي بنجاح.",
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      print("SMS Error: $e");
      Get.snackbar(
        "خطأ",
        "تفاصيل الخطأ: $e",
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
      );
    } finally {
      setState(() => isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التقرير الأسبوعي SMS'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.mark_email_read,
                size: 100,
                color: Colors.blueAccent,
              ),
              const SizedBox(height: 20),
              const Text(
                'إرسال التقرير الأسبوعي',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'سيقوم النظام بإرسال رسالة SMS تلقائية في الخلفية تحتوي على الرصيد النهائي لكل الأشخاص الذين قمت بتحديدهم مسبقاً (عمال، تجار، عملاء).',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 40),
              isSending
                  ? const Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 10),
                      Text('جاري إرسال الرسائل... يرجى الانتظار'),
                    ],
                  )
                  : ElevatedButton.icon(
                    onPressed: sendWeeklySmsToAll,
                    icon: const Icon(Icons.send, color: Colors.white),
                    label: const Text(
                      'إرسال لجميع المحددين الآن',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
