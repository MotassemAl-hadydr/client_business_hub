import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // إضافة مكتبة المصادقة
import 'package:get/get.dart';
import 'ledger_screen.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';

class WorkersScreen extends StatelessWidget {
  WorkersScreen({super.key});

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // جلب معرف المدير لعزل البيانات
  String get adminId => FirebaseAuth.instance.currentUser!.uid;

  // دالة الإضافة المباشرة
  Future<void> _addWorker(String name, String phone) async {
    try {
      await _firestore
          .collection('admins')
          .doc(adminId)
          .collection('users')
          .add({
            'name': name,
            'phone': phone,
            'role': 'worker',
            'balance': 0.0,
            'is_active': true,
            'receive_weekly_sms': true,
          });
      Get.back();
      Get.snackbar(
        "نجاح",
        "تمت إضافة العامل بنجاح",
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        "خطأ",
        "لم يتم حفظ العامل، تأكد من اتصالك بالإنترنت",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // نافذة الإضافة
  void _showAddWorkerDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    Get.defaultDialog(
      title: "إضافة عامل جديد",
      content: Column(
        children: [
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'اسم العامل',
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
                icon: const Icon(Icons.contact_phone, color: Colors.blueAccent),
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
        ],
      ),
      confirm: ElevatedButton(
        onPressed: () {
          if (nameController.text.isNotEmpty &&
              phoneController.text.isNotEmpty) {
            _addWorker(nameController.text, phoneController.text);
          } else {
            Get.snackbar(
              "تنبيه",
              "الرجاء إدخال الاسم ورقم الهاتف",
              backgroundColor: Colors.orange,
              colorText: Colors.white,
            );
          }
        },
        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
        child: const Text("حفظ", style: TextStyle(color: Colors.white)),
      ),
      cancel: TextButton(
        onPressed: () => Get.back(),
        child: const Text("إلغاء"),
      ),
    );
  }

  // دالة التعديل
  Future<void> _updateWorker(
    String docId,
    String newName,
    String newPhone,
  ) async {
    await _firestore
        .collection('admins')
        .doc(adminId)
        .collection('users')
        .doc(docId)
        .update({'name': newName, 'phone': newPhone});
    Get.back();
    Get.snackbar(
      "نجاح",
      "تم التعديل بنجاح",
      backgroundColor: Colors.green,
      colorText: Colors.white,
    );
  }

  // نافذة التعديل
  void _showEditWorkerDialog(
    String docId,
    String currentName,
    String currentPhone,
  ) {
    final nameController = TextEditingController(text: currentName);
    final phoneController = TextEditingController(text: currentPhone);

    Get.defaultDialog(
      title: "تعديل بيانات العامل",
      content: Column(
        children: [
          TextField(
            controller: nameController,
            decoration: const InputDecoration(labelText: 'اسم العامل'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: phoneController,
            decoration: const InputDecoration(labelText: 'رقم الهاتف'),
            keyboardType: TextInputType.phone,
          ),
        ],
      ),
      confirm: ElevatedButton(
        onPressed:
            () =>
                _updateWorker(docId, nameController.text, phoneController.text),
        child: const Text("تحديث"),
      ),
      cancel: TextButton(
        onPressed: () => Get.back(),
        child: const Text("إلغاء"),
      ),
    );
  }

  // دالة الإيقاف/التفعيل
  Future<void> _toggleWorkerStatus(String docId, bool currentStatus) async {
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
        title: const Text('إدارة العمال'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        onPressed: _showAddWorkerDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream:
            _firestore
                .collection('admins')
                .doc(adminId)
                .collection('users')
                .where('role', isEqualTo: 'worker')
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
            return const Center(child: Text('لا يوجد عمال.'));

          final workers = snapshot.data!.docs;

          return ListView.builder(
            itemCount: workers.length,
            itemBuilder: (context, index) {
              var worker = workers[index];
              bool isActive = worker['is_active'] ?? true;

              return Card(
                color: isActive ? Colors.white : Colors.grey[300],
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  onTap: () {
                    Get.to(
                      () => LedgerScreen(
                        userId: worker.id,
                        userName: worker['name'],
                        userRole: 'worker',
                        creditLimit: 0.0,
                      ),
                    );
                  },
                  leading: CircleAvatar(
                    backgroundColor: isActive ? Colors.green : Colors.grey,
                    child: const Icon(Icons.engineering, color: Colors.white),
                  ),
                  title: Text(
                    worker['name'],
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: isActive ? null : TextDecoration.lineThrough,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(worker['phone']),
                      Row(
                        children: [
                          Checkbox(
                            value:
                                worker.data().toString().contains(
                                      'receive_weekly_sms',
                                    )
                                    ? worker['receive_weekly_sms']
                                    : true,
                            activeColor: Colors.green,
                            onChanged: (bool? newValue) {
                              _firestore
                                  .collection('admins')
                                  .doc(adminId)
                                  .collection('users')
                                  .doc(worker.id)
                                  .update({'receive_weekly_sms': newValue});
                            },
                          ),
                          const Text(
                            'إرسال تقرير أسبوعي',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed:
                            () => _showEditWorkerDialog(
                              worker.id,
                              worker['name'],
                              worker['phone'],
                            ),
                      ),
                      IconButton(
                        icon: Icon(
                          isActive ? Icons.block : Icons.check_circle,
                          color: isActive ? Colors.red : Colors.green,
                        ),
                        onPressed:
                            () => _toggleWorkerStatus(worker.id, isActive),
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
