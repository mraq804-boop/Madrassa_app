import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/course.dart';
import '../models/course_registration.dart';
import '../models/mosque.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import '../utils/app_colors.dart';
import 'add_edit_course_screen.dart';
import 'course_registration_screen.dart';

class CourseDetailScreen extends StatefulWidget {
  final String courseId;
  const CourseDetailScreen({super.key, required this.courseId});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  final _service = FirebaseService();
  final _auth = AuthService();
  UserModel? _user;
  Course? _course;
  List<CourseRegistration> _regs = const [];
  List<Mosque> _mosques = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = await _auth.getCurrentUserModel();
    final isAdmin = user?.isAdmin ?? false;

    // Safety net: madrassa user without a linked mosque would otherwise see
    // every registration across all madrassas via the null filter.
    final bool blocked = user != null &&
        user.isMadrassa &&
        (user.mosqueId == null || user.mosqueId!.isEmpty);
    final course = await _service.getCourseById(widget.courseId);

    // Madrassa users can't open a course not assigned to their mosque.
    final bool denied = !isAdmin &&
        course != null &&
        user?.mosqueId != null &&
        !course.assignedMosqueIds.contains(user!.mosqueId);

    if (blocked || denied) {
      if (!mounted) return;
      setState(() {
        _user = user;
        _course = course;
        _regs = const [];
        _mosques = const [];
        _loading = false;
      });
      return;
    }

    final regs = await _service.getRegistrations(
      courseId: widget.courseId,
      mosqueId: isAdmin ? null : user?.mosqueId,
    );
    final mosques = isAdmin ? await _service.getMosques() : const <Mosque>[];
    if (!mounted) return;
    setState(() {
      _user = user;
      _course = course;
      _regs = regs;
      _mosques = mosques;
      _loading = false;
    });
  }

  Future<void> _deleteRegistration(CourseRegistration r) async {
    final isAdmin = _user?.isAdmin ?? false;
    final ownsIt = r.mosqueId == _user?.mosqueId;
    if (!isAdmin && !ownsIt) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove registration?'),
        content: Text('Remove ${r.name} from this course?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true) return;
    await _service.deleteRegistration(r.id);
    _load();
  }

  Future<void> _deleteCourse() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this course?'),
        content: const Text(
            'This deletes the course and all its registrations. Cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _service.deleteCourse(widget.courseId);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _editCourse() async {
    if (_course == null) return;
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
          builder: (_) => AddEditCourseScreen(existing: _course)),
    );
    if (updated == true) _load();
  }

  Future<void> _openRegistration() async {
    if (_course == null) return;
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
          builder: (_) => CourseRegistrationScreen(course: _course!)),
    );
    if (added == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final course = _course;
    if (course == null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: Text('Course not found')),
      );
    }
    final isAdmin = _user?.isAdmin ?? false;
    final status = course.statusAt(DateTime.now());
    final df = DateFormat.yMMMd();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        title: Text(course.title),
        actions: isAdmin
            ? [
                IconButton(
                    icon: const Icon(Icons.edit), onPressed: _editCourse),
                IconButton(
                    icon: const Icon(Icons.delete), onPressed: _deleteCourse),
              ]
            : null,
      ),
      floatingActionButton: (!isAdmin && status != CourseStatus.ended)
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.person_add),
              label: const Text('Register'),
              onPressed: _openRegistration,
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            if (course.posterUrl != null)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  course.posterUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.broken_image, size: 48),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course.title,
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _StatusPill(status: status),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '${df.format(course.startDate)} – ${df.format(course.endDate)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(course.description),
                  const SizedBox(height: 16),
                  Text('Registrations: ${_regs.length}',
                      style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
            ),
            const Divider(),
            if (isAdmin)
              ..._buildAdminGrouped(course)
            else
              ..._buildMadrassaFlat(),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildAdminGrouped(Course course) {
    final byMosque = <String, List<CourseRegistration>>{};
    for (final r in _regs) {
      byMosque.putIfAbsent(r.mosqueId, () => []).add(r);
    }
    if (byMosque.isEmpty) {
      return [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('No registrations yet.'),
        )
      ];
    }
    return byMosque.entries.map((entry) {
      final mosque = _mosques.firstWhere(
        (m) => m.id == entry.key,
        orElse: () => Mosque(
          id: entry.key,
          name: '(unknown)',
          established: '',
          address: '',
          area: '',
          foundingMembers: const [],
          departments: const [],
        ),
      );
      final isUnassigned = !course.assignedMosqueIds.contains(entry.key);
      return ExpansionTile(
        title: Row(children: [
          Expanded(child: Text(mosque.name)),
          if (isUnassigned)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Chip(
                  label: Text('unassigned'),
                  visualDensity: VisualDensity.compact),
            ),
          const SizedBox(width: 8),
          Text('${entry.value.length}'),
        ]),
        children: entry.value.map((r) => _registrantTile(r)).toList(),
      );
    }).toList();
  }

  List<Widget> _buildMadrassaFlat() {
    if (_regs.isEmpty) {
      return [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('No registrations yet. Tap Register to add one.'),
        )
      ];
    }
    return _regs.map(_registrantTile).toList();
  }

  Widget _registrantTile(CourseRegistration r) {
    final isAdmin = _user?.isAdmin ?? false;
    final ownsIt = r.mosqueId == _user?.mosqueId;
    final canDelete = isAdmin || ownsIt;
    final initial = r.name.trim().isEmpty
        ? '?'
        : r.name.trim().characters.first.toUpperCase();
    final isStudent = r.isExistingStudent;
    final tagColor =
        isStudent ? AppColors.primaryGreen : Colors.orange.shade700;
    final tagLabel = isStudent ? 'Student' : 'Ad-hoc';
    final df = DateFormat.yMMMd();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: tagColor.withOpacity(0.12),
              child: Text(
                initial,
                style: TextStyle(
                  color: tagColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.name.isEmpty ? '(no name)' : r.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: tagColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          tagLabel,
                          style: TextStyle(
                            color: tagColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (r.fatherName != null && r.fatherName!.isNotEmpty)
                    _MetaRow(icon: Icons.person_outline, text: r.fatherName!),
                  if (r.contactNumber != null && r.contactNumber!.isNotEmpty)
                    _MetaRow(icon: Icons.phone_outlined, text: r.contactNumber!),
                  if (r.registeredAt != null)
                    _MetaRow(
                      icon: Icons.event_outlined,
                      text: 'Registered ${df.format(r.registeredAt!)}',
                      muted: true,
                    ),
                ],
              ),
            ),
            if (canDelete)
              IconButton(
                icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
                tooltip: 'Remove',
                onPressed: () => _deleteRegistration(r),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final CourseStatus status;
  const _StatusPill({required this.status});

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

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool muted;
  const _MetaRow({required this.icon, required this.text, this.muted = false});

  @override
  Widget build(BuildContext context) {
    final color = muted
        ? Colors.grey.shade500
        : Theme.of(context).colorScheme.onSurface.withOpacity(0.7);
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
