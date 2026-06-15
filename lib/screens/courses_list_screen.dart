import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/course.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import '../utils/app_colors.dart';
import 'add_edit_course_screen.dart';
import 'course_detail_screen.dart';

class CoursesListScreen extends StatefulWidget {
  const CoursesListScreen({super.key});

  @override
  State<CoursesListScreen> createState() => _CoursesListScreenState();
}

class _CoursesListScreenState extends State<CoursesListScreen> {
  final _service = FirebaseService();
  final _auth = AuthService();
  UserModel? _user;
  List<Course> _courses = const [];
  final Map<String, int> _countByCourse = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = await _auth.getCurrentUserModel();
    final mosqueId = (user?.isMadrassa ?? false) ? user!.mosqueId : null;
    final courses = await _service.getCourses(mosqueId: mosqueId);

    final counts = <String, int>{};
    for (final c in courses) {
      counts[c.id] = await _service.getRegistrationCount(
        courseId: c.id,
        mosqueId: mosqueId,
      );
    }

    if (!mounted) return;
    setState(() {
      _user = user;
      _courses = courses;
      _countByCourse
        ..clear()
        ..addAll(counts);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _user?.isAdmin ?? false;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        title: const Text('Short Courses'),
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('New Course'),
              onPressed: () async {
                final created = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => const AddEditCourseScreen(),
                  ),
                );
                if (created == true) _load();
              },
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _courses.isEmpty
                  ? ListView(children: const [
                      SizedBox(height: 200),
                      Center(child: Text('No courses yet.')),
                    ])
                  : ListView.builder(
                      itemCount: _courses.length,
                      itemBuilder: (ctx, i) {
                        final c = _courses[i];
                        return _CourseTile(
                          course: c,
                          count: _countByCourse[c.id] ?? 0,
                          countLabel: isAdmin ? 'total' : 'registered',
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    CourseDetailScreen(courseId: c.id),
                              ),
                            );
                            _load();
                          },
                        );
                      },
                    ),
            ),
    );
  }
}

class _CourseTile extends StatelessWidget {
  final Course course;
  final int count;
  final String countLabel;
  final VoidCallback onTap;

  const _CourseTile({
    required this.course,
    required this.count,
    required this.countLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.yMMMd();
    final status = course.statusAt(DateTime.now());
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          child: Text(course.title.isNotEmpty
              ? course.title.characters.first.toUpperCase()
              : '?'),
        ),
        title: Text(course.title),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${df.format(course.startDate)} – ${df.format(course.endDate)}'),
              const SizedBox(height: 6),
              _CourseStatusPill(status: status),
            ],
          ),
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$count', style: Theme.of(context).textTheme.titleLarge),
            Text(countLabel, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _CourseStatusPill extends StatelessWidget {
  final CourseStatus status;
  const _CourseStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final String label;
    switch (status) {
      case CourseStatus.active:
        bg = const Color(0xFFD7F0DC);
        fg = const Color(0xFF1B6A33);
        label = 'ACTIVE';
        break;
      case CourseStatus.upcoming:
        bg = const Color(0xFFE3EBFF);
        fg = const Color(0xFF1F4FB8);
        label = 'UPCOMING';
        break;
      case CourseStatus.ended:
        bg = const Color(0xFFF1E2E2);
        fg = const Color(0xFF8A2B2B);
        label = 'ENDED';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
