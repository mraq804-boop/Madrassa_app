import 'package:flutter/material.dart';
import '../utils/cnic_formatter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../models/student.dart';
import '../models/department.dart';
import '../services/firebase_service.dart';

class StudentRegistrationScreen extends StatefulWidget {
  final String? mosqueId;

  const StudentRegistrationScreen({super.key, this.mosqueId});

  @override
  State<StudentRegistrationScreen> createState() => _StudentRegistrationScreenState();
}

class _StudentRegistrationScreenState extends State<StudentRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _fatherNameController = TextEditingController();
  final _bFormController = TextEditingController();
  final _contactController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _addressController = TextEditingController();
  final _admissionNumberController = TextEditingController();
  final _parentIdCardController = TextEditingController();
  final _classSectionController = TextEditingController();
  final FirebaseService _firebaseService = FirebaseService();
  bool _isLoading = false;
  List<Department> _departments = [];

  String? _selectedDepartment;
  String? _selectedGender;
  DateTime? _dateOfBirth;
  DateTime? _admissionDate;

  @override
  void initState() {
    super.initState();
    _loadDepartments();
  }

  Future<void> _loadDepartments() async {
    final list = await _firebaseService.getAllDepartments();
    if (mounted) setState(() => _departments = list);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _fatherNameController.dispose();
    _bFormController.dispose();
    _contactController.dispose();
    _whatsappController.dispose();
    _addressController.dispose();
    _admissionNumberController.dispose();
    _parentIdCardController.dispose();
    _classSectionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Registration'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Personal Information'),
              _buildTextField(_nameController, 'Name *', Icons.person),
              _buildTextField(_fatherNameController, 'Father/Guardian Name *', Icons.person_outline),
              _buildDatePicker('Date of Birth', _dateOfBirth, (date) {
                setState(() {
                  _dateOfBirth = date;
                });
              }),
              _buildCnicField(_bFormController, 'B-Form Number', Icons.badge),
              _buildTextField(_contactController, 'Contact Number', Icons.phone),
              _buildTextField(_whatsappController, 'WhatsApp Number *', Icons.chat),
              _buildTextField(_addressController, 'Address', Icons.location_on),
              _buildDropdown('Gender', _selectedGender, ['Male', 'Female'], (value) {
                setState(() {
                  _selectedGender = value;
                });
              }),
              const SizedBox(height: 24),
              _buildSectionTitle('Educational Information'),
              _buildTextField(_admissionNumberController, 'Admission Number *', Icons.numbers),
              _buildDatePicker('Admission Date *', _admissionDate, (date) {
                setState(() {
                  _admissionDate = date;
                });
              }),
              _buildDropdown(
                'Department *',
                _selectedDepartment,
                _departments.map((d) => d.name).toList(),
                (value) {
                  setState(() {
                    _selectedDepartment = value;
                  });
                },
              ),
              _buildTextField(_classSectionController, 'Class/Section *', Icons.class_),
              const SizedBox(height: 24),
              _buildSectionTitle('Parents/Guardian Information'),
              _buildTextField(TextEditingController(), 'Father/Guardian Name *', Icons.person),
              _buildCnicField(_parentIdCardController, 'National ID Card Number *', Icons.credit_card),
              _buildTextField(TextEditingController(), 'Monthly Income', Icons.attach_money),
              _buildTextField(TextEditingController(), 'Source of Income', Icons.business),
              _buildTextField(TextEditingController(), 'Monthly Contribution', Icons.payments),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : () async {
                    if (_formKey.currentState!.validate()) {
                      if (_admissionDate == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please select admission date'),
                            backgroundColor: AppColors.errorColor,
                          ),
                        );
                        return;
                      }
                      await _handleSubmit();
                    }
                  },
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          'Submit Registration',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, top: 8),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryGreen,
        ),
      ),
    );
  }

  Widget _buildCnicField(TextEditingController controller, String label, IconData icon) {
    final isRequired = label.contains('*');
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [CnicInputFormatter()],
        decoration: InputDecoration(
          labelText: label,
          hintText: '35202-1234567-1',
          prefixIcon: Icon(icon, color: AppColors.primaryGreen),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        validator: isRequired ? cnicValidator : (v) {
          if (v == null || v.isEmpty) return null;
          return cnicValidator(v);
        },
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon) {
    final isRequired = label.contains('*');
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: AppColors.primaryGreen),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        validator: isRequired
            ? (value) {
                if (value == null || value.isEmpty) {
                  return 'This field is required';
                }
                return null;
              }
            : null,
      ),
    );
  }

  Widget _buildDatePicker(String label, DateTime? selectedDate, Function(DateTime) onDateSelected) {
    final isRequired = label.contains('*');
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () async {
          final date = await showDatePicker(
            context: context,
            initialDate: selectedDate ?? DateTime.now(),
            firstDate: DateTime(1900),
            lastDate: DateTime.now(),
          );
          if (date != null) {
            onDateSelected(date);
          }
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Icons.calendar_today, color: AppColors.primaryGreen),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            suffixIcon: const Icon(Icons.arrow_drop_down),
          ),
          child: Text(
            selectedDate != null
                ? '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}'
                : 'Select date',
            style: GoogleFonts.poppins(
              color: selectedDate != null ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (widget.mosqueId == null || widget.mosqueId!.isEmpty) {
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
      final student = Student(
        id: '',
        name: _nameController.text.trim(),
        fatherName: _fatherNameController.text.trim(),
        admissionNumber: _admissionNumberController.text.trim(),
        admissionDate: _admissionDate!,
        department: _selectedDepartment ?? '',
        classSection: _classSectionController.text.trim(),
        dateOfBirth: _dateOfBirth,
        bFormNumber: _bFormController.text.trim().isEmpty ? null : _bFormController.text.trim(),
        contactNumber: _contactController.text.trim().isEmpty ? null : _contactController.text.trim(),
        whatsappNumber: _whatsappController.text.trim().isEmpty ? null : _whatsappController.text.trim(),
        address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
        gender: _selectedGender,
        mosqueId: widget.mosqueId,
      );

      await _firebaseService.addStudent(student);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Student registered successfully!'),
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

  Widget _buildDropdown(String label, String? selectedValue, List<String> items, Function(String?) onChanged) {
    final isRequired = label.contains('*');
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: selectedValue,
        isExpanded: true,
        menuMaxHeight: 300,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        items: items.map((item) {
          return DropdownMenuItem(
            value: item,
            child: SizedBox(
              width: double.infinity,
              child: Text(item),
            ),
          );
        }).toList(),
        onChanged: onChanged,
        validator: isRequired
            ? (value) {
                if (value == null || value.isEmpty) {
                  return 'This field is required';
                }
                return null;
              }
            : null,
      ),
    );
  }
}
