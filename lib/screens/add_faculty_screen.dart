import 'package:flutter/material.dart';
import '../utils/cnic_formatter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../models/faculty.dart';
import '../models/department.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';

class AddFacultyScreen extends StatefulWidget {
  final Faculty? faculty; // If provided, we're editing
  final String? mosqueId; // If provided, pre-fill mosque
  final String? initialType; // If provided, locks Type and hides the dropdown

  const AddFacultyScreen({super.key, this.faculty, this.mosqueId, this.initialType});

  @override
  State<AddFacultyScreen> createState() => _AddFacultyScreenState();
}

class _AddFacultyScreenState extends State<AddFacultyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _fatherNameController = TextEditingController();
  final _idCardController = TextEditingController();
  final _gradeController = TextEditingController();
  List<Department> _departments = [];
  final Set<String> _selectedDepartments = <String>{};
  final _responsibilityController = TextEditingController();
  final _mobileController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _permanentAddressController = TextEditingController();
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  String _selectedType = 'teaching';
  String? _selectedGender;
  String? _selectedMaritalStatus;
  String? _selectedNationality;
  String? _selectedDomicile;
  DateTime? _selectedDateOfBirth;
  String? _mosqueId;

  bool get isEditing => widget.faculty != null;

  @override
  void initState() {
    super.initState();
    _loadMosqueId();
    _loadDepartments();
    if (isEditing) {
      final f = widget.faculty!;
      _nameController.text = f.name;
      _fatherNameController.text = f.fatherName;
      _idCardController.text = f.idCardNumber;
      _selectedDepartments.addAll(f.departments);
      _gradeController.text = f.grade;
      _selectedType = f.type;
      _responsibilityController.text = f.responsibility ?? '';
      _mobileController.text = f.mobileNumber ?? '';
      _whatsappController.text = f.whatsappNumber ?? '';
      _permanentAddressController.text = f.permanentAddress ?? '';
      _selectedGender = f.gender;
      _selectedMaritalStatus = f.maritalStatus;
      _selectedNationality = f.nationality;
      _selectedDomicile = f.domicile;
      _selectedDateOfBirth = f.dateOfBirth;
    } else {
      _mosqueId = widget.mosqueId;
    }
    if (!isEditing && widget.initialType != null) {
      _selectedType = widget.initialType!;
    }
  }

  Future<void> _loadMosqueId() async {
    if (isEditing && widget.faculty != null) {
      return;
    }
    final user = await _authService.getCurrentUserModel();
    if (user?.mosqueId != null) {
      setState(() {
        _mosqueId = user!.mosqueId;
      });
    }
  }

  Future<void> _loadDepartments() async {
    final list = await _firebaseService.getAllDepartments();
    if (mounted) setState(() => _departments = list);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _fatherNameController.dispose();
    _idCardController.dispose();
    _gradeController.dispose();
    _responsibilityController.dispose();
    _mobileController.dispose();
    _whatsappController.dispose();
    _permanentAddressController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    if (_mosqueId == null || _mosqueId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Cannot save: your account isn\'t linked to a madrassa yet. Ask an admin to assign you first.'),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final faculty = Faculty(
        id: isEditing ? widget.faculty!.id : '',
        name: _nameController.text.trim(),
        fatherName: _fatherNameController.text.trim(),
        idCardNumber: _idCardController.text.trim(),
        departments: _selectedDepartments.toList(),
        grade: _gradeController.text.trim(),
        type: _selectedType,
        responsibility: _responsibilityController.text.trim().isEmpty
            ? null
            : _responsibilityController.text.trim(),
        mobileNumber: _mobileController.text.trim().isEmpty
            ? null
            : _mobileController.text.trim(),
        whatsappNumber: _whatsappController.text.trim().isEmpty
            ? null
            : _whatsappController.text.trim(),
        permanentAddress: _permanentAddressController.text.trim().isEmpty
            ? null
            : _permanentAddressController.text.trim(),
        gender: _selectedGender,
        maritalStatus: _selectedMaritalStatus,
        nationality: _selectedNationality,
        domicile: _selectedDomicile,
        dateOfBirth: _selectedDateOfBirth,
        mosqueId: _mosqueId,
      );

      if (isEditing) {
        await _firebaseService.updateFaculty(faculty.id, faculty);
      } else {
        await _firebaseService.addFaculty(faculty);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing ? 'Faculty updated successfully' : 'Faculty added successfully'),
            backgroundColor: AppColors.successColor,
          ),
        );
        Navigator.pop(context, true);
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

  Future<void> _selectDateOfBirth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDateOfBirth ?? DateTime.now().subtract(const Duration(days: 365 * 25)),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDateOfBirth = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Faculty' : 'Add Faculty'),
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
                  labelText: 'Full Name *',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Father Name Field
              TextFormField(
                controller: _fatherNameController,
                decoration: InputDecoration(
                  labelText: 'Father Name *',
                  prefixIcon: const Icon(Icons.person_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter father name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // ID Card Number
              TextFormField(
                controller: _idCardController,
                keyboardType: TextInputType.number,
                inputFormatters: [CnicInputFormatter()],
                decoration: InputDecoration(
                  labelText: 'ID Card Number *',
                  hintText: '35202-1234567-1',
                  prefixIcon: const Icon(Icons.badge),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: cnicValidator,
              ),
              const SizedBox(height: 16),
              // Departments (multi-select)
              FormField<Set<String>>(
                initialValue: _selectedDepartments,
                validator: (value) {
                  if (_selectedDepartments.isEmpty) return 'Please select at least one department';
                  return null;
                },
                builder: (state) {
                  return InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Departments *',
                      prefixIcon: const Icon(Icons.school),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      errorText: state.errorText,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _departments.map((d) {
                          final selected = _selectedDepartments.contains(d.name);
                          return FilterChip(
                            label: Text('${d.nameEn} - ${d.name}'),
                            selected: selected,
                            onSelected: (isSelected) {
                              setState(() {
                                if (isSelected) {
                                  _selectedDepartments.add(d.name);
                                } else {
                                  _selectedDepartments.remove(d.name);
                                }
                                state.didChange(_selectedDepartments);
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              // Grade
              TextFormField(
                controller: _gradeController,
                decoration: InputDecoration(
                  labelText: 'Grade *',
                  prefixIcon: const Icon(Icons.grade),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter grade';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Type Selection — hidden when initialType is provided (came from a tab)
              if (widget.initialType == null && !isEditing) ...[
                DropdownButtonFormField<String>(
                  value: _selectedType,
                  isExpanded: true,
                  menuMaxHeight: 300,
                  decoration: InputDecoration(
                    labelText: 'Type *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'teaching',
                      child: SizedBox(width: double.infinity, child: Text('Teaching')),
                    ),
                    DropdownMenuItem(
                      value: 'non-teaching',
                      child: SizedBox(width: double.infinity, child: Text('Non-Teaching')),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedType = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
              ],
              // Responsibility (for non-teaching)
              if (_selectedType == 'non-teaching')
                TextFormField(
                  controller: _responsibilityController,
                  decoration: InputDecoration(
                    labelText: 'Responsibility',
                    prefixIcon: const Icon(Icons.work),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              if (_selectedType == 'non-teaching') const SizedBox(height: 16),
              // Gender
              DropdownButtonFormField<String>(
                value: _selectedGender,
                isExpanded: true,
                menuMaxHeight: 300,
                decoration: InputDecoration(
                  labelText: 'Gender',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Male',
                    child: SizedBox(width: double.infinity, child: Text('Male')),
                  ),
                  DropdownMenuItem(
                    value: 'Female',
                    child: SizedBox(width: double.infinity, child: Text('Female')),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedGender = value;
                  });
                },
              ),
              const SizedBox(height: 16),
              // Date of Birth
              InkWell(
                onTap: _selectDateOfBirth,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Date of Birth',
                    prefixIcon: const Icon(Icons.calendar_today),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _selectedDateOfBirth != null
                        ? '${_selectedDateOfBirth!.day}/${_selectedDateOfBirth!.month}/${_selectedDateOfBirth!.year}'
                        : 'Select Date of Birth',
                    style: GoogleFonts.poppins(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Mobile Number
              TextFormField(
                controller: _mobileController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Mobile Number',
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // WhatsApp Number
              TextFormField(
                controller: _whatsappController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'WhatsApp Number',
                  prefixIcon: const Icon(Icons.chat),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Permanent Address
              TextFormField(
                controller: _permanentAddressController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Permanent Address',
                  prefixIcon: const Icon(Icons.location_on),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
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
                          isEditing ? 'Update Faculty' : 'Add Faculty',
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
}
