import 'package:flutter/material.dart';
import '../models/course.dart';
import '../models/course_registration.dart';
import '../models/mosque.dart';
import '../models/student.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import '../utils/app_colors.dart';

enum _Mode { existing, newPerson }

class CourseRegistrationScreen extends StatefulWidget {
  final Course course;
  const CourseRegistrationScreen({super.key, required this.course});

  @override
  State<CourseRegistrationScreen> createState() =>
      _CourseRegistrationScreenState();
}

class _CourseRegistrationScreenState extends State<CourseRegistrationScreen> {
  final _service = FirebaseService();
  final _auth = AuthService();
  final _formKey = GlobalKey<FormState>();

  UserModel? _user;
  _Mode _mode = _Mode.existing;
  List<Mosque> _mosques = const [];
  String? _selectedMosqueId; // admin only
  List<Student> _students = const [];
  Student? _selectedStudent;

  final _nameCtrl = TextEditingController();
  final _fatherCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = await _auth.getCurrentUserModel();
    final isAdmin = user?.isAdmin ?? false;
    final ownMosqueId = isAdmin ? null : user?.mosqueId;

    // Anyone without a known mosqueId (admin or a madrassa user whose account
    // isn't linked to a mosque) needs the mosque picker. Admin can pick any
    // mosque; a madrassa-without-mosque is limited to mosques this course is
    // assigned to.
    final allMosques = await _service.getMosques();
    final List<Mosque> mosques;
    if (isAdmin) {
      mosques = allMosques;
    } else if (ownMosqueId == null) {
      mosques = allMosques
          .where((m) => widget.course.assignedMosqueIds.contains(m.id))
          .toList();
    } else {
      mosques = const [];
    }

    final students = ownMosqueId == null
        ? const <Student>[]
        : await _service.getStudents(mosqueId: ownMosqueId);

    if (!mounted) return;
    setState(() {
      _user = user;
      _mosques = mosques;
      _students = students;
      _loading = false;
    });
  }

  Future<void> _loadStudentsForAdminMosque(String mosqueId) async {
    final students = await _service.getStudents(mosqueId: mosqueId);
    if (!mounted) return;
    setState(() {
      _students = students;
      _selectedStudent = null;
    });
  }

  void _onSelectStudent(Student? s) {
    setState(() {
      _selectedStudent = s;
      if (s != null) {
        _nameCtrl.text = s.name;
        _fatherCtrl.text = s.fatherName;
        _contactCtrl.text = s.contactNumber ?? '';
      }
    });
  }

  Future<void> _submit() async {
    final isAdmin = _user?.isAdmin ?? false;
    final status = widget.course.statusAt(DateTime.now());
    if (status == CourseStatus.ended) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registrations are closed for this course')),
      );
      return;
    }

    final needsPicker = isAdmin || _user?.mosqueId == null;
    final targetMosqueId = needsPicker ? _selectedMosqueId : _user!.mosqueId;
    if (targetMosqueId == null || targetMosqueId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick a madrassa first')),
      );
      return;
    }
    if (_mode == _Mode.existing && _selectedStudent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a student or switch to "New person"')),
      );
      return;
    }
    if (_mode == _Mode.newPerson && !_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final reg = CourseRegistration(
        id: '',
        courseId: widget.course.id,
        mosqueId: targetMosqueId,
        studentId: _mode == _Mode.existing ? _selectedStudent!.id : null,
        name: _mode == _Mode.existing
            ? _selectedStudent!.name
            : _nameCtrl.text.trim(),
        fatherName: _mode == _Mode.existing
            ? _selectedStudent!.fatherName
            : (_fatherCtrl.text.trim().isEmpty
                ? null
                : _fatherCtrl.text.trim()),
        contactNumber: _mode == _Mode.existing
            ? _selectedStudent!.contactNumber
            : (_contactCtrl.text.trim().isEmpty
                ? null
                : _contactCtrl.text.trim()),
        registeredBy: _user!.id,
      );
      await _service.addRegistration(reg);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on DuplicateRegistrationException catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This student is already registered.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Registration failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _user?.isAdmin ?? false;
    final needsPicker = isAdmin || _user?.mosqueId == null;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        title: Text('Register · ${widget.course.title}'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (needsPicker) ...[
                    DropdownButtonFormField<String>(
                      value: _selectedMosqueId,
                      decoration: const InputDecoration(
                        labelText: 'Madrassa',
                        border: OutlineInputBorder(),
                      ),
                      items: _mosques
                          .map((m) => DropdownMenuItem(
                                value: m.id,
                                child: Text(m.name),
                              ))
                          .toList(),
                      onChanged: (v) {
                        setState(() => _selectedMosqueId = v);
                        if (v != null) _loadStudentsForAdminMosque(v);
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  SegmentedButton<_Mode>(
                    segments: const [
                      ButtonSegment(
                          value: _Mode.existing, label: Text('Existing student')),
                      ButtonSegment(
                          value: _Mode.newPerson, label: Text('New person')),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (s) => setState(() => _mode = s.first),
                  ),
                  const SizedBox(height: 16),
                  if (_mode == _Mode.existing) ...[
                    DropdownButtonFormField<Student>(
                      value: _selectedStudent,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Student',
                        border: OutlineInputBorder(),
                      ),
                      items: _students
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text('${s.name} (${s.admissionNumber})'),
                              ))
                          .toList(),
                      onChanged: _onSelectStudent,
                    ),
                    if (_selectedStudent != null) ...[
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Name: ${_selectedStudent!.name}'),
                              Text('Father: ${_selectedStudent!.fatherName}'),
                              if (_selectedStudent!.contactNumber != null)
                                Text(
                                    'Contact: ${_selectedStudent!.contactNumber}'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ] else ...[
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Name is required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _fatherCtrl,
                      decoration: const InputDecoration(
                        labelText: "Father's name",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _contactCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Contact number',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                    ),
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Text('Submit'),
                  ),
                ],
              ),
            ),
    );
  }
}
