import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';
import 'firebase_options.dart';
import 'views/auth/login_screen.dart';

void main() async {
  // 1. هذه الدالة ضرورية جداً للتأكد من تهيئة التطبيق قبل الاتصال بفايربيس
  WidgetsFlutterBinding.ensureInitialized();

  // 2. تهيئة فايربيس بناءً على الملف الذي تم توليده تلقائياً
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 3. تشغيل التطبيق
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 4. استخدام GetMaterialApp بدلاً من MaterialApp العادي
    return GetMaterialApp(
      title: 'مدير الديون',
      debugShowCheckedModeBanner: false, // لإخفاء شريط الـ Debug الأحمر
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        useMaterial3: true,
      ),
      locale: const Locale('ar'),
      fallbackLocale: const Locale('ar'),
      builder: (context, child) {
        return Directionality(textDirection: TextDirection.rtl, child: child!);
      },
      // قمنا بوضع شاشة مؤقتة هنا حتى نبني شاشة تسجيل الدخول في الخطوة القادمة
      home: LoginScreen(),
    );
  }
}
