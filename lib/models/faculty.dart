class Faculty {
  final String id;
  final String name;
  final String fatherName;
  final String idCardNumber;
  final List<String> departments;
  final String grade;
  final String type; // 'teaching' or 'non-teaching'
  final String? responsibility;
  final String? profileImageUrl;
  final DateTime? dateOfBirth;
  final String? nationality;
  final String? gender;
  final String? domicile;
  final String? maritalStatus;
  final String? permanentAddress;
  final String? mobileNumber;
  final String? whatsappNumber;
  final String? mosqueId;

  Faculty({
    required this.id,
    required this.name,
    required this.fatherName,
    required this.idCardNumber,
    required this.departments,
    required this.grade,
    required this.type,
    this.responsibility,
    this.profileImageUrl,
    this.dateOfBirth,
    this.nationality,
    this.gender,
    this.domicile,
    this.maritalStatus,
    this.permanentAddress,
    this.mobileNumber,
    this.whatsappNumber,
    this.mosqueId,
  });

  /// Comma-separated departments for compact display in lists/cards.
  String get departmentsLabel => departments.join(' • ');
}
