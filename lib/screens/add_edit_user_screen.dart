import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import '../models/mosque.dart';

class AddEditUserScreen extends StatefulWidget {
  final UserModel? user;

  const AddEditUserScreen({super.key, this.user});

  @override
  State<AddEditUserScreen> createState() => _AddEditUserScreenState();
}

class _AddEditUserScreenState extends State<AddEditUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();
  final FirebaseService _firebaseService = FirebaseService();
  bool _isLoading = false;
  UserRole _selectedRole = UserRole.madrassa;
  String? _selectedMosqueId;
  String? _selectedMosqueName;
  List<Mosque> _mosques = [];

  bool get isEditing => widget.user != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _nameController.text = widget.user!.displayName ?? '';
      _emailController.text = widget.user!.email;
      _selectedRole = widget.user!.role;
      _selectedMosqueId = widget.user!.mosqueId;
      _selectedMosqueName = widget.user!.mosqueName;
    }
    _loadMosques();
  }

  Future<void> _loadMosques() async {
    try {
      final mosques = await _firebaseService.getMosques();
      setState(() {
        _mosques = mosques;
      });
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _showMosqueSelection() async {
    final selected = await showDialog<Mosque>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Mosque'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _mosques.length,
            itemBuilder: (context, index) {
              final mosque = _mosques[index];
              return ListTile(
                title: Text(mosque.name),
                subtitle: Text(mosque.address),
                onTap: () => Navigator.pop(context, mosque),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _selectedMosqueId = null;
                _selectedMosqueName = null;
              });
              Navigator.pop(context);
            },
            child: const Text('Clear'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (selected != null) {
      setState(() {
        _selectedMosqueId = selected.id;
        _selectedMosqueName = selected.name;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      if (isEditing) {
        // Update existing user
        final updatedUser = widget.user!.copyWith(
          displayName: _nameController.text.trim(),
          role: _selectedRole,
          mosqueId: _selectedMosqueId,
          mosqueName: _selectedMosqueName,
        );
        await _authService.updateUserInfo(updatedUser);
      } else {
        // Create new user
        if (_passwordController.text.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Password is required for new users'),
              backgroundColor: AppColors.errorColor,
            ),
          );
          setState(() {
            _isLoading = false;
          });
          return;
        }

        await _authService.registerWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          displayName: _nameController.text.trim(),
          role: _selectedRole,
          mosqueId: _selectedMosqueId,
          mosqueName: _selectedMosqueName,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing ? 'User updated successfully' : 'User created successfully'),
            backgroundColor: AppColors.successColor,
          ),
        );
        Navigator.pop(context);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit User' : 'Add User'),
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
                  labelText: 'Full Name',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Email Field
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                enabled: !isEditing, // Can't change email for existing users
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an email';
                  }
                  if (!value.contains('@')) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Role Selection
              DropdownButtonFormField<UserRole>(
                  value: _selectedRole,
                  isExpanded: true,
                  menuMaxHeight: 300,
                  decoration: InputDecoration(
                    labelText: 'Role',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: [
                    UserRole.admin,
                    UserRole.madrassa,
                  ].map((role) {
                    return DropdownMenuItem(
                      value: role,
                      child: SizedBox(
                        width: double.infinity,
                        child: Text(role.displayName),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedRole = value;
                      });
                    }
                  },
                ),
              const SizedBox(height: 16),
              // Password Field (only for new users)
              if (!isEditing)
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
              if (!isEditing) const SizedBox(height: 16),
              // Mosque Selection (only for Madrassa role)
              if (_selectedRole == UserRole.madrassa) ...[
                InkWell(
                  onTap: _showMosqueSelection,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Mosque (Optional)',
                      prefixIcon: const Icon(Icons.mosque),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      _selectedMosqueName ?? 'Select Mosque',
                      style: GoogleFonts.poppins(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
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
                          isEditing ? 'Update User' : 'Create User',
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
