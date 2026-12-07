import 'package:client_business_hub/views/auth/admin/ledger_screen.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // إضافة مكتبة المصادقة
import 'package:get/get.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';

class MerchantsScreen extends StatelessWidget {
  MerchantsScreen({super.key});

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // جلب معرف المدير
  String get adminId => FirebaseAuth.instance.currentUser!.uid;

  Future<void> _addMerchant(String name, String phone, bool receiveSms) async {
    try {
      await _firestore
          .collection('admins')
          .doc(adminId)
          .collection('users')
          .add({
            'name': name,
            'phone': phone,
            'role': 'merchant',
            'balance': 0.0,
            'is_active': true,
            'receive_weekly_sms': receiveSms,
          });
      Get.back();
      Get.snackbar(
        "نجاح",
        "تمت إضافة التاجر بنجاح",
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        "خطأ",
        "لم يتم حفظ التاجر، تأكد من اتصالك بالإنترنت",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void _showAddMerchantDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    RxBool receiveSms = false.obs;

    Get.defaultDialog(
      title: "إضافة تاجر جديد",
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'اسم التاجر',
                prefixIcon: Icon(Icons.storefront),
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
                      phoneController.text = phoneNumber.replaceAll(
                        RegExp(r'[^0-9+]'),
                        '',
                      );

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
            Obx(
              () => CheckboxListTile(
                title: const Text(
                  "استلام تقرير نهاية الأسبوع (SMS)",
                  style: TextStyle(fontSize: 14),
                ),
                activeColor: Colors.purple,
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
            _addMerchant(
              nameController.text,
              phoneController.text,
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
        style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
        child: const Text("حفظ", style: TextStyle(color: Colors.white)),
      ),
      cancel: TextButton(
        onPressed: () => Get.back(),
        child: const Text("إلغاء"),
      ),
    );
  }

  Future<void> _updateMerchant(
    String docId,
    String newName,
    String newPhone,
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

  void _showEditMerchantDialog(
    String docId,
    String currentName,
    String currentPhone,
    bool currentReceiveSms,
  ) {
    final nameController = TextEditingController(text: currentName);
    final phoneController = TextEditingController(text: currentPhone);
    RxBool receiveSms = currentReceiveSms.obs;

    Get.defaultDialog(
      title: "تعديل بيانات التاجر",
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'اسم التاجر'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(labelText: 'رقم الهاتف'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 10),
            Obx(
              () => CheckboxListTile(
                title: const Text(
                  "استلام تقرير نهاية الأسبوع (SMS)",
                  style: TextStyle(fontSize: 14),
                ),
                activeColor: Colors.purple,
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
        onPressed:
            () => _updateMerchant(
              docId,
              nameController.text,
              phoneController.text,
              receiveSms.value,
            ),
        style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
        child: const Text("تحديث", style: TextStyle(color: Colors.white)),
      ),
      cancel: TextButton(
        onPressed: () => Get.back(),
        child: const Text("إلغاء"),
      ),
    );
  }

  Future<void> _toggleMerchantStatus(String docId, bool currentStatus) async {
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
        title: const Text('إدارة التجار'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.purple,
        onPressed: _showAddMerchantDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            _firestore
                .collection('admins')
                .doc(adminId)
                .collection('users')
                .where('role', isEqualTo: 'merchant')
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(
              child: CircularProgressIndicator(color: Colors.purple),
            );
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
            return const Center(child: Text('لا يوجد تجار مضافين.'));

          final merchants = snapshot.data!.docs;

          return ListView.builder(
            itemCount: merchants.length,
            itemBuilder: (context, index) {
              var merchant = merchants[index];
              bool isActive = merchant['is_active'] ?? true;
              bool currentReceiveSms =
                  (merchant.data() as Map<String, dynamic>).containsKey(
                        'receive_weekly_sms',
                      )
                      ? merchant['receive_weekly_sms']
                      : false;

              return Card(
                color: isActive ? Colors.white : Colors.grey[300],
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  onTap: () {
                    Get.to(
                      () => LedgerScreen(
                        userId: merchant.id,
                        userName: merchant['name'],
                        userRole: 'merchant',
                        creditLimit: 0.0,
                      ),
                    );
                  },
                  leading: CircleAvatar(
                    backgroundColor: isActive ? Colors.purple : Colors.grey,
                    child: const Icon(Icons.storefront, color: Colors.white),
                  ),
                  title: Text(
                    merchant['name'],
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: isActive ? null : TextDecoration.lineThrough,
                    ),
                  ),
                  subtitle: Text(merchant['phone']),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed:
                            () => _showEditMerchantDialog(
                              merchant.id,
                              merchant['name'],
                              merchant['phone'],
                              currentReceiveSms,
                            ),
                      ),
                      IconButton(
                        icon: Icon(
                          isActive ? Icons.block : Icons.check_circle,
                          color: isActive ? Colors.red : Colors.green,
                        ),
                        onPressed:
                            () => _toggleMerchantStatus(merchant.id, isActive),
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
