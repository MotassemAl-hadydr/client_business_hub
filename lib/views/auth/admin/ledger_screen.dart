import 'package:client_business_hub/controllers/transaction_controller.dart';
import 'package:client_business_hub/services/pdf_service.dart';
import 'package:client_business_hub/services/whatsapp_service.dart';
import 'package:client_business_hub/widgets/calculator_dialog.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // إضافة مكتبة المصادقة
import 'package:get/get.dart';
import 'package:telephony/telephony.dart';

class LedgerScreen extends StatelessWidget {
  final String userId;
  final String userName;
  final String userRole;
  final double creditLimit;

  LedgerScreen({
    super.key,
    required this.userId,
    required this.userName,
    required this.userRole,
    required this.creditLimit,
  });

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TransactionController transactionController = Get.put(
    TransactionController(),
  );

  Future<void> _sendInstantSms({
    required String phone,
    required String name,
    required String role,
    required String transactionType,
    required double amount,
    required double newBalance,
  }) async {
    if (phone.isEmpty) return;
    String message = "";
    String balanceText = newBalance.abs().toString();
    if (role == 'worker') {
      message =
          transactionType == 'debt'
              ? "المكرم/$name\nتم تسجيل سحب/سلفة بمبلغ $amount ريال.\nالمتبقي عليك: $balanceText ريال."
              : "المكرم/$name\nتم سداد/خصم مبلغ $amount ريال.\nالمتبقي عليك: $balanceText ريال.";
    } else if (role == 'customer') {
      message =
          transactionType == 'debt'
              ? "عزيزنا/$name\nتم تسجيل سحب/مشتريات بمبلغ $amount ريال.\nإجمالي الديون: $balanceText ريال."
              : "عزيزنا/$name\nتم استلام دفعة بمبلغ $amount ريال.\nالمتبقي عليكم: $balanceText ريال.";
    } else if (role == 'merchant') {
      message =
          transactionType == 'debt'
              ? "المكرم/$name\nتم سحب بضاعة/مبلغ بقيمة $amount ريال.\nالمستحق لكم: $balanceText ريال."
              : "المكرم/$name\nتم تسليمكم دفعة بمبلغ $amount ريال.\nالمتبقي لكم: $balanceText ريال.";
    }
    String formattedPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    await Telephony.instance.sendSms(to: formattedPhone, message: message);
  }

  String _getDebtButtonName() {
    if (userRole == 'worker') return 'سلفة (عليه)';
    if (userRole == 'merchant') return 'دفعة نقدية (عليه)';
    return 'أعمال/مطالبة (عليه)';
  }

  String _getPaymentButtonName() {
    if (userRole == 'worker') return 'يومية/مستحقات (له)';
    if (userRole == 'merchant') return 'سحب مواد (له)';
    return 'تسديد دفعة (له)';
  }

  void _showAddTransactionDialog(
    String type,
    double currentBalance,
    String userPhone,
  ) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    RxBool sendSmsNow = true.obs;

    String title =
        type == 'debt' ? _getDebtButtonName() : _getPaymentButtonName();
    Color primaryColor = type == 'debt' ? Colors.red : Colors.green;
    IconData icon = type == 'debt' ? Icons.arrow_upward : Icons.arrow_downward;

    Get.defaultDialog(
      title: title,
      titleStyle: TextStyle(
        color: primaryColor,
        fontWeight: FontWeight.bold,
        fontSize: 18,
      ),
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: amountController,
              decoration: InputDecoration(
                labelText: 'المبلغ (ريال)',
                prefixIcon: Icon(icon, color: primaryColor),
                suffixIcon: IconButton(
                  icon: const Icon(
                    Icons.calculate,
                    color: Colors.blueAccent,
                    size: 30,
                  ),
                  onPressed: () {
                    Get.dialog(
                      CalculatorDialog(amountController: amountController),
                    );
                  },
                ),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'البيان / تفاصيل العملية',
                prefixIcon: Icon(Icons.edit),
              ),
            ),
            const SizedBox(height: 15),
            Obx(
              () => CheckboxListTile(
                title: const Text(
                  "إرسال رسالة SMS فورية بالعملية",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                activeColor: primaryColor,
                contentPadding: EdgeInsets.zero,
                value: sendSmsNow.value,
                onChanged: (bool? value) {
                  sendSmsNow.value = value ?? true;
                },
              ),
            ),
          ],
        ),
      ),
      confirm: Obx(
        () => ElevatedButton(
          onPressed:
              transactionController.isLoading.value
                  ? null
                  : () {
                    if (amountController.text.isNotEmpty &&
                        noteController.text.isNotEmpty) {
                      double amount =
                          double.tryParse(amountController.text) ?? 0.0;
                      if (amount > 0) {
                        if (type == 'debt' && creditLimit > 0) {
                          double expectedBalance = currentBalance + amount;
                          if (expectedBalance > creditLimit) {
                            Get.snackbar(
                              "تجاوز الحد",
                              "إجمالي الحساب سيتجاوز السقف ($creditLimit).",
                              backgroundColor: Colors.redAccent,
                              colorText: Colors.white,
                            );
                            return;
                          }
                        }
                        transactionController.addTransaction(
                          userId: userId,
                          amount: amount,
                          type: type,
                          note: noteController.text,
                        );
                        if (sendSmsNow.value) {
                          double updatedBalance =
                              type == 'debt'
                                  ? currentBalance + amount
                                  : currentBalance - amount;
                          _sendInstantSms(
                            phone: userPhone,
                            name: userName,
                            role: userRole,
                            transactionType: type,
                            amount: amount,
                            newBalance: updatedBalance,
                          );
                        }
                      } else {
                        Get.snackbar(
                          "خطأ",
                          "المبلغ غير صحيح",
                          backgroundColor: Colors.orange,
                          colorText: Colors.white,
                        );
                      }
                    } else {
                      Get.snackbar(
                        "تنبيه",
                        "الرجاء إدخال المبلغ والبيان",
                        backgroundColor: Colors.orange,
                        colorText: Colors.white,
                      );
                    }
                  },
          style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
          child:
              transactionController.isLoading.value
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                  : const Text(
                    "حفظ العملية",
                    style: TextStyle(color: Colors.white),
                  ),
        ),
      ),
      cancel: TextButton(
        onPressed: () => Get.back(),
        child: const Text("إلغاء"),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    RxDouble reactiveCurrentBalance = 0.0.obs;
    RxString reactiveUserPhone = ''.obs;

    // جلب معرف المدير لعزل البيانات
    String adminId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'كشف حساب: $userName',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.chat, color: Colors.greenAccent),
            tooltip: 'تقرير نصي (واتساب)',
            onPressed: () {
              if (reactiveUserPhone.value.isNotEmpty) {
                WhatsAppService.sendLedgerText(
                  userId: userId,
                  userName: userName,
                  phone: reactiveUserPhone.value,
                  currentBalance: reactiveCurrentBalance.value,
                );
              } else {
                Get.snackbar(
                  "تنبيه",
                  "رقم الهاتف غير متوفر",
                  backgroundColor: Colors.orange,
                  colorText: Colors.white,
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'مشاركة كشف الحساب (PDF)',
            onPressed: () {
              PdfService.generateAndShareLedger(
                userId: userId,
                userName: userName,
                userRole: userRole,
                currentBalance: reactiveCurrentBalance.value,
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          StreamBuilder<DocumentSnapshot>(
            // مسار العزل
            stream:
                _firestore
                    .collection('admins')
                    .doc(adminId)
                    .collection('users')
                    .doc(userId)
                    .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();
              var userData = snapshot.data!.data() as Map<String, dynamic>;
              double currentBalance = (userData['balance'] ?? 0.0).toDouble();

              WidgetsBinding.instance.addPostFrameCallback((_) {
                reactiveCurrentBalance.value = currentBalance;
                reactiveUserPhone.value = userData['phone'] ?? '';
              });

              String balanceStatus =
                  currentBalance > 0
                      ? "عليه"
                      : (currentBalance < 0 ? "له" : "مصفر");
              Color balanceColor =
                  currentBalance > 0
                      ? Colors.redAccent
                      : (currentBalance < 0 ? Colors.green : Colors.grey);

              return Container(
                padding: const EdgeInsets.all(20),
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: balanceColor, width: 2),
                  boxShadow: [
                    BoxShadow(color: Colors.grey.shade200, blurRadius: 8),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'الرصيد الإجمالي:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          '${currentBalance.abs()} ريال',
                          style: TextStyle(
                            color: balanceColor,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: balanceColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            balanceStatus,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // مسار العزل للعمليات
              stream:
                  _firestore
                      .collection('admins')
                      .doc(adminId)
                      .collection('transactions')
                      .where('user_id', isEqualTo: userId)
                      .orderBy('date', descending: true)
                      .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
                  return const Center(
                    child: Text('لا توجد عمليات مسجلة حتى الآن.'),
                  );

                final transactions = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {
                    var trans = transactions[index];
                    bool isDebt = trans['type'] == 'debt';
                    DateTime date =
                        (trans['date'] as Timestamp?)?.toDate() ??
                        DateTime.now();
                    double transBalance =
                        trans.data().toString().contains('balance_after')
                            ? (trans['balance_after'] as num).toDouble()
                            : 0.0;
                    String status =
                        transBalance > 0
                            ? "عليه"
                            : (transBalance < 0 ? "له" : "");

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  trans['note'],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  '${date.year}-${date.month}-${date.day}',
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  children: [
                                    const Text(
                                      'العملية (عليه)',
                                      style: TextStyle(
                                        color: Colors.red,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      isDebt ? '${trans['amount']}' : '0',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  children: [
                                    const Text(
                                      'العملية (له)',
                                      style: TextStyle(
                                        color: Colors.green,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      !isDebt ? '${trans['amount']}' : '0',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  children: [
                                    const Text(
                                      'الرصيد التراكمي',
                                      style: TextStyle(
                                        color: Colors.blue,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${transBalance.abs()} $status',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade300,
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed:
                    () => _showAddTransactionDialog(
                      'payment',
                      reactiveCurrentBalance.value,
                      reactiveUserPhone.value,
                    ),
                icon: const Icon(Icons.add, color: Colors.white),
                label: Text(
                  _getPaymentButtonName(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed:
                    () => _showAddTransactionDialog(
                      'debt',
                      reactiveCurrentBalance.value,
                      reactiveUserPhone.value,
                    ),
                icon: const Icon(Icons.remove, color: Colors.white),
                label: Text(
                  _getDebtButtonName(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
