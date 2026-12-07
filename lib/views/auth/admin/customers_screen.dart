import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // إضافة مكتبة المصادقة
import 'package:get/get.dart';
import 'ledger_screen.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';

class CustomersScreen extends StatelessWidget {
  CustomersScreen({super.key});

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // جلب معرف المدير
  String get adminId => FirebaseAuth.instance.currentUser!.uid;

  // دالة إضافة العميل
  Future<void> _addCustomer(
    String name,
    String phone,
    double creditLimit,
    bool receiveSms,
  ) async {
    try {
      await _firestore
          .collection('admins')
          .doc(adminId)
          .collection('users')
          .add({
            'name': name,
            'phone': phone,
            'role': 'customer',
            'balance': 0.0,
            'credit_limit': creditLimit,
            'is_active': true,
            'receive_weekly_sms': receiveSms,
          });
      Get.back();
      Get.snackbar(
        "نجاح",
        "تمت إضافة العميل بنجاح",
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        "خطأ",
        "لم يتم حفظ العميل، تأكد من اتصالك بالإنترنت",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void _showAddCustomerDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final creditLimitController = TextEditingController();
    RxBool receiveSms = false.obs;

    Get.defaultDialog(
      title: "إضافة عميل جديد",
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'اسم العميل',
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneController,
              decoration: InputDecoration(
                labelText: 'رقم الهاتف (لرسائل SMS)',
                prefixIcon: const Icon(Icons.phone),
                // الأيقونة الجديدة التي ستفتح جهات الاتصال
                suffixIcon: IconButton(
                  icon: const Icon(
                    Icons.contact_phone,
                    color: Colors.blueAccent,
                  ),
                  onPressed: () async {
                    final contact =
                        await FlutterNativeContactPicker().selectPhoneNumber();
                    final phoneNumber = contact?.selectedPhoneNumber;

                    if (phoneNumber != null) {
                      phoneController.text =
                          phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');

                      if (nameController.text.isEmpty &&
                          contact?.fullName != null) {
                        nameController.text = contact!.fullName!;
                      }
                    }
                  },
                ),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: creditLimitController,
              decoration: const InputDecoration(
                labelText: 'سقف الدين المسموح (ريال)',
                prefixIcon: Icon(Icons.money_off),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            Obx(
              () => CheckboxListTile(
                title: const Text(
                  "استلام تقرير نهاية الأسبوع (SMS)",
                  style: TextStyle(fontSize: 14),
                ),
                activeColor: Colors.orange,
                contentPadding: EdgeInsets.zero,
                value: receiveSms.value,
                onChanged: (bool? value) {
                  receiveSms.value = value ?? false;
                },
              ),
            ),
          ],
        ),
      ),
      confirm: ElevatedButton(
        onPressed: () {
          if (nameController.text.isNotEmpty &&
              phoneController.text.isNotEmpty) {
            double limit = double.tryParse(creditLimitController.text) ?? 0.0;
            _addCustomer(
              nameController.text,
              phoneController.text,
              limit,
              receiveSms.value,
            );
          } else {
            Get.snackbar(
              "تنبيه",
              "الرجاء إدخال الاسم ورقم الهاتف",
              backgroundColor: Colors.orange,
              colorText: Colors.white,
            );
          }
        },
        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
        child: const Text("حفظ", style: TextStyle(color: Colors.white)),
      ),
      cancel: TextButton(
        onPressed: () => Get.back(),
        child: const Text("إلغاء"),
      ),
    );
  }

  Future<void> _updateCustomer(
    String docId,
    String newName,
    String newPhone,
    double newLimit,
    bool receiveSms,
  ) async {
    await _firestore
        .collection('admins')
        .doc(adminId)
        .collection('users')
        .doc(docId)
        .update({
          'name': newName,
          'phone': newPhone,
          'credit_limit': newLimit,
          'receive_weekly_sms': receiveSms,
        });
    Get.back();
    Get.snackbar(
      "نجاح",
      "تم التعديل بنجاح",
      backgroundColor: Colors.green,
      colorText: Colors.white,
    );
  }

  void _showEditCustomerDialog(
    String docId,
    String currentName,
    String currentPhone,
    double currentLimit,
    bool currentReceiveSms,
  ) {
    final nameController = TextEditingController(text: currentName);
    final phoneController = TextEditingController(text: currentPhone);
    final creditLimitController = TextEditingController(
      text: currentLimit.toString(),
    );
    RxBool receiveSms = currentReceiveSms.obs;

    Get.defaultDialog(
      title: "تعديل بيانات العميل",
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'اسم العميل'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(labelText: 'رقم الهاتف'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: creditLimitController,
              decoration: const InputDecoration(labelText: 'سقف الدين (ريال)'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            Obx(
              () => CheckboxListTile(
                title: const Text(
                  "استلام تقرير نهاية الأسبوع (SMS)",
                  style: TextStyle(fontSize: 14),
                ),
                activeColor: Colors.orange,
                contentPadding: EdgeInsets.zero,
                value: receiveSms.value,
                onChanged: (bool? value) {
                  receiveSms.value = value ?? false;
                },
              ),
            ),
          ],
        ),
      ),
      confirm: ElevatedButton(
        onPressed: () {
          double limit = double.tryParse(creditLimitController.text) ?? 0.0;
          _updateCustomer(
            docId,
            nameController.text,
            phoneController.text,
            limit,
            receiveSms.value,
          );
        },
        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
        child: const Text("تحديث", style: TextStyle(color: Colors.white)),
      ),
      cancel: TextButton(
        onPressed: () => Get.back(),
        child: const Text("إلغاء"),
      ),
    );
  }

  Future<void> _toggleCustomerStatus(String docId, bool currentStatus) async {
    await _firestore
        .collection('admins')
        .doc(adminId)
        .collection('users')
        .doc(docId)
        .update({'is_active': !currentStatus});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة العملاء'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.orange,
        onPressed: _showAddCustomerDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            _firestore
                .collection('admins')
                .doc(adminId)
                .collection('users')
                .where('role', isEqualTo: 'customer')
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(
              child: CircularProgressIndicator(color: Colors.orange),
            );
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
            return const Center(child: Text('لا يوجد عملاء مضافين.'));

          final customers = snapshot.data!.docs;

          return ListView.builder(
            itemCount: customers.length,
            itemBuilder: (context, index) {
              var customer = customers[index];
              bool isActive = customer['is_active'] ?? true;
              bool currentReceiveSms =
                  (customer.data() as Map<String, dynamic>).containsKey(
                        'receive_weekly_sms',
                      )
                      ? customer['receive_weekly_sms']
                      : false;
              double limit =
                  (customer.data() as Map<String, dynamic>).containsKey(
                        'credit_limit',
                      )
                      ? (customer['credit_limit'] as num).toDouble()
                      : 0.0;

              return Card(
                color: isActive ? Colors.white : Colors.grey[300],
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isActive ? Colors.orange : Colors.grey,
                    child: const Icon(Icons.people, color: Colors.white),
                  ),
                  title: Text(
                    customer['name'],
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: isActive ? null : TextDecoration.lineThrough,
                    ),
                  ),
                  subtitle: Text(
                    "${customer['phone']}\nسقف الدين: $limit ريال",
                  ),
                  isThreeLine: true,
                  onTap: () {
                    Get.to(
                      () => LedgerScreen(
                        userId: customer.id,
                        userName: customer['name'],
                        userRole: 'customer',
                        creditLimit: limit,
                      ),
                    );
                  },
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed:
                            () => _showEditCustomerDialog(
                              customer.id,
                              customer['name'],
                              customer['phone'],
                              limit,
                              currentReceiveSms,
                            ),
                      ),
                      IconButton(
                        icon: Icon(
                          isActive ? Icons.block : Icons.check_circle,
                          color: isActive ? Colors.red : Colors.green,
                        ),
                        onPressed:
                            () => _toggleCustomerStatus(customer.id, isActive),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
