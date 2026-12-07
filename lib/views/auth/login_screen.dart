import 'package:client_business_hub/controllers/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'admin/admin_dashboard.dart';

// ---------------------------------------------------------
// 1. متحكم شاشة القفل
// ---------------------------------------------------------
class PinAuthController extends GetxController {
  final LocalAuthentication localAuth = LocalAuthentication();
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  RxBool isFirstTime = true.obs;
  RxBool isLoginMode =
      false.obs; // متغير جديد للتبديل بين تسجيل الدخول والإنشاء
  RxString enteredPin = ''.obs;
  RxString savedPin = ''.obs;
  RxString savedEmail = ''.obs;
  RxBool isLoading = false.obs;

  final emailController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    Get.put(AuthController());
    _checkSetup();
  }

  Future<void> _checkSetup() async {
    final prefs = await SharedPreferences.getInstance();
    savedPin.value = prefs.getString('user_pin') ?? '';
    savedEmail.value = prefs.getString('user_email') ?? '';

    // التعديل السحري هنا: نتأكد أن الرمز موجود + هناك جلسة نشطة في فايربيس
    if (savedPin.value.isNotEmpty && _firebaseAuth.currentUser != null) {
      isFirstTime.value = false;
      _authenticateWithBiometrics();
    } else {
      // إذا انتهت جلسة فايربيس أو تم مسحها، نظهر شاشة الدخول
      isFirstTime.value = true;
      // نضعه في وضع "تسجيل الدخول" تلقائياً إذا كان لديه بريد محفوظ
      if (savedEmail.value.isNotEmpty) {
        isLoginMode.value = true;
        emailController.text = savedEmail.value;
      }
    }
  }

  void addDigit(String digit) {
    if (enteredPin.value.length < 4) {
      enteredPin.value += digit;
    }
  }

  void removeDigit() {
    if (enteredPin.value.isNotEmpty) {
      enteredPin.value = enteredPin.value.substring(
        0,
        enteredPin.value.length - 1,
      );
    }
  }

  // دالة زر الدخول
  Future<void> submit() async {
    if (enteredPin.value.length < 4) {
      Get.snackbar(
        "تنبيه",
        "الرجاء إدخال رمز المرور كاملاً (4 أرقام)",
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    if (isFirstTime.value) {
      // ----------- حالة الإعداد لأول مرة (إنشاء حساب أو استرجاع) -----------
      if (emailController.text.isEmpty || !emailController.text.contains('@')) {
        Get.snackbar(
          "تنبيه",
          "الرجاء إدخال بريد إلكتروني صحيح",
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );
        return;
      }

      isLoading.value = true;
      try {
        if (isLoginMode.value) {
          // تسجيل الدخول بحساب موجود (استرجاع حساب)
          await _firebaseAuth.signInWithEmailAndPassword(
            email: emailController.text.trim(),
            password: "${enteredPin.value}00", // الرمز القديم هو كلمة المرور
          );
          Get.snackbar(
            "نجاح",
            "تم استرجاع حسابك وتسجيل الدخول بنجاح",
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        } else {
          // إنشاء حساب جديد
          await _firebaseAuth.createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: "${enteredPin.value}00",
          );
          Get.snackbar(
            "نجاح",
            "تم إعداد حسابك بنجاح",
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        }

        // إذا نجحت العملية (سواء إنشاء أو تسجيل دخول)، نحفظ البيانات محلياً
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_email', emailController.text.trim());
        await prefs.setString('user_pin', enteredPin.value);

        Get.offAll(() => AdminDashboardScreen());
      } on FirebaseAuthException catch (e) {
        // معالجة الأخطاء الذكية
        if (e.code == 'email-already-in-use') {
          Get.snackbar(
            "حساب موجود",
            "هذا البريد مسجل مسبقاً، الرجاء التبديل إلى (تسجيل الدخول) بالأسفل",
            backgroundColor: Colors.orange,
            colorText: Colors.white,
          );
        } else if (e.code == 'user-not-found' ||
            e.code == 'invalid-credential' ||
            e.code == 'wrong-password') {
          Get.snackbar(
            "خطأ",
            "البريد الإلكتروني أو الرمز القديم غير صحيح",
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
        } else {
          Get.snackbar(
            "خطأ",
            e.message ?? "حدث خطأ غير متوقع",
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
        }
      } finally {
        isLoading.value = false;
      }
    } else {
      // ----------- حالة الفتح العادية للتطبيق (موجود بيانات محلية) -----------
      if (enteredPin.value == savedPin.value) {
        Get.offAll(() => AdminDashboardScreen());
      } else {
        Get.snackbar(
          "خطأ",
          "رمز الدخول غير صحيح",
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        enteredPin.value = '';
      }
    }
  }

  Future<void> _authenticateWithBiometrics() async {
    try {
      bool canCheckBiometrics = await localAuth.canCheckBiometrics;
      if (canCheckBiometrics) {
        bool didAuthenticate = await localAuth.authenticate(
          localizedReason: 'قم بالبصم لفتح التطبيق',
          options: const AuthenticationOptions(
            biometricOnly: true,
            stickyAuth: true,
          ),
        );
        if (didAuthenticate) {
          Get.offAll(() => AdminDashboardScreen());
        }
      }
    } catch (e) {
      print("Error biometrics: $e");
    }
  }

  void forgotPassword() {
    Get.defaultDialog(
      title: "استعادة رمز المرور",
      middleText:
          "سيتم إرسال رابط إعادة التعيين إلى بريدك:\n${savedEmail.value}",
      confirmTextColor: Colors.white,
      buttonColor: Colors.blueAccent,
      onConfirm: () async {
        try {
          await _firebaseAuth.sendPasswordResetEmail(email: savedEmail.value);
          Get.back();
          Get.snackbar(
            "نجاح",
            "تم إرسال الرابط بنجاح",
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        } catch (e) {
          Get.snackbar(
            "خطأ",
            "فشل إرسال الرابط",
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
        }
      },
      textCancel: "إلغاء",
    );
  }
}

// ---------------------------------------------------------
// 2. واجهة المستخدم
// ---------------------------------------------------------
class LoginScreen extends StatelessWidget {
  LoginScreen({super.key});

  final PinAuthController controller = Get.put(PinAuthController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.blueAccent.withOpacity(0.1),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet,
                    size: 60,
                    color: Colors.blueAccent,
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  "كشف حساب شركة أحمد الحيدري",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 25),

                // حقل البريد
                Obx(
                  () =>
                      controller.isFirstTime.value
                          ? Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 40,
                              vertical: 10,
                            ),
                            child: TextField(
                              controller: controller.emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: "أدخل بريدك الإلكتروني هنا",
                                hintStyle: const TextStyle(color: Colors.grey),
                                prefixIcon: const Icon(
                                  Icons.email_outlined,
                                  color: Colors.blueAccent,
                                ),
                                filled: true,
                                fillColor: Colors.white.withOpacity(0.05),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          )
                          : const SizedBox.shrink(),
                ),

                // رسالة التوجيه (التي تعلو لوحة الأرقام)
                Obx(
                  () => Text(
                    controller.isFirstTime.value
                        ? (controller.isLoginMode.value
                            ? "أدخل رمز مرورك القديم (4 أرقام)"
                            : "قم بتعيين رمز مرور (4 أرقام)")
                        : "أدخل رمز الدخول",
                    style: TextStyle(fontSize: 16, color: Colors.grey[400]),
                  ),
                ),
                const SizedBox(height: 20),

                // النقاط التفاعلية
                Obx(
                  () => Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      bool isFilled =
                          index < controller.enteredPin.value.length;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        width: isFilled ? 20 : 16,
                        height: isFilled ? 20 : 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              isFilled ? Colors.blueAccent : Colors.transparent,
                          border: Border.all(
                            color: Colors.blueAccent,
                            width: 2,
                          ),
                        ),
                      );
                    }),
                  ),
                ),

                const SizedBox(height: 30),

                // لوحة الأرقام
                _buildNumberPad(),

                // زر إنشاء الحساب أو تسجيل الدخول
                Obx(
                  () => Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 50,
                      vertical: 20,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        onPressed:
                            controller.isLoading.value
                                ? null
                                : controller.submit,
                        child:
                            controller.isLoading.value
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : Text(
                                  controller.isFirstTime.value
                                      ? (controller.isLoginMode.value
                                          ? "تسجيل الدخول"
                                          : "إنشاء حساب")
                                      : "تسجيل الدخول",
                                  style: const TextStyle(
                                    fontSize: 18,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                      ),
                    ),
                  ),
                ),

                // زر التبديل بين وضع الدخول و وضع الإنشاء (يظهر فقط إذا لم يكن مسجلاً محلياً)
                Obx(
                  () =>
                      controller.isFirstTime.value
                          ? TextButton(
                            onPressed: () {
                              controller.isLoginMode.value =
                                  !controller.isLoginMode.value;
                              controller.enteredPin.value =
                                  ''; // تفريغ الرمز عند التبديل
                            },
                            child: Text(
                              controller.isLoginMode.value
                                  ? "ليس لديك حساب؟ إنشاء حساب جديد"
                                  : "لديك حساب مسبقاً؟ تسجيل الدخول",
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 15,
                              ),
                            ),
                          )
                          : const SizedBox.shrink(),
                ),

                // زر نسيت كلمة المرور
                Obx(
                  () =>
                      controller.isFirstTime.value
                          ? const SizedBox.shrink()
                          : TextButton(
                            onPressed: controller.forgotPassword,
                            child: const Text(
                              'نسيت كلمة المرور؟',
                              style: TextStyle(
                                color: Colors.blueAccent,
                                fontSize: 16,
                              ),
                            ),
                          ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumberPad() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 50),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildNumberButton("1"),
              _buildNumberButton("2"),
              _buildNumberButton("3"),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildNumberButton("4"),
              _buildNumberButton("5"),
              _buildNumberButton("6"),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildNumberButton("7"),
              _buildNumberButton("8"),
              _buildNumberButton("9"),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Obx(
                () =>
                    controller.isFirstTime.value
                        ? const SizedBox(width: 75)
                        : IconButton(
                          icon: const Icon(
                            Icons.fingerprint,
                            size: 45,
                            color: Colors.blueAccent,
                          ),
                          onPressed: controller._authenticateWithBiometrics,
                        ),
              ),
              _buildNumberButton("0"),
              IconButton(
                icon: const Icon(
                  Icons.backspace_outlined,
                  size: 33,
                  color: Colors.white70,
                ),
                onPressed: controller.removeDigit,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNumberButton(String digit) {
    return InkWell(
      onTap: () => controller.addDigit(digit),
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: 75,
        height: 75,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.03),
        ),
        child: Text(
          digit,
          style: const TextStyle(
            fontSize: 32,
            color: Colors.white,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
