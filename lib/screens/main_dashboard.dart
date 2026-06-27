import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import 'home_page.dart';
import 'mosques_list_screen.dart';
import 'faculty_list_screen.dart';
import 'students_list_screen.dart';
import 'departments_screen.dart';
import 'central_dashboard_screen.dart';
import 'personal_dashboard_screen.dart';
import 'users_list_screen.dart';
import 'login_screen.dart';

class MainDashboard extends StatefulWidget {
  const MainDashboard({super.key});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int _selectedIndex = 0;
  final AuthService _authService = AuthService();
  UserModel? _currentUser;
  bool _isLoadingUser = true;

  List<Widget> get _adminScreens => [
    const CentralDashboardScreen(embedded: true),
    const MosquesListScreen(),
    const DepartmentsScreen(),
    const FacultyListScreen(),
    const StudentsListScreen(),
  ];

  List<Widget> get _madrassaScreens => [
    const PersonalDashboardScreen(embedded: true),
    FacultyListScreen(mosqueId: _currentUser?.mosqueId),
    StudentsListScreen(mosqueId: _currentUser?.mosqueId),
  ];

  List<Widget> get _screens {
    if (_currentUser == null) return [];
    return _currentUser!.isAdmin ? _adminScreens : _madrassaScreens;
  }

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    setState(() {
      _isLoadingUser = true;
    });
    final user = await _authService.getCurrentUserModel();
    setState(() {
      _currentUser = user;
      _isLoadingUser = false;
      // Ensure selected tab is valid for this role (admin: 5 screens, madrassa: 4)
      if (user != null) {
        final screenCount = user.isAdmin ? _adminScreens.length : _madrassaScreens.length;
        if (_selectedIndex >= screenCount) _selectedIndex = 0;
      }
    });
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _authService.signOut();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              // Show notifications
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'central') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CentralDashboardScreen(),
                  ),
                ).then((value) {
                  if (value != null && value is int && mounted) {
                    setState(() => _selectedIndex = value);
                  }
                });
              } else if (value == 'personal') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PersonalDashboardScreen(),
                  ),
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'personal',
                child: Text('Personal Dashboard'),
              ),
              if (_currentUser?.isAdmin == true)
                const PopupMenuItem(
                  value: 'central',
                  child: Text('Central Dashboard'),
                ),
            ],
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: _isLoadingUser
          ? const Center(child: CircularProgressIndicator())
          : _currentUser == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 64, color: AppColors.errorColor),
                      const SizedBox(height: 16),
                      Text(
                        'Unable to load user data',
                        style: GoogleFonts.poppins(fontSize: 18),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: _loadCurrentUser,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _screens.isNotEmpty && _selectedIndex < _screens.length
                  ? _screens[_selectedIndex]
                  : const Center(child: CircularProgressIndicator()),
      bottomNavigationBar: _isLoadingUser || _currentUser == null
          ? null
          : _currentUser!.isAdmin
          ? BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              type: BottomNavigationBarType.fixed,
              selectedItemColor: AppColors.primaryGreen,
              unselectedItemColor: AppColors.textSecondary,
              backgroundColor: Colors.white,
              selectedLabelStyle: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: GoogleFonts.poppins(
                fontSize: 12,
              ),
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard),
                  label: 'Dashboard',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.mosque),
                  label: 'Mosques',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.school),
                  label: 'Departments',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.people),
                  label: 'Faculty',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person),
                  label: 'Students',
                ),
              ],
            )
          : BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              type: BottomNavigationBarType.fixed,
              selectedItemColor: AppColors.primaryGreen,
              unselectedItemColor: AppColors.textSecondary,
              backgroundColor: Colors.white,
              selectedLabelStyle: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: GoogleFonts.poppins(
                fontSize: 12,
              ),
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard),
                  label: 'Dashboard',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.people),
                  label: 'Faculty',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person),
                  label: 'Students',
                ),
              ],
            ),
    );
  }

  String _getAppBarTitle() {
    if (_currentUser?.isAdmin == true) {
      switch (_selectedIndex) {
        case 0:
          return 'Central Dashboard';
        case 1:
          return 'Mosques';
        case 2:
          return 'Departments';
        case 3:
          return 'Faculty';
        case 4:
          return 'Students';
        default:
          return 'Madrassa App';
      }
    } else {
      switch (_selectedIndex) {
        case 0:
          return _currentUser?.mosqueName ?? 'Dashboard';
        case 1:
          return 'Faculty';
        case 2:
          return 'Students';
        default:
          return 'Madrassa App';
      }
    }
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            decoration: const BoxDecoration(
              color: AppColors.primaryGreen,
            ),
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 16,
              left: 16,
              right: 16,
              bottom: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  backgroundImage: _currentUser?.photoUrl != null
                      ? NetworkImage(_currentUser!.photoUrl!)
                      : null,
                  child: _currentUser?.photoUrl == null
                      ? const Icon(
                          Icons.person,
                          size: 36,
                          color: AppColors.primaryGreen,
                        )
                      : null,
                ),
                const SizedBox(height: 10),
                Text(
                  _currentUser?.displayName ?? _currentUser?.email ?? 'User',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                if (_currentUser != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _currentUser!.role.displayName,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                if (_currentUser?.mosqueName != null &&
                    _currentUser!.mosqueName!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.mosque,
                          size: 14, color: Colors.white70),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _currentUser!.mosqueName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline,
                color: AppColors.primaryGreen),
            title: Text(
              'About',
              style: GoogleFonts.poppins(),
            ),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => Scaffold(
                    appBar: AppBar(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      title: const Text('About'),
                    ),
                    body: const HomePage(),
                  ),
                ),
              );
            },
          ),
          if (_currentUser?.isAdmin == true) ...[
            ListTile(
              leading: const Icon(Icons.admin_panel_settings, color: AppColors.primaryGreen),
              title: Text(
                'Central Dashboard',
                style: GoogleFonts.poppins(),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CentralDashboardScreen(),
                  ),
                ).then((value) {
                  if (value != null && value is int && mounted) {
                    setState(() => _selectedIndex = value);
                  }
                });
              },
            ),
          ] else ...[
            ListTile(
              leading: const Icon(Icons.dashboard, color: AppColors.primaryGreen),
              title: Text(
                'Dashboard',
                style: GoogleFonts.poppins(),
              ),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedIndex = 0;
                });
              },
            ),
          ],
          const Divider(),
          if (_currentUser?.isAdmin == true) ...[
            ListTile(
              leading: const Icon(Icons.mosque, color: AppColors.primaryGreen),
              title: Text('Mosques', style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedIndex = 1;
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.school, color: AppColors.primaryGreen),
              title: Text('Departments', style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedIndex = 2;
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.people, color: AppColors.primaryGreen),
              title: Text('Faculty', style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedIndex = 3;
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.person, color: AppColors.primaryGreen),
              title: Text('Students', style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedIndex = 4;
                });
              },
            ),
          ] else ...[
            ListTile(
              leading: const Icon(Icons.people, color: AppColors.primaryGreen),
              title: Text('Faculty', style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedIndex = 1;
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.person, color: AppColors.primaryGreen),
              title: Text('Students', style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedIndex = 2;
                });
              },
            ),
          ],
          if (_currentUser?.canManageUsers == true) ...[
            const Divider(),
            ListTile(
              leading: const Icon(Icons.people, color: AppColors.primaryGreen),
              title: Text('Users', style: GoogleFonts.poppins()),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const UsersListScreen(),
                  ),
                );
              },
            ),
          ],
          const Divider(),
          ListTile(
            leading: const Icon(Icons.settings, color: AppColors.textSecondary),
            title: Text('Settings', style: GoogleFonts.poppins()),
            onTap: () {
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.errorColor),
            title: Text(
              'Logout',
              style: GoogleFonts.poppins(color: AppColors.errorColor),
            ),
            onTap: () {
              Navigator.pop(context);
              _handleLogout();
            },
          ),
        ],
      ),
    );
  }
}
