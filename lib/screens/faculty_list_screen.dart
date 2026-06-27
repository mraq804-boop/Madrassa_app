import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../models/faculty.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import 'faculty_detail_screen.dart';
import 'add_faculty_screen.dart';

class FacultyListScreen extends StatefulWidget {
  final String? mosqueId;

  const FacultyListScreen({super.key, this.mosqueId});

  @override
  State<FacultyListScreen> createState() => _FacultyListScreenState();
}

class _FacultyListScreenState extends State<FacultyListScreen>
    with TickerProviderStateMixin {
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();
  List<Faculty> _faculty = [];
  bool _isLoading = true;
  bool _unlinkedMadrassa = false;
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadFaculty();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadFaculty() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    try {
      // Safety net: a madrassa user without a linked mosqueId would otherwise
      // see every faculty in the system (`getFaculty(null)` returns all).
      // Use the live user.mosqueId so an admin-just-assigned mosque reflects
      // immediately without needing the parent dashboard to refresh.
      final UserModel? user = await _authService.getCurrentUserModel();
      if (!mounted) return;
      final String? effectiveMosqueId = (user?.isMadrassa ?? false)
          ? (user!.mosqueId?.isNotEmpty ?? false ? user.mosqueId : null)
          : widget.mosqueId;
      final bool blocked = user != null &&
          user.isMadrassa &&
          (effectiveMosqueId == null || effectiveMosqueId.isEmpty);
      if (blocked) {
        setState(() {
          _faculty = [];
          _unlinkedMadrassa = true;
          _isLoading = false;
        });
        return;
      }

      final faculty =
          await _firebaseService.getFaculty(mosqueId: effectiveMosqueId);
      if (!mounted) return;
      setState(() {
        _faculty = faculty;
        _unlinkedMadrassa = false;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading faculty: $e'),
          backgroundColor: AppColors.errorColor,
        ),
      );
    }
  }

  // Sample data fallback
  List<Faculty> get _sampleFaculty => [
    Faculty(
      id: '1',
      name: 'Ustadh Ahmed Ali',
      fatherName: 'Muhammad Ali',
      idCardNumber: '35202-1234567-1',
      departments: const ['حفظ القرآن'],
      grade: 'Grade 5',
      type: 'teaching',
    ),
    Faculty(
      id: '2',
      name: 'Ustadha Fatima Khan',
      fatherName: 'Abdul Khan',
      idCardNumber: '35202-1234568-2',
      departments: const ['ناظرة القرآن'],
      grade: 'Grade 4',
      type: 'teaching',
    ),
    Faculty(
      id: '3',
      name: 'Hafiz Muhammad',
      fatherName: 'Ibrahim',
      idCardNumber: '35202-1234569-3',
      departments: const ['درس نظامی'],
      grade: 'Grade 6',
      type: 'teaching',
    ),
    Faculty(
      id: '4',
      name: 'Masjid Administrator',
      fatherName: 'Hassan',
      idCardNumber: '35202-1234570-4',
      departments: const ['Administration'],
      grade: 'Grade 3',
      type: 'non-teaching',
      responsibility: 'مسجد منتظم',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(20),
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: Colors.white,
              labelPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
              labelStyle: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
              unselectedLabelStyle: GoogleFonts.poppins(fontSize: 14),
              tabs: const [
                Tab(text: 'Teaching'),
                Tab(text: 'Non-Teaching'),
              ],
            ),
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _unlinkedMadrassa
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
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Ask an admin to assign your account to a madrassa. Until then, faculty from other madrassas are hidden for privacy.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : _faculty.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.people, size: 64, color: AppColors.textSecondary),
                        const SizedBox(height: 16),
                        Text(
                          'No faculty found',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _loadFaculty,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      // Header Section
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen,
                          borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(24),
                            bottomRight: Radius.circular(24),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.people,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Faculty Members',
                                        style: GoogleFonts.poppins(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${_faculty.length} ${_faculty.length == 1 ? 'member' : 'members'}',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // TabBarView
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: _loadFaculty,
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              _buildFacultyList(_faculty.where((f) => f.type == 'teaching').toList()),
                              _buildFacultyList(_faculty.where((f) => f.type == 'non-teaching').toList()),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
        floatingActionButton: _unlinkedMadrassa ? null : FloatingActionButton.extended(
          onPressed: () async {
            final initialType = _tabController.index == 0 ? 'teaching' : 'non-teaching';
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddFacultyScreen(
                  mosqueId: widget.mosqueId,
                  initialType: initialType,
                ),
              ),
            );
            if (result == true) {
              _loadFaculty();
            }
          },
          backgroundColor: AppColors.primaryGreen,
          icon: const Icon(Icons.add),
          label: Text(
            'Add Faculty',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
        ),
      );
  }

  Widget _buildFacultyList(List<Faculty> faculty) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: faculty.length,
      itemBuilder: (context, index) {
        return _buildFacultyCard(context, faculty[index]);
      },
    );
  }

  Widget _buildFacultyCard(BuildContext context, Faculty faculty) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => FacultyDetailScreen(faculty: faculty),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primaryGreen.withOpacity(0.1),
                child: Text(
                  faculty.name[0].toUpperCase(),
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      faculty.name,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      faculty.departmentsLabel,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (faculty.responsibility != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        faculty.responsibility!,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      faculty.grade,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.primaryGreen,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
