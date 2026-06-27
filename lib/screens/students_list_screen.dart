import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../models/student.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import 'student_detail_screen.dart';
import 'student_registration_screen.dart';

class StudentsListScreen extends StatefulWidget {
  final String? mosqueId;

  const StudentsListScreen({super.key, this.mosqueId});

  @override
  State<StudentsListScreen> createState() => _StudentsListScreenState();
}

class _StudentsListScreenState extends State<StudentsListScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();
  List<Student> _students = [];
  bool _isLoading = true;
  bool _unlinkedMadrassa = false;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    try {
      // Safety net: a madrassa user without a linked mosqueId would otherwise
      // see every student in the system (`getStudents(null)` returns all).
      // Always fetch the fresh user doc here so that "admin just assigned a
      // mosque" reflects immediately on the next load instead of waiting for
      // the parent dashboard to refresh its cached `_currentUser`.
      final UserModel? user = await _authService.getCurrentUserModel();
      if (!mounted) return;

      // Prefer the live `user.mosqueId` over the (possibly stale) widget
      // value when the caller is a madrassa user. Admin passes null on
      // purpose and should be allowed to see everything.
      final String? effectiveMosqueId = (user?.isMadrassa ?? false)
          ? (user!.mosqueId?.isNotEmpty ?? false ? user.mosqueId : null)
          : widget.mosqueId;

      final bool blocked = user != null &&
          user.isMadrassa &&
          (effectiveMosqueId == null || effectiveMosqueId.isEmpty);
      if (blocked) {
        setState(() {
          _students = [];
          _unlinkedMadrassa = true;
          _isLoading = false;
        });
        return;
      }

      final students =
          await _firebaseService.getStudents(mosqueId: effectiveMosqueId);
      if (!mounted) return;
      setState(() {
        _students = students;
        _unlinkedMadrassa = false;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading students: $e'),
          backgroundColor: AppColors.errorColor,
        ),
      );
    }
  }

  // Sample data fallback
  List<Student> get _sampleStudents => [
    Student(
      id: '1',
      name: 'Ahmed Ali',
      fatherName: 'Muhammad Ali',
      admissionNumber: 'ADM-001',
      admissionDate: DateTime(2024, 1, 15),
      department: 'حفظ القرآن',
      classSection: 'Class 1',
      gender: 'Male',
      isPresent: true,
    ),
    Student(
      id: '2',
      name: 'Fatima Khan',
      fatherName: 'Abdul Khan',
      admissionNumber: 'ADM-002',
      admissionDate: DateTime(2024, 2, 1),
      department: 'ناظرة القرآن',
      classSection: 'Class 2',
      gender: 'Female',
      isPresent: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              // Show filter options
            },
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () {
              // Download PDF
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _unlinkedMadrassa
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.link_off,
                            size: 64, color: AppColors.textSecondary),
                        const SizedBox(height: 16),
                        Text(
                          'Your account isn\'t linked to a madrassa yet',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Ask an admin to assign your account to a madrassa. Until then, students from other madrassas are hidden for privacy.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : _students.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.person, size: 64, color: AppColors.textSecondary),
                      const SizedBox(height: 16),
                      Text(
                        'No students found',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _loadStudents,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadStudents,
                  child: Column(
                    children: [
                      // Header Section
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen,
                          borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(24),
                            bottomRight: Radius.circular(24),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Students',
                                        style: GoogleFonts.poppins(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${_students.length} ${_students.length == 1 ? 'student' : 'students'} registered',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Statistics Cards
                      Container(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                'Total',
                                '${_students.length}',
                                Icons.people,
                                AppColors.primaryGreen,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                'Present',
                                '${_students.where((s) => s.isPresent).length}',
                                Icons.check_circle,
                                AppColors.successColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                'Absent',
                                '${_students.where((s) => !s.isPresent).length}',
                                Icons.cancel,
                                AppColors.errorColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Students List
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _students.length,
                          itemBuilder: (context, index) {
                            return _buildStudentCard(context, _students[index]);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
      floatingActionButton: _unlinkedMadrassa ? null : FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StudentRegistrationScreen(mosqueId: widget.mosqueId),
            ),
          );
          if (result == true) {
            _loadStudents();
          }
        },
        backgroundColor: AppColors.primaryGreen,
        icon: const Icon(Icons.add),
        label: Text(
          'Register Student',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentCard(BuildContext context, Student student) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StudentDetailScreen(student: student),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: student.isPresent
                      ? AppColors.successColor.withOpacity(0.1)
                      : AppColors.errorColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  student.isPresent ? Icons.check_circle : Icons.cancel,
                  color: student.isPresent ? AppColors.successColor : AppColors.errorColor,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${student.fatherName} • ${student.department}',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Admission: ${student.admissionNumber}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: student.isPresent
                          ? AppColors.successColor.withOpacity(0.1)
                          : AppColors.errorColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      student.isPresent ? 'Present' : 'Absent',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: student.isPresent ? AppColors.successColor : AppColors.errorColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (!student.isPresent) ...[
                    const SizedBox(height: 8),
                    IconButton(
                      icon: const Icon(Icons.message, size: 20),
                      color: AppColors.primaryGreen,
                      onPressed: () {
                        // Send WhatsApp message
                      },
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
