import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../models/mosque.dart';
import '../models/department.dart';
import '../services/firebase_service.dart';

class AddMosqueScreen extends StatefulWidget {
  final Mosque? mosque; // If provided, we're editing

  const AddMosqueScreen({super.key, this.mosque});

  @override
  State<AddMosqueScreen> createState() => _AddMosqueScreenState();
}

class _AddMosqueScreenState extends State<AddMosqueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _establishedController = TextEditingController();
  final _addressController = TextEditingController();
  final _areaController = TextEditingController();
  final _foundingMembersController = TextEditingController();
  final List<String> _departments = [];
  final List<String> _foundingMembers = [];
  List<Department> _allDepartments = [];
  final FirebaseService _firebaseService = FirebaseService();
  bool _isLoading = false;

  bool get isEditing => widget.mosque != null;

  @override
  void initState() {
    super.initState();
    _loadDepartments();
    if (isEditing) {
      _nameController.text = widget.mosque!.name;
      _establishedController.text = widget.mosque!.established;
      _addressController.text = widget.mosque!.address;
      _areaController.text = widget.mosque!.area;
      _departments.addAll(widget.mosque!.departments);
      _foundingMembers.addAll(widget.mosque!.foundingMembers);
    }
  }

  Future<void> _loadDepartments() async {
    final list = await _firebaseService.getAllDepartments();
    if (mounted) setState(() => _allDepartments = list);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _establishedController.dispose();
    _addressController.dispose();
    _areaController.dispose();
    _foundingMembersController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final mosque = Mosque(
        id: isEditing ? widget.mosque!.id : '',
        name: _nameController.text.trim(),
        established: _establishedController.text.trim(),
        address: _addressController.text.trim(),
        area: _areaController.text.trim(),
        foundingMembers: _foundingMembers,
        departments: _departments,
      );

      if (isEditing) {
        await _firebaseService.updateMosque(mosque.id, mosque);
      } else {
        await _firebaseService.addMosque(mosque);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing ? 'Mosque updated successfully' : 'Mosque added successfully'),
            backgroundColor: AppColors.successColor,
          ),
        );
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppColors.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _addDepartment() {
    final available = _allDepartments
        .where((d) => !_departments.contains(d.name))
        .toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All departments are already added'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
      return;
    }
    String? selected;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Department'),
              content: DropdownButtonFormField<String>(
                value: selected ?? available.first.name,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Department',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: available
                    .map((d) => DropdownMenuItem(
                          value: d.name,
                          child: Text('${d.nameEn} - ${d.name}'),
                        ))
                    .toList(),
                onChanged: (value) => setDialogState(() => selected = value),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    final name = selected ?? available.first.name;
                    setState(() {
                      _departments.add(name);
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _removeDepartment(int index) {
    setState(() {
      _departments.removeAt(index);
    });
  }

  void _addFoundingMember() {
    showDialog(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Add Founding Member'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Member Name',
              hintText: 'Enter member name',
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  setState(() {
                    _foundingMembers.add(controller.text.trim());
                  });
                  Navigator.pop(context);
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _removeFoundingMember(int index) {
    setState(() {
      _foundingMembers.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Mosque' : 'Add Mosque'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Name Field
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Mosque Name *',
                  prefixIcon: const Icon(Icons.mosque),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter mosque name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Established Field
              TextFormField(
                controller: _establishedController,
                decoration: InputDecoration(
                  labelText: 'Established Year',
                  prefixIcon: const Icon(Icons.calendar_today),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Address Field
              TextFormField(
                controller: _addressController,
                decoration: InputDecoration(
                  labelText: 'Address *',
                  prefixIcon: const Icon(Icons.location_on),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                maxLines: 2,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Area Field
              TextFormField(
                controller: _areaController,
                decoration: InputDecoration(
                  labelText: 'Area/Locality',
                  prefixIcon: const Icon(Icons.map),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Departments Section
              _buildSection(
                'Departments',
                Icons.school,
                _departments,
                _addDepartment,
                _removeDepartment,
                'No departments added',
              ),
              const SizedBox(height: 24),
              // Founding Members Section
              _buildSection(
                'Founding Members',
                Icons.people,
                _foundingMembers,
                _addFoundingMember,
                _removeFoundingMember,
                'No founding members added',
              ),
              const SizedBox(height: 32),
              // Save Button
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSave,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          isEditing ? 'Update Mosque' : 'Add Mosque',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(
    String title,
    IconData icon,
    List<String> items,
    VoidCallback onAdd,
    Function(int) onRemove,
    String emptyMessage,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.primaryGreen),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.add_circle, color: AppColors.primaryGreen),
                  onPressed: onAdd,
                  tooltip: 'Add $title',
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: Text(
                    emptyMessage,
                    style: GoogleFonts.poppins(
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              )
            else
              ...items.asMap().entries.map((entry) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: AppColors.backgroundLight,
                  child: ListTile(
                    title: Text(
                      entry.value,
                      style: GoogleFonts.poppins(),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: AppColors.errorColor),
                      onPressed: () => onRemove(entry.key),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
