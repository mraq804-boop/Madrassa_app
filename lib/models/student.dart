class Student {
  final String id;
  final String name;
  final String fatherName;
  final DateTime? dateOfBirth;
  final String? bFormNumber;
  final String? contactNumber;
  final String? whatsappNumber;
  final String? address;
  final String? distanceFromInstitution;
  final String admissionNumber;
  final DateTime admissionDate;
  final String department;
  final String classSection;
  final String? gender;
  final String? halqa;
  final bool isPresent;
  final Map<String, dynamic>? parentInfo;
  final Map<String, dynamic>? educationalInfo;
  final String status; // 'active', 'leave', 'pass_out'
  final String? mosqueId; // Associated mosque/madrassa

  Student({
    required this.id,
    required this.name,
    required this.fatherName,
    required this.admissionNumber,
    required this.admissionDate,
    required this.department,
    required this.classSection,
    this.dateOfBirth,
    this.bFormNumber,
    this.contactNumber,
    this.whatsappNumber,
    this.address,
    this.distanceFromInstitution,
    this.gender,
    this.halqa,
    this.isPresent = true,
    this.parentInfo,
    this.educationalInfo,
    this.status = 'active',
    this.mosqueId,
  });
}
