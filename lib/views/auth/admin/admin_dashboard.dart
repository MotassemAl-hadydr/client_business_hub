import 'dart:io';
import 'package:client_business_hub/views/auth/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // تمت إضافة مكتبة المصادقة هنا
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/widgets.dart' as pw;
import 'customers_screen.dart';
import 'workers_screen.dart';
import 'merchants_screen.dart';
import 'reports_screen.dart';
import 'weekly_sms_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  void _logout() {
    Get.defaultDialog(
      title: "تسجيل الخروج",
      middleText: "هل أنت متأكد أنك تريد تسجيل الخروج من الحساب؟",
      confirmTextColor: Colors.white,
      buttonColor: Colors.redAccent,
      onConfirm: () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('user_pin');
        Get.offAll(() => LoginScreen());
      },
      textCancel: "إلغاء",
      cancelTextColor: Colors.black,
    );
  }

  // دالة الكاميرا والتحويل إلى PDF
  Future<void> _openCameraAndSelectUser(BuildContext context) async {
    Get.back(); // إغلاق القائمة الجانبية (Drawer)

    // 1. فتح الكاميرا
    final ImagePicker picker = ImagePicker();
    final XFile? photo = await picker.pickImage(source: ImageSource.camera);

    if (photo == null) return; // إذا تراجع المستخدم عن التصوير

    // جلب معرف المدير لعزل البيانات
    String adminId = FirebaseAuth.instance.currentUser!.uid;

    // 2. إظهار نافذة اختيار الشخص
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: Column(
          children: [
            const Text(
              "لمن تعود هذه الفاتورة؟",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            const Text(
              "سيتم تحويلها إلى PDF باسم الشخص ومشاركتها",
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 15),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                // استخدام المسار المعزول
                stream:
                    FirebaseFirestore.instance
                        .collection('admins')
                        .doc(adminId)
                        .collection('users')
                        .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text("لا توجد حسابات مسجلة"));
                  }

                  var users = snapshot.data!.docs;
                  return ListView.builder(
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      var user = users[index].data() as Map<String, dynamic>;
                      String name = user['name'] ?? 'بدون اسم';
                      String role = user['role'] ?? '';

                      IconData roleIcon = Icons.person;
                      Color roleColor = Colors.grey;
                      if (role == 'worker') {
                        roleIcon = Icons.engineering;
                        roleColor = Colors.green;
                      } else if (role == 'customer') {
                        roleIcon = Icons.people;
                        roleColor = Colors.orange;
                      } else if (role == 'merchant') {
                        roleIcon = Icons.storefront;
                        roleColor = Colors.purple;
                      }

                      return Card(
                        elevation: 0,
                        color: Colors.grey[50],
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: roleColor.withOpacity(0.1),
                            child: Icon(roleIcon, color: roleColor),
                          ),
                          title: Text(
                            name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          trailing: const Icon(
                            Icons.picture_as_pdf,
                            color: Colors.redAccent,
                          ),
                          onTap: () async {
                            Get.back(); // إغلاق قائمة الأسماء

                            // إظهار نافذة تحميل أثناء صناعة الـ PDF
                            Get.dialog(
                              const Center(child: CircularProgressIndicator()),
                              barrierDismissible: false,
                            );

                            try {
                              // 3. تحويل الصورة الملتقطة إلى PDF
                              final imageBytes = await photo.readAsBytes();
                              final pdf = pw.Document();
                              final image = pw.MemoryImage(imageBytes);

                              pdf.addPage(
                                pw.Page(
                                  margin: const pw.EdgeInsets.all(0),
                                  build: (pw.Context context) {
                                    return pw.Center(
                                      child: pw.Image(
                                        image,
                                        fit: pw.BoxFit.contain,
                                      ),
                                    );
                                  },
                                ),
                              );

                              // 4. حفظ الـ PDF في الملفات المؤقتة للتطبيق
                              final dir = await getTemporaryDirectory();
                              final safeName = name.replaceAll(' ', '_');
                              final filePath =
                                  '${dir.path}/فاتورة_$safeName.pdf';
                              final file = File(filePath);
                              await file.writeAsBytes(await pdf.save());

                              Get.back(); // إغلاق نافذة التحميل

                              // 5. مشاركة ملف الـ PDF
                              await Share.shareXFiles([
                                XFile(filePath),
                              ], text: 'مرفق فاتورة / مستند يخص: $name');
                            } catch (e) {
                              Get.back();
                              Get.snackbar(
                                "خطأ",
                                "حدث خطأ أثناء تحويل الصورة إلى PDF",
                                backgroundColor: Colors.red,
                                colorText: Colors.white,
                              );
                            }
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          FutureBuilder<SharedPreferences>(
            future: SharedPreferences.getInstance(),
            builder: (context, snapshot) {
              String email =
                  snapshot.data?.getString('user_email') ?? 'جاري التحميل...';

              return UserAccountsDrawerHeader(
                decoration: const BoxDecoration(color: Color(0xFF0F172A)),
                currentAccountPicture: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.cottage_outlined,
                    color: Color(0xFF0F172A),
                    size: 40,
                  ),
                ),
                accountName: const Text(
                  "شركة أحمد الحيدري",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
                accountEmail: Text(
                  email,
                  style: const TextStyle(color: Colors.white70),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt, color: Colors.blueAccent),
            title: const Text(
              'تصوير فاتورة (كاميرا)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            onTap: () => _openCameraAndSelectUser(context),
          ),
          const Divider(),
          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text(
              'تسجيل الخروج',
              style: TextStyle(
                color: Colors.redAccent,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            onTap: () {
              Get.back();
              _logout();
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      drawer: _buildDrawer(context),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text(
          "لوحة الإدارة",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "أهلاً بك، مهندس أحمد 👋",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                "إليك ملخص حسابات السوق اليوم",
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 20),

              _buildTotalDebtsCard(),

              const SizedBox(height: 30),
              const Text(
                "إدارة النظام",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 15),

              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 15,
                mainAxisSpacing: 15,
                childAspectRatio: 1.1,
                children: [
                  _buildDashboardCard(
                    title: "العمال",
                    icon: Icons.engineering,
                    color: Colors.green,
                    onTap: () => Get.to(() => WorkersScreen()),
                  ),
                  _buildDashboardCard(
                    title: "العملاء",
                    icon: Icons.people,
                    color: Colors.orange,
                    onTap: () => Get.to(() => CustomersScreen()),
                  ),
                  _buildDashboardCard(
                    title: "التجار",
                    icon: Icons.storefront,
                    color: Colors.purple,
                    onTap: () => Get.to(() => MerchantsScreen()),
                  ),
                  _buildDashboardCard(
                    title: "التقارير والإحصائيات",
                    icon: Icons.bar_chart,
                    color: Colors.redAccent,
                    onTap: () => Get.to(() => ReportsScreen()),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              InkWell(
                onTap: () => Get.to(() => WeeklySmsScreen()),
                borderRadius: BorderRadius.circular(15),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2E3192), Color(0xFF1BFFFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blueAccent.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.sms,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 15),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "إرسال التقرير الأسبوعي",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              "إرسال رسائل SMS للمحددين",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTotalDebtsCard() {
    // جلب معرف المدير لعزل البيانات
    String adminId = FirebaseAuth.instance.currentUser!.uid;

    return StreamBuilder<QuerySnapshot>(
      // استخدام المسار المعزول
      stream:
          FirebaseFirestore.instance
              .collection('admins')
              .doc(adminId)
              .collection('users')
              .snapshots(),
      builder: (context, snapshot) {
        double totalDebts = 0.0;

        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            var data = doc.data() as Map<String, dynamic>;
            double balance = (data['balance'] ?? 0.0).toDouble();
            if (balance > 0) totalDebts += balance;
          }
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Colors.blueAccent, Colors.lightBlue],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.4),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "إجمالي الديون بالسوق",
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "ريال ${totalDebts.toStringAsFixed(0)}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.account_balance_wallet,
                  color: Colors.white,
                  size: 35,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDashboardCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 35),
            ),
            const SizedBox(height: 15),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
