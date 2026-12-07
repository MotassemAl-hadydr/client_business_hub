import 'dart:io' show Platform;
import 'package:url_launcher/url_launcher.dart';

class SmsService {
  static Future<void> sendTransactionSms(
    String phone,
    String name,
    String role,
    double amount,
    double newBalance,
    String type,
  ) async {
    // 1. تحديد حالة الرصيد النهائي بكل وضوح
    String balanceText = "";
    if (newBalance > 0) {
      balanceText =
          "متبقي عليك: ${newBalance.abs()} ريال"; // عليه التزام للمقاول
    } else if (newBalance < 0) {
      balanceText =
          "متبقي لك: ${newBalance.abs()} ريال"; // دفع بزيادة (له عند المقاول)
    } else {
      balanceText = "الحساب مصفر (0 ريال)";
    }

    String message = "";

    // 2. صياغة الرسالة حسب نوع الشخص
    if (role == 'worker') {
      // العامل
      String action = type == 'debt' ? 'سلفة' : 'يومية/مستحقات';
      message =
          "الأخ/ $name\nتم تسجيل ($action) بقيمة $amount ريال.\nالرصيد الإجمالي: $balanceText.";
    } else if (role == 'merchant') {
      // التاجر
      String action =
          type == 'debt' ? 'دفعة نقدية مسددة لك' : 'سحب مواد من عندك';
      message =
          "المكرم/ $name\nتم تسجيل ($action) بقيمة $amount ريال.\nالرصيد الإجمالي: $balanceText.";
    } else {
      // العميل
      // توضيح دقيق للعميل: إذا debt فهي أعمال تضاف على حسابه، إذا payment فهي دفعة تسدد من حسابه
      String action =
          type == 'debt' ? 'أعمال مضافة على حسابك' : 'دفعة مستلمة منك';
      message =
          "العميل المحترم/ $name\nتم تسجيل ($action) بقيمة $amount ريال.\nالرصيد الإجمالي: $balanceText.";
    }

    // تشفير النص لكي يقبله الرابط
    String encodedMessage = Uri.encodeComponent(message);
    Uri smsUri;

    if (Platform.isAndroid) {
      smsUri = Uri.parse('sms:$phone?body=$encodedMessage');
    } else {
      smsUri = Uri(
        scheme: 'sms',
        path: phone,
        queryParameters: <String, String>{'body': message},
      );
    }

    if (await canLaunchUrl(smsUri)) {
      await launchUrl(smsUri);
    }
  }
}
