import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // تمت إضافة مكتبة المصادقة هنا
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import 'package:client_business_hub/services/pdf_service.dart';

class ReportsScreen extends StatelessWidget {
  ReportsScreen({super.key});

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // متغير تفاعلي للبحث عن الأشخاص
  final RxString searchQuery = ''.obs;

  @override
  Widget build(BuildContext context) {
    // جلب معرف المدير لعزل البيانات
    String adminId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text(
          "التقارير والإحصائيات",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // استخدام المسار المعزول
        stream:
            _firestore
                .collection('admins')
                .doc(adminId)
                .collection('users')
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.blueAccent),
            );
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                "لا توجد بيانات لعرض الإحصائيات",
                style: TextStyle(fontSize: 18),
              ),
            );
          }

          final allUsers = snapshot.data!.docs;

          // متغيرات حساب الإحصائيات
          double totalMarketDebt = 0.0;
          double totalPayables = 0.0;
          double workersDebt = 0.0;
          double customersDebt = 0.0;
          double merchantsDebt = 0.0;

          // معالجة البيانات للإحصائيات العامة
          for (var doc in allUsers) {
            var data = doc.data() as Map<String, dynamic>;
            double balance = (data['balance'] ?? 0.0).toDouble();
            String role = data['role'] ?? '';

            if (balance > 0) {
              totalMarketDebt += balance;
              if (role == 'worker') workersDebt += balance;
              if (role == 'customer') customersDebt += balance;
              if (role == 'merchant') merchantsDebt += balance;
            } else if (balance < 0) {
              totalPayables += balance.abs();
            }
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ==========================================
                // القسم الأول: نظرة عامة على السوق
                // ==========================================
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "نظرة عامة على أموال السوق",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 15),

                      // بطاقة الإجمالي الرئيسي
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF2E3192), Color(0xFF1BFFFF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.blueAccent.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.analytics_outlined,
                              color: Colors.white,
                              size: 40,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              "إجمالي الديون بالسوق",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              "${totalMarketDebt.toStringAsFixed(0)} ريال",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),

                      // بطاقات التوزيع المصغرة (عمال، عملاء، تجار)
                      Row(
                        children: [
                          Expanded(
                            child: _buildSmallStatCard(
                              "عملاء",
                              customersDebt,
                              Icons.people,
                              Colors.orange,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildSmallStatCard(
                              "عمال",
                              workersDebt,
                              Icons.engineering,
                              Colors.green,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildSmallStatCard(
                              "تجار",
                              merchantsDebt,
                              Icons.storefront,
                              Colors.purple,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 15),

                      // بطاقة المستحقات (أموال للآخرين)
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: Colors.red.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Colors.red,
                              size: 30,
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "مستحقات للآخرين (أموال عليك)",
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    "${totalPayables.toStringAsFixed(0)} ريال",
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // ==========================================
                // القسم الثاني: استخراج الكشوفات الختامية
                // ==========================================
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "استخراج كشف حساب ختامي (تفصيلي)",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        "اختر الحساب لاستخراج ملف PDF بجميع عملياته من أول يوم",
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                      const SizedBox(height: 15),

                      // شريط البحث
                      TextField(
                        onChanged: (value) => searchQuery.value = value,
                        decoration: InputDecoration(
                          hintText: "ابحث عن اسم العامل، التاجر، أو العميل...",
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Colors.blueAccent,
                          ),
                          filled: true,
                          fillColor: Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // قائمة الأشخاص التفاعلية
                      Obx(() {
                        // تصفية القائمة بناءً على البحث
                        var filteredUsers =
                            allUsers.where((doc) {
                              String name =
                                  (doc.data() as Map<String, dynamic>)['name']
                                      ?.toString()
                                      .toLowerCase() ??
                                  '';
                              return name.contains(
                                searchQuery.value.toLowerCase(),
                              );
                            }).toList();

                        if (filteredUsers.isEmpty) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Text("لم يتم العثور على تطابق"),
                            ),
                          );
                        }

                        return ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredUsers.length,
                          itemBuilder: (context, index) {
                            var user = filteredUsers[index];
                            var userData = user.data() as Map<String, dynamic>;

                            String name = userData['name'] ?? 'بدون اسم';
                            String role = userData['role'] ?? '';
                            double balance =
                                (userData['balance'] ?? 0.0).toDouble();

                            // تحديد أيقونة واسم الفئة
                            IconData roleIcon = Icons.person;
                            Color roleColor = Colors.grey;
                            String roleName = "";

                            if (role == 'worker') {
                              roleIcon = Icons.engineering;
                              roleColor = Colors.green;
                              roleName = "عامل";
                            } else if (role == 'customer') {
                              roleIcon = Icons.people;
                              roleColor = Colors.orange;
                              roleName = "عميل";
                            } else if (role == 'merchant') {
                              roleIcon = Icons.storefront;
                              roleColor = Colors.purple;
                              roleName = "تاجر";
                            }

                            return Card(
                              elevation: 0,
                              color: Colors.grey[50],
                              margin: const EdgeInsets.only(bottom: 10),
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
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  "الفئة: $roleName | الرصيد: ${balance.abs()} ريال",
                                ),
                                trailing: ElevatedButton.icon(
                                  onPressed: () {
                                    // استدعاء خدمة PDF لإنشاء تقرير الشخص
                                    PdfService.generateAndShareLedger(
                                      userId: user.id,
                                      userName: name,
                                      userRole: role,
                                      currentBalance: balance,
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.picture_as_pdf,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    "كشف ختامي",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.redAccent,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // تصميم البطاقات الإحصائية العلوية المصغرة
  Widget _buildSmallStatCard(
    String title,
    double amount,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 5),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            amount > 1000
                ? "${(amount / 1000).toStringAsFixed(1)}k"
                : amount.toStringAsFixed(0),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
