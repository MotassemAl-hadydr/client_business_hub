import 'package:client_business_hub/views/auth/admin/admin_dashboard.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import 'package:firebase_core/firebase_core.dart';

class AuthController extends GetxController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Rx<UserModel?> currentUser = Rx<UserModel?>(null);
  RxBool isLoading = false.obs;

  // دالة تسجيل الدخول (تبقى كما هي لأن حسابات المدراء تُحفظ في المسار الرئيسي)
  Future<void> login(String email, String password) async {
    try {
      isLoading.value = true;

      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      DocumentSnapshot doc =
          await _firestore
              .collection('users')
              .doc(userCredential.user!.uid)
              .get();

      if (doc.exists) {
        UserModel user = UserModel.fromMap(
          doc.data() as Map<String, dynamic>,
          doc.id,
        );

        if (!user.isActive) {
          await logout();
          Get.snackbar(
            "خطأ",
            "هذا الحساب تم إيقافه، راجع الإدارة.",
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
          return;
        }

        currentUser.value = user;
        Get.snackbar(
          "نجاح",
          "تم تسجيل الدخول بنجاح",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );

        if (user.role == 'admin') {
          Get.offAll(() => const AdminDashboardScreen());
        } else {
          Get.snackbar(
            "تنبيه",
            "شاشات العمال والعملاء قيد التطوير",
            backgroundColor: Colors.orange,
            colorText: Colors.white,
          );
        }
      } else {
        Get.snackbar(
          "خطأ",
          "بيانات المستخدم غير موجودة",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        "خطأ في تسجيل الدخول",
        e.message ?? "حدث خطأ غير معروف",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      isLoading.value = true;
      await _auth.sendPasswordResetEmail(email: email.trim());
      Get.snackbar(
        "تم",
        "تم إرسال رابط استعادة كلمة المرور",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.blue,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        "خطأ",
        "تأكد من صحة البريد الإلكتروني",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    currentUser.value = null;
  }

  // دالة الإضافة المعزولة (هنا تم تطبيق التعديل السحابي الجديد)
  Future<void> addWorkerByAdmin({
    required String name,
    required String phone,
    required String email,
    required String password,
  }) async {
    try {
      isLoading.value = true;

      // 1. جلب معرف المدير صاحب الحساب
      String? adminId = _auth.currentUser?.uid;
      if (adminId == null) throw Exception("لا يوجد مستخدم مسجل الدخول");

      FirebaseApp tempApp = await Firebase.initializeApp(
        name: 'TemporaryRegister',
        options: Firebase.app().options,
      );

      UserCredential userCredential = await FirebaseAuth.instanceFor(
        app: tempApp,
      ).createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      UserModel newWorker = UserModel(
        uid: userCredential.user!.uid,
        name: name.trim(),
        phone: phone.trim(),
        email: email.trim(),
        role: 'worker',
        balance: 0.0,
        isActive: true,
        receiveWeeklySms: false,
      );

      // 2. حفظ بيانات العامل داخل مجلد المدير الخاص فقط (admins/adminId/users)
      await _firestore
          .collection('admins')
          .doc(adminId)
          .collection('users')
          .doc(newWorker.uid)
          .set(newWorker.toMap());

      await tempApp.delete();

      Get.back();
      Get.snackbar(
        "نجاح",
        "تمت إضافة العامل ($name) بنجاح!",
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        "خطأ",
        e.message ?? "حدث خطأ أثناء الإضافة",
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        "خطأ",
        e.toString().contains("مستخدم") ? e.toString() : "حدث خطأ غير متوقع",
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
