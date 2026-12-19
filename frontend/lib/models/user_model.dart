class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String role; // 'user' | 'moderator' | 'admin'
  final String accountType; // 'student' | 'alumni' | 'general'
  final String? studentId;
  final String? university;
  final String? area;
  final String? phone;
  final String? avatarUrl;
  final bool isVerified;
  final String verificationStatus;
  final String? moderatorArea;
  final bool isLocked;
  final String? lockReason;
  final String? bankName;
  final String? bankAccountNumber;
  final String? bankAccountName;
  final double ratingAvg;
  final int ratingCount;

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.role = 'user',
    this.accountType = 'student',
    this.studentId,
    this.university,
    this.area,
    this.phone,
    this.avatarUrl,
    this.isVerified = false,
    this.verificationStatus = 'none',
    this.moderatorArea,
    this.isLocked = false,
    this.lockReason,
    this.bankName,
    this.bankAccountNumber,
    this.bankAccountName,
    this.ratingAvg = 0.0,
    this.ratingCount = 0,
  });

  bool get hasBankInfo =>
      bankName != null &&
      bankName!.isNotEmpty &&
      bankAccountNumber != null &&
      bankAccountNumber!.isNotEmpty;

  String get displayLocation {
    if (accountType == 'general') {
      return (area != null && area!.isNotEmpty)
          ? area!
          : (university ?? 'Chưa cập nhật khu vực');
    }
    if (university != null && university!.isNotEmpty) return university!;
    if (area != null && area!.isNotEmpty) return area!;
    return 'Chưa cập nhật trường';
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? 'Thành viên',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'user',
      accountType: json['account_type']?.toString() ?? 'student',
      studentId: json['student_id']?.toString(),
      university: json['university']?.toString(),
      area: json['area']?.toString(),
      phone: json['phone']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      isVerified: json['is_verified'] == true,
      verificationStatus: json['verification_status']?.toString() ?? 'none',
      moderatorArea: json['moderator_area']?.toString(),
      isLocked: json['is_locked'] == true,
      lockReason: json['lock_reason']?.toString(),
      bankName: json['bank_name']?.toString(),
      bankAccountNumber: json['bank_account_number']?.toString(),
      bankAccountName: json['bank_account_name']?.toString(),
      ratingAvg: (json['rating_avg'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
    );
  }
}
