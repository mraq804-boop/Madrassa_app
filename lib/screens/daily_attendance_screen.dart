import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/attendance_record.dart';
import '../models/student.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import '../utils/app_colors.dart';

/// Bulk-mark attendance for one date. Default state for any student without
/// a saved record on that date is **unmarked** — surfaced as a neutral chip.
class DailyAttendanceScreen extends StatefulWidget {
  final String? mosqueId;
  const DailyAttendanceScreen({super.key, this.mosqueId});

  @override
  State<DailyAttendanceScreen> createState() => _DailyAttendanceScreenState();
}

enum _AttState { unmarked, present, absent }

class _DailyAttendanceScreenState extends State<DailyAttendanceScreen> {
  final _service = FirebaseService();
  final _auth = AuthService();
  UserModel? _user;
  DateTime _date = DateTime.now();
  List<Student> _students = const [];
  // Pending edits + currently-loaded server state, both keyed by studentId.
  final Map<String, _AttState> _state = {};
  bool _loading = true;
  bool _saving = false;
  bool _unlinked = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _effectiveMosqueId =>
      (widget.mosqueId?.isNotEmpty ?? false)
          ? widget.mosqueId!
          : (_user?.mosqueId ?? '');

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
    final user = await _auth.getCurrentUserModel();
    if (!mounted) return;

    final isMadrassa = user?.isMadrassa ?? false;
    final mosqueId = (widget.mosqueId?.isNotEmpty ?? false)
        ? widget.mosqueId!
        : (user?.mosqueId ?? '');
    if (isMadrassa && mosqueId.isEmpty) {
      setState(() {
        _user = user;
        _unlinked = true;
        _loading = false;
      });
      return;
    }
    if (mosqueId.isEmpty) {
      // Admin without a mosqueId hint — can't bulk-mark without picking one.
      setState(() {
        _user = user;
        _students = const [];
        _state.clear();
        _loading = false;
      });
      return;
    }

    final students = await _service.getStudents(mosqueId: mosqueId);
    final records = await _service.getAttendanceForDate(
      mosqueId: mosqueId,
      date: _date,
    );
    final recordByStudent = <String, AttendanceRecord>{
      for (final r in records) r.studentId: r
    };

    final next = <String, _AttState>{};
    for (final s in students) {
      final r = recordByStudent[s.id];
      if (r == null) {
        next[s.id] = _AttState.unmarked;
      } else {
        next[s.id] = r.isPresent ? _AttState.present : _AttState.absent;
      }
    }

    if (!mounted) return;
    setState(() {
      _user = user;
      _students = students;
      _state
        ..clear()
        ..addAll(next);
      _unlinked = false;
      _loading = false;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;
    setState(() => _date = picked);
    _load();
  }

  Future<void> _saveAll() async {
    final mosqueId = _effectiveMosqueId;
    if (mosqueId.isEmpty || _user == null) return;
    // Only commit students whose state is present/absent. Unmarked = no record.
    final marked = <String, bool>{
      for (final entry in _state.entries)
        if (entry.value != _AttState.unmarked)
          entry.key: entry.value == _AttState.present,
    };
    if (marked.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mark at least one student first.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await _service.markBulkAttendanceForDate(
        mosqueId: mosqueId,
        date: _date,
        studentToPresent: marked,
        markedBy: _user!.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved attendance for ${marked.length} student${marked.length == 1 ? '' : 's'}.'),
          backgroundColor: AppColors.successColor,
        ),
      );
      setState(() => _saving = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
    }
  }

  void _markAll(_AttState s) {
    setState(() {
      for (final st in _students) {
        _state[st.id] = s;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat.yMMMEd().format(_date);
    final isToday = _isSameDay(_date, DateTime.now());
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        title: const Text('Daily Attendance'),
        actions: [
          if (!_loading && !_unlinked)
            IconButton(
              icon: const Icon(Icons.calendar_month),
              tooltip: 'Pick date',
              onPressed: _pickDate,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _unlinked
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
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Ask an admin to assign your account before marking attendance.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    _DateBanner(
                      label: dateLabel,
                      isToday: isToday,
                      onPick: _pickDate,
                    ),
                    _BulkActions(
                      onAllPresent: () => _markAll(_AttState.present),
                      onAllAbsent: () => _markAll(_AttState.absent),
                      onClear: () => _markAll(_AttState.unmarked),
                    ),
                    Expanded(
                      child: _students.isEmpty
                          ? const Center(child: Text('No students to mark.'))
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              itemCount: _students.length,
                              separatorBuilder: (_, __) => const Divider(
                                  height: 1, indent: 16, endIndent: 16),
                              itemBuilder: (ctx, i) {
                                final s = _students[i];
                                final st = _state[s.id] ?? _AttState.unmarked;
                                return _StudentRow(
                                  student: s,
                                  state: st,
                                  onChanged: (next) =>
                                      setState(() => _state[s.id] = next),
                                );
                              },
                            ),
                    ),
                  ],
                ),
      bottomNavigationBar: (_loading || _unlinked || _students.isEmpty)
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: _saving ? null : _saveAll,
                  child: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Save Attendance',
                          style: TextStyle(fontSize: 16)),
                ),
              ),
            ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DateBanner extends StatelessWidget {
  final String label;
  final bool isToday;
  final VoidCallback onPick;
  const _DateBanner({
    required this.label,
    required this.isToday,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.primaryGreen.withOpacity(0.08),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.calendar_today,
              size: 18, color: AppColors.primaryGreen),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(width: 8),
          if (isToday)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'TODAY',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          const Spacer(),
          TextButton.icon(
            onPressed: onPick,
            icon: const Icon(Icons.edit_calendar),
            label: const Text('Change'),
          ),
        ],
      ),
    );
  }
}

class _BulkActions extends StatelessWidget {
  final VoidCallback onAllPresent;
  final VoidCallback onAllAbsent;
  final VoidCallback onClear;
  const _BulkActions({
    required this.onAllPresent,
    required this.onAllAbsent,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onAllPresent,
              icon: const Icon(Icons.check_circle_outline,
                  color: AppColors.successColor),
              label: const Text('All present'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onAllAbsent,
              icon: const Icon(Icons.cancel_outlined,
                  color: AppColors.errorColor),
              label: const Text('All absent'),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Clear all',
            onPressed: onClear,
            icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _StudentRow extends StatelessWidget {
  final Student student;
  final _AttState state;
  final ValueChanged<_AttState> onChanged;
  const _StudentRow({
    required this.student,
    required this.state,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: AppColors.primaryGreen.withOpacity(0.12),
        child: Text(
          student.name.trim().isEmpty
              ? '?'
              : student.name.trim().characters.first.toUpperCase(),
          style: const TextStyle(
            color: AppColors.primaryGreen,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      title: Text(
        student.name.isEmpty ? '(unnamed)' : student.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [
          if (student.admissionNumber.isNotEmpty)
            '#${student.admissionNumber}',
          if (student.department.isNotEmpty) student.department,
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Wrap(
        spacing: 4,
        children: [
          _StateChip(
            label: 'P',
            color: AppColors.successColor,
            selected: state == _AttState.present,
            onTap: () => onChanged(_AttState.present),
          ),
          _StateChip(
            label: 'A',
            color: AppColors.errorColor,
            selected: state == _AttState.absent,
            onTap: () => onChanged(_AttState.absent),
          ),
        ],
      ),
    );
  }
}

class _StateChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _StateChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : color.withOpacity(0.4),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : color,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
