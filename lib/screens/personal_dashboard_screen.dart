import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import '../models/student.dart';
import '../models/user_model.dart';
import 'faculty_list_screen.dart';
import 'students_list_screen.dart';
import 'courses_list_screen.dart';
import 'daily_attendance_screen.dart';
import '../widgets/assigned_courses_strip.dart';
import '../widgets/quick_actions_fab.dart';

class PersonalDashboardScreen extends StatefulWidget {
  /// When true, the screen renders without its own AppBar so it can be
  /// embedded inside another Scaffold (e.g. MainDashboard's tab content).
  final bool embedded;
  const PersonalDashboardScreen({super.key, this.embedded = false});

  @override
  State<PersonalDashboardScreen> createState() =>
      _PersonalDashboardScreenState();
}

class _PersonalDashboardScreenState extends State<PersonalDashboardScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();
  UserModel? _currentUser;
  int _studentCount = 0;
  int _facultyCount = 0;
  int _presentCount = 0;
  int _absentCount = 0;
  int _unmarkedCount = 0;
  List<Student> _recentStudents = const [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    try {
      final user = await _authService.getCurrentUserModel();
      if (!mounted) return;

      int studentCount = 0;
      int facultyCount = 0;
      int presentCount = 0;
      int absentCount = 0;
      int unmarkedCount = 0;
      List<Student> recentStudents = const [];
      if (user?.mosqueId != null) {
        final students =
            await _firebaseService.getStudents(mosqueId: user!.mosqueId);
        final faculty =
            await _firebaseService.getFaculty(mosqueId: user.mosqueId);
        studentCount = students.length;
        facultyCount = faculty.length;
        // Today's attendance — three distinct buckets so the dashboard never
        // conflates "no record yet" with "explicitly marked absent".
        final todaysRecords = await _firebaseService.getAttendanceForDate(
          mosqueId: user.mosqueId!,
          date: DateTime.now(),
        );
        presentCount = todaysRecords.where((r) => r.isPresent).length;
        absentCount = todaysRecords.where((r) => !r.isPresent).length;
        unmarkedCount =
            (studentCount - todaysRecords.length).clamp(0, studentCount);
        final sorted = [...students]
          ..sort((a, b) => b.admissionDate.compareTo(a.admissionDate));
        recentStudents = sorted.take(3).toList();
      }
      if (!mounted) return;
      setState(() {
        _currentUser = user;
        _studentCount = studentCount;
        _facultyCount = facultyCount;
        _presentCount = presentCount;
        _absentCount = absentCount;
        _unmarkedCount = unmarkedCount;
        _recentStudents = recentStudents;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: Text(_currentUser?.mosqueName ?? ''),
            ),
      floatingActionButton: QuickActionsFab(
        actions: [
          QuickAction(
            icon: Icons.person,
            label: 'Students',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StudentsListScreen(
                    mosqueId: _currentUser?.mosqueId,
                  ),
                ),
              ).then((_) => _loadData());
            },
          ),
          QuickAction(
            icon: Icons.people,
            label: 'Faculty',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FacultyListScreen(
                    mosqueId: _currentUser?.mosqueId,
                  ),
                ),
              ).then((_) => _loadData());
            },
          ),
          QuickAction(
            icon: Icons.school_outlined,
            label: 'Short Courses',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CoursesListScreen(),
                ),
              );
            },
          ),
          QuickAction(
            icon: Icons.event_available,
            label: 'Attendance',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DailyAttendanceScreen(
                    mosqueId: _currentUser?.mosqueId,
                  ),
                ),
              ).then((_) => _loadData());
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Notice/Message Banner
                    _buildNoticeBanner(context),
                    if (_currentUser?.mosqueId != null) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Text(
                          'Active Short Courses',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      AssignedCoursesStrip(
                        mosqueId: _currentUser!.mosqueId,
                      ),
                    ],
                    // Quick Stats
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              'Total Students',
                              '$_studentCount',
                              Icons.people,
                              AppColors.primaryGreen,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildStatCard(
                              'Faculty',
                              '$_facultyCount',
                              Icons.school,
                              AppColors.primaryGreenLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildAttendanceCard(context),
                    _buildRecentAdmissionsCard(context),
                    const SizedBox(height: 96), // breathing room above FAB
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildNoticeBanner(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryGreen.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryGreen.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info, color: AppColors.primaryGreen),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Important Notice',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'This is an important notice message from the central dashboard.',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () {
              // Close notice
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 12),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceCard(BuildContext context) {
    final total = _studentCount;
    final present = _presentCount;
    final absent = _absentCount;
    final unmarked = _unmarkedCount;
    // Percentage of the day's roster that has been marked Present.
    final ratio = total == 0 ? 0.0 : present / total;
    final percent = (ratio * 100).round();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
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
              const Icon(Icons.event_available, color: AppColors.primaryGreen),
              const SizedBox(width: 8),
              Text(
                'Attendance Today',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                total == 0 ? '–' : '$percent%',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 10,
              backgroundColor: AppColors.errorColor.withOpacity(0.18),
              valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primaryGreen),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _attendancePillLegend(
                  AppColors.primaryGreen, 'Present', present),
              _attendancePillLegend(
                  AppColors.errorColor, 'Absent', absent),
              _attendancePillLegend(
                  AppColors.textSecondary, 'Unmarked', unmarked),
            ],
          ),
        ],
      ),
    );
  }

  Widget _attendancePillLegend(Color color, String label, int count) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$label  $count',
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildRecentAdmissionsCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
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
              const Icon(Icons.history, color: AppColors.primaryGreen),
              const SizedBox(width: 8),
              Text(
                'Recent Admissions',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_recentStudents.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No students admitted yet.',
                style: GoogleFonts.poppins(
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            ..._recentStudents.map((s) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor:
                        AppColors.primaryGreen.withOpacity(0.12),
                    child: Text(
                      _initialFor(s.name),
                      style: const TextStyle(
                        color: AppColors.primaryGreen,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(
                    s.name.isEmpty ? '(unnamed)' : s.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    [
                      if (s.department.isNotEmpty) s.department,
                      'Admitted ${_shortDate(s.admissionDate)}',
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                )),
        ],
      ),
    );
  }

  String _initialFor(String s) {
    final trimmed = s.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.characters.first.toUpperCase();
  }

  String _shortDate(DateTime d) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }
}
