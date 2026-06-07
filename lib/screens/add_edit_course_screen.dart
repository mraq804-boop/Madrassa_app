import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/course.dart';
import '../models/mosque.dart';
import '../services/firebase_service.dart';
import '../utils/app_colors.dart';

class AddEditCourseScreen extends StatefulWidget {
  final Course? existing;
  const AddEditCourseScreen({super.key, this.existing});

  @override
  State<AddEditCourseScreen> createState() => _AddEditCourseScreenState();
}

class _AddEditCourseScreenState extends State<AddEditCourseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = FirebaseService();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  DateTime? _start;
  DateTime? _end;
  List<Mosque> _mosques = const [];
  final Set<String> _selectedMosqueIds = {};
  bool _saving = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _titleCtrl.text = e.title;
      _descCtrl.text = e.description;
      _start = e.startDate;
      _end = e.endDate;
      _selectedMosqueIds.addAll(e.assignedMosqueIds);
    }
    _loadMosques();
  }

  Future<void> _loadMosques() async {
    final list = await _service.getMosques();
    if (!mounted) return;
    setState(() {
      _mosques = list;
      _loading = false;
    });
  }

  Future<void> _pickDate({required bool start}) async {
    final initial = (start ? _start : _end) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = picked;
        if (_end != null && _end!.isBefore(picked)) _end = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_start == null || _end == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick start and end dates')),
      );
      return;
    }
    if (_end!.isBefore(_start!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date must be on or after start')),
      );
      return;
    }
    if (_selectedMosqueIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Assign to at least one madrassa')),
      );
      return;
    }
    setState(() => _saving = true);

    try {
      final isNew = widget.existing == null;
      final course = Course(
        id: widget.existing?.id ?? '',
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        posterUrl: widget.existing?.posterUrl,
        startDate: _start!,
        endDate: _end!,
        assignedMosqueIds: _selectedMosqueIds.toList(),
      );

      if (isNew) {
        await _service.addCourse(course);
      } else {
        await _service.updateCourse(widget.existing!.id, course);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.yMMMd();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        title: Text(widget.existing == null ? 'New Course' : 'Edit Course'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Title is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Description is required'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_today),
                          label: Text(
                              _start == null ? 'Start date' : df.format(_start!)),
                          onPressed: () => _pickDate(start: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.event),
                          label: Text(
                              _end == null ? 'End date' : df.format(_end!)),
                          onPressed: () => _pickDate(start: false),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  Text('Assigned Madrassas',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _mosques.map((m) {
                      final selected = _selectedMosqueIds.contains(m.id);
                      return FilterChip(
                        label: Text(m.name),
                        selected: selected,
                        onSelected: (v) {
                          setState(() {
                            if (v) {
                              _selectedMosqueIds.add(m.id);
                            } else {
                              _selectedMosqueIds.remove(m.id);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                    ),
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : Text(widget.existing == null ? 'Create' : 'Save'),
                  ),
                ],
              ),
            ),
    );
  }
}
