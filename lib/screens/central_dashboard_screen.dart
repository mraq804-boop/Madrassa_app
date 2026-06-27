import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../widgets/assigned_courses_strip.dart';
import 'courses_list_screen.dart';
import 'pending_users_screen.dart';

class CentralDashboardScreen extends StatelessWidget {
  /// When true, renders without its own AppBar so it can be embedded inside
  /// another Scaffold (e.g. MainDashboard's tab content).
  final bool embedded;
  const CentralDashboardScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: embedded
          ? null
          : AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Central Dashboard'),
            Text(
              'Education Director\'s Office',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Messages/Vision/Mission in short form
            _buildShortMessages(context),
            // Active short courses (admin view: all, with total counts)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                'Active Short Courses (all madrassas)',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const AssignedCoursesStrip(mosqueId: null),
            // Collective Links
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Collective Links',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildCollectiveLink(
                    context,
                    'Mosques',
                    'All mosques in box format',
                    Icons.mosque,
                    () => Navigator.pop(context, 1),
                  ),
                  _buildCollectiveLink(
                    context,
                    'Departments',
                    'View all departments collectively',
                    Icons.school,
                    () => Navigator.pop(context, 2),
                  ),
                  _buildCollectiveLink(
                    context,
                    'Faculty',
                    'Teaching & Non-Teaching staff',
                    Icons.people,
                    () => Navigator.pop(context, 3),
                  ),
                  _buildCollectiveLink(
                    context,
                    'Students',
                    'View students with various filters',
                    Icons.person,
                    () => Navigator.pop(context, 4),
                  ),
                  _buildCollectiveLink(
                    context,
                    'Short Courses',
                    'Manage courses & view all registrations',
                    Icons.school_outlined,
                    () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CoursesListScreen(),
                      ),
                    ),
                  ),
                  _buildCollectiveLink(
                    context,
                    'Pending Approvals',
                    'Assign new madrassa users to a mosque',
                    Icons.person_add_alt_1,
                    () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PendingUsersScreen(),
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

  Widget _buildShortMessages(BuildContext context) {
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
          Text(
            'Vision',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'To organize and make effective the educational system of mosques and madrasas...',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const Divider(height: 24),
          Text(
            'Mission',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '• Unified educational system\n• Clear policies and procedures\n• Effective management system',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectiveLink(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primaryGreen, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
