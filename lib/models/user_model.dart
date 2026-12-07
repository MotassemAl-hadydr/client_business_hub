class UserModel {
  final String uid;
  final String name;
  final String phone;
  final String email;
  final String role; // admin, worker, merchant, customer
  final double balance;
  final bool isActive;
  final bool receiveWeeklySms; // لإشعارات نهاية الأسبوع

  UserModel({
    required this.uid,
    required this.name,
    required this.phone,
    required this.email,
    required this.role,
    required this.balance,
    required this.isActive,
    required this.receiveWeeklySms,
  });

  // دالة لتحويل البيانات القادمة من فايربيس إلى كائن نستخدمه في التطبيق
  factory UserModel.fromMap(Map<String, dynamic> map, String documentId) {
    return UserModel(
      uid: documentId,
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'customer',
      balance: (map['balance'] ?? 0.0).toDouble(),
      isActive: map['is_active'] ?? true,
      receiveWeeklySms: map['receive_weekly_sms'] ?? false,
    );
  }

  // دالة لتحويل الكائن إلى بيانات نرفعها لفايربيس
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'email': email,
      'role': role,
      'balance': balance,
      'is_active': isActive,
      'receive_weekly_sms': receiveWeeklySms,
    };
  }
}
