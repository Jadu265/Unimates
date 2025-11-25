class UserModel {
  final String uid;
  final String email;
  final String name;
  String? photoUrl;
  String? department;
  String? semester;
  String? studentId;
  String? intake;
  String? section;
  String? session;
  String? instituteName;

  UserModel({
    required this.uid,
    required this.email,
    required this.name,
    this.photoUrl,
    this.department,
    this.semester,
    this.studentId,
    this.intake,
    this.section,
    this.session,
    this.instituteName,
  });

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'photoUrl': photoUrl,
      'department': department,
      'semester': semester,
      'studentId': studentId,
      'intake': intake,
      'section': section,
      'session': session,
      'instituteName': instituteName,
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'] as String? ?? '',
      email: json['email'] as String? ?? '',
      name: json['name'] as String? ?? json['displayName'] as String? ?? '',
      photoUrl: json['photoUrl'] as String?,
      department: json['department'] as String?,
      semester: json['semester'] as String?,
      studentId: json['studentId'] as String?,
      intake: json['intake'] as String?,
      section: json['section'] as String?,
      session: json['session'] as String?,
      instituteName: json['instituteName'] as String?,
    );
  }

  UserModel copyWith({
    String? name,
    String? photoUrl,
    String? department,
    String? semester,
    String? studentId,
    String? intake,
    String? section,
    String? session,
    String? instituteName,
  }) {
    return UserModel(
      uid: uid,
      email: email,
      name: name ?? this.name,
      photoUrl: photoUrl ?? this.photoUrl,
      department: department ?? this.department,
      semester: semester ?? this.semester,
      studentId: studentId ?? this.studentId,
      intake: intake ?? this.intake,
      section: section ?? this.section,
      session: session ?? this.session,
      instituteName: instituteName ?? this.instituteName,
    );
  }
}
