import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/course.dart';
import '../screens/course_detail_screen.dart';
import '../services/firebase_service.dart';

class AssignedCoursesStrip extends StatefulWidget {
  /// If null, treats the viewer as admin (all courses, total counts).
  /// Otherwise, only courses assigned to this mosque and per-mosque counts.
  final String? mosqueId;

  const AssignedCoursesStrip({super.key, required this.mosqueId});

  @override
  State<AssignedCoursesStrip> createState() => _AssignedCoursesStripState();
}

class _AssignedCoursesStripState extends State<AssignedCoursesStrip> {
  final _service = FirebaseService();
  List<Course> _courses = const [];
  final Map<String, int> _counts = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AssignedCoursesStrip old) {
    super.didUpdateWidget(old);
    if (old.mosqueId != widget.mosqueId) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final now = DateTime.now();
    final all = await _service.getCourses(mosqueId: widget.mosqueId);
    final visible =
        all.where((c) => c.statusAt(now) != CourseStatus.ended).toList();
    final counts = <String, int>{};
    for (final c in visible) {
      counts[c.id] = await _service.getRegistrationCount(
        courseId: c.id,
        mosqueId: widget.mosqueId,
      );
    }
    if (!mounted) return;
    setState(() {
      _courses = visible;
      _counts
        ..clear()
        ..addAll(counts);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_courses.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 220,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _courses.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (ctx, i) {
          final c = _courses[i];
          return _PosterCard(
            course: c,
            count: _counts[c.id] ?? 0,
            countLabel: widget.mosqueId == null ? 'total' : 'registered',
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CourseDetailScreen(courseId: c.id),
                ),
              );
              _load();
            },
          );
        },
      ),
    );
  }
}

class _PosterCard extends StatelessWidget {
  final Course course;
  final int count;
  final String countLabel;
  final VoidCallback onTap;

  const _PosterCard({
    required this.course,
    required this.count,
    required this.countLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.MMMd();
    return SizedBox(
      width: 220,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: course.posterUrl != null
                    ? Image.network(
                        course.posterUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.image_not_supported),
                        ),
                      )
                    : Container(
                        color: Colors.grey.shade300,
                        child: const Icon(Icons.school, size: 48),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall),
                    Text(
                        '${df.format(course.startDate)} – ${df.format(course.endDate)}',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text('$count $countLabel',
                        style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
