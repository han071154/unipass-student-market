class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String role;
  final String? studentId;
  final String? university;
  final String? avatarUrl;
  final double ratingAvg;
  final int ratingCount;

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.role = 'user',
    this.studentId,
    this.university,
    this.avatarUrl,
    this.ratingAvg = 0.0,
    this.ratingCount = 0,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? 'Sinh viên',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'user',
      studentId: json['student_id']?.toString(),
      university: json['university']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      ratingAvg: (json['rating_avg'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'role': role,
      'student_id': studentId,
      'university': university,
      'avatar_url': avatarUrl,
      'rating_avg': ratingAvg,
      'rating_count': ratingCount,
    };
  }
}
