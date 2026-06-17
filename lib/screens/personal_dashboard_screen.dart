import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import 'faculty_list_screen.dart';
import 'students_list_screen.dart';
import 'add_faculty_screen.dart';
import 'student_registration_screen.dart';
import 'courses_list_screen.dart';
import '../widgets/assigned_courses_strip.dart';
import '../widgets/quick_actions_fab.dart';

class PersonalDashboardScreen extends StatefulWidget {
  const PersonalDashboardScreen({super.key});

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
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  /// Refuses to open any add-form if the current madrassa user isn't linked
  /// to a mosque yet. Returns true when it's safe to proceed.
  bool _requireMosque() {
    final mosqueId = _currentUser?.mosqueId;
    if (mosqueId != null && mosqueId.isNotEmpty) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Your account isn\'t linked to a madrassa yet. Ask an admin to assign you first.'),
      ),
    );
    return false;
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
      if (user?.mosqueId != null) {
        final students =
            await _firebaseService.getStudents(mosqueId: user!.mosqueId);
        final faculty =
            await _firebaseService.getFaculty(mosqueId: user.mosqueId);
        studentCount = students.length;
        facultyCount = faculty.length;
      }
      if (!mounted) return;
      setState(() {
        _currentUser = user;
        _studentCount = studentCount;
        _facultyCount = facultyCount;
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
      appBar: AppBar(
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
                    // Quick Actions
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quick Actions',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.2,
                            children: [
                              _buildActionCard('Students', Icons.person, () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => StudentsListScreen(
                                      mosqueId: _currentUser?.mosqueId,
                                    ),
                                  ),
                                );
                              }),
                              _buildActionCard('Faculty', Icons.people, () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => FacultyListScreen(
                                      mosqueId: _currentUser?.mosqueId,
                                    ),
                                  ),
                                );
                              }),
                              _buildActionCard('Add Student', Icons.person_add,
                                  () async {
                                if (!_requireMosque()) return;
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        StudentRegistrationScreen(
                                      mosqueId: _currentUser?.mosqueId,
                                    ),
                                  ),
                                );
                                if (result == true) {
                                  _loadData();
                                }
                              }),
                              _buildActionCard(
                                  'Add Faculty', Icons.person_add_alt,
                                  () async {
                                if (!_requireMosque()) return;
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AddFacultyScreen(
                                      mosqueId: _currentUser?.mosqueId,
                                    ),
                                  ),
                                );
                                if (result == true) {
                                  _loadData();
                                }
                              }),
                              _buildActionCard(
                                  'Short Courses', Icons.school_outlined, () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const CoursesListScreen(),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ],
                      ),
                    ),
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

  Widget _buildActionCard(String title, IconData icon, VoidCallback onTap) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: AppColors.primaryGreen),
              const SizedBox(height: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
