import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';

class StudentDetailScreen extends StatefulWidget {
  final Student student;

  const StudentDetailScreen({super.key, required this.student});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();
  late Student student = widget.student;
  bool _marking = false;

  Future<void> _markAttendance() async {
    final newValue = !student.isPresent;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark Attendance'),
        content: Text(
            'Mark ${student.name} as ${newValue ? 'Present' : 'Absent'} for today?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  newValue ? AppColors.successColor : AppColors.errorColor,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(newValue ? 'Present' : 'Absent'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _marking = true);
    try {
      final user = await _authService.getCurrentUserModel();
      final mosqueId = student.mosqueId ?? user?.mosqueId ?? '';
      if (mosqueId.isEmpty) {
        throw StateError('Student has no mosqueId; cannot record attendance.');
      }
      await _firebaseService.markStudentAttendanceForDate(
        studentId: student.id,
        mosqueId: mosqueId,
        date: DateTime.now(),
        isPresent: newValue,
        markedBy: user?.id ?? '',
      );
      if (!mounted) return;
      setState(() {
        student = Student(
          id: student.id,
          name: student.name,
          fatherName: student.fatherName,
          admissionNumber: student.admissionNumber,
          admissionDate: student.admissionDate,
          department: student.department,
          classSection: student.classSection,
          dateOfBirth: student.dateOfBirth,
          bFormNumber: student.bFormNumber,
          contactNumber: student.contactNumber,
          whatsappNumber: student.whatsappNumber,
          address: student.address,
          distanceFromInstitution: student.distanceFromInstitution,
          gender: student.gender,
          halqa: student.halqa,
          isPresent: newValue,
          parentInfo: student.parentInfo,
          educationalInfo: student.educationalInfo,
          status: student.status,
          mosqueId: student.mosqueId,
        );
        _marking = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${student.name} marked ${newValue ? 'Present' : 'Absent'}'),
          backgroundColor: newValue
              ? AppColors.successColor
              : AppColors.errorColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _marking = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to mark attendance: $e')),
      );
    }
  }

  void _viewResults() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Results feature is coming soon.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(student.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () {
              // Download result card/certificate
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Badge
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: student.isPresent
                  ? AppColors.successColor.withOpacity(0.1)
                  : AppColors.errorColor.withOpacity(0.1),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    student.isPresent ? Icons.check_circle : Icons.cancel,
                    color: student.isPresent ? AppColors.successColor : AppColors.errorColor,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    student.isPresent ? 'Present' : 'Absent',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: student.isPresent ? AppColors.successColor : AppColors.errorColor,
                    ),
                  ),
                ],
              ),
            ),
            // Personal Information
            _buildSection(
              context,
              'Personal Information',
              Icons.person,
              [
                _buildInfoRow('Name', student.name),
                _buildInfoRow('Father\'s Name', student.fatherName),
                if (student.dateOfBirth != null)
                  _buildInfoRow('Date of Birth', student.dateOfBirth.toString()),
                if (student.bFormNumber != null)
                  _buildInfoRow('B-Form Number', student.bFormNumber!),
                if (student.contactNumber != null)
                  _buildInfoRow('Contact Number', student.contactNumber!),
                if (student.whatsappNumber != null)
                  _buildInfoRow('WhatsApp Number', student.whatsappNumber!),
                if (student.address != null)
                  _buildInfoRow('Address', student.address!),
              ],
            ),
            // Educational Information
            _buildSection(
              context,
              'Educational Information',
              Icons.school,
              [
                _buildInfoRow('Admission Number', student.admissionNumber),
                _buildInfoRow('Department', student.department),
                _buildInfoRow('Class/Section', student.classSection),
                if (student.gender != null)
                  _buildInfoRow('Gender', student.gender!),
                if (student.halqa != null)
                  _buildInfoRow('Halqa', student.halqa!),
              ],
            ),
            // Actions
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _marking ? null : _markAttendance,
                      icon: _marking
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Icon(student.isPresent
                              ? Icons.cancel
                              : Icons.check_circle),
                      label: Text(_marking
                          ? 'Saving…'
                          : (student.isPresent
                              ? 'Mark Absent'
                              : 'Mark Present')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: student.isPresent
                            ? AppColors.errorColor
                            : AppColors.successColor,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _viewResults,
                      icon: const Icon(Icons.assessment),
                      label: const Text('View Results'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryGreen,
                        side: const BorderSide(color: AppColors.primaryGreen),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, IconData icon, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primaryGreen),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              '$label:',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
