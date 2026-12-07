import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // إضافة مكتبة المصادقة
import 'package:get/get.dart';

class PdfService {
  static Future<void> generateAndShareLedger({
    required String userId,
    required String userName,
    required String userRole,
    required double currentBalance,
  }) async {
    try {
      Get.snackbar(
        "جاري التحضير",
        "يتم الآن تجهيز كشف الحساب...",
        backgroundColor: Colors.blueAccent,
        colorText: Colors.white,
      );

      // جلب معرف المدير لعزل البيانات
      String adminId = FirebaseAuth.instance.currentUser!.uid;

      // 1. جلب العمليات من قاعدة البيانات (بالمسار المعزول)
      QuerySnapshot snap =
          await FirebaseFirestore.instance
              .collection('admins')
              .doc(adminId)
              .collection('transactions')
              .where('user_id', isEqualTo: userId)
              .orderBy('date', descending: true)
              .get();

      final transactions = snap.docs;

      // 2. تحميل خط عربي لدعم النصوص (نستخدم خط Cairo من جوجل)
      final arabicFont = await PdfGoogleFonts.cairoRegular();
      final arabicFontBold = await PdfGoogleFonts.cairoBold();

      final pdf = pw.Document();

      // 3. تحديد نوع الرصيد
      String balanceText =
          currentBalance > 0
              ? "عليه ${currentBalance.abs()} ريال"
              : (currentBalance < 0
                  ? "له ${currentBalance.abs()} ريال"
                  : "مصفر");

      // 4. بناء هيكل الجدول
      final tableHeaders = [
        'التاريخ',
        'البيان',
        'سحب (عليه)',
        'تسديد (له)',
        'الرصيد',
      ];

      final tableData =
          transactions.map((doc) {
            var trans = doc.data() as Map<String, dynamic>;
            bool isDebt = trans['type'] == 'debt';
            DateTime date = (trans['date'] as Timestamp).toDate();
            String dateStr = '${date.year}-${date.month}-${date.day}';

            double amount = (trans['amount'] as num).toDouble();
            double balanceAfter =
                trans.containsKey('balance_after')
                    ? (trans['balance_after'] as num).toDouble()
                    : 0.0;
            String status =
                balanceAfter > 0 ? "عليه" : (balanceAfter < 0 ? "له" : "");

            return [
              dateStr,
              trans['note'],
              isDebt ? amount.toString() : '-',
              !isDebt ? amount.toString() : '-',
              '${balanceAfter.abs()} $status',
            ];
          }).toList();

      // 5. تصميم صفحة الـ PDF
      // 5. تصميم صفحة الـ PDF
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(
            30,
          ), // إضافة هوامش آمنة للصفحة بالكامل
          theme: pw.ThemeData.withFont(base: arabicFont, bold: arabicFontBold),
          textDirection: pw.TextDirection.rtl,
          build:
              (context) => [
                // ترويسة التقرير مع إضافة مسافة داخلية (Padding)
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 10),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'كشف حساب تفصيلي',
                        style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blue900,
                        ),
                      ),
                      pw.Text(
                        'شركة أحمد الحيدري',
                        style: pw.TextStyle(
                          fontSize: 18,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                // ... (باقي كود الحاوية والجدول يبقى كما هو)

                // معلومات العميل والرصيد
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(8),
                    ),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'الاسم: $userName',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'الرصيد النهائي: $balanceText',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.red900,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                // جدول العمليات
                pw.TableHelper.fromTextArray(
                  headers: tableHeaders,
                  data: tableData,
                  border: pw.TableBorder.all(color: PdfColors.grey400),
                  headerStyle: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                  headerDecoration: const pw.BoxDecoration(
                    color: PdfColors.blueGrey800,
                  ),
                  cellAlignment: pw.Alignment.center,
                  cellStyle: const pw.TextStyle(fontSize: 12),
                  rowDecoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(color: PdfColors.grey300),
                    ),
                  ),
                ),

                // تذييل الصفحة
                pw.SizedBox(height: 30),
                pw.Center(
                  child: pw.Text(
                    'تم إصدار هذا الكشف آلياً من نظام كشف حساب',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey,
                    ),
                  ),
                ),
              ],
        ),
      );

      // 6. حفظ الملف في ذاكرة الهاتف المؤقتة
      final output = await getTemporaryDirectory();
      final file = File('${output.path}/كشف_حساب_$userName.pdf');
      await file.writeAsBytes(await pdf.save());

      // 7. مشاركة الملف
      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'مرفق كشف حساب: $userName');
    } catch (e) {
      print("PDF Error: $e");
      Get.snackbar(
        "خطأ في التصدير",
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 6),
      );
    }
  }
}
