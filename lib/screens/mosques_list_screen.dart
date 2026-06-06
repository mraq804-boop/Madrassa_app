import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_colors.dart';
import '../models/mosque.dart';
import '../models/department.dart';
import '../services/firebase_service.dart';
import 'mosque_detail_screen.dart';
import 'add_mosque_screen.dart';

class MosquesListScreen extends StatefulWidget {
  final Department? filterDepartment;

  const MosquesListScreen({super.key, this.filterDepartment});

  @override
  State<MosquesListScreen> createState() => _MosquesListScreenState();
}

class _MosquesListScreenState extends State<MosquesListScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  List<Mosque> _mosques = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMosques();
  }

  Future<void> _loadMosques() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final all = await _firebaseService.getMosques();
      final filterName = widget.filterDepartment?.name;
      final filtered = filterName == null
          ? all
          : all.where((m) => m.departments.contains(filterName)).toList();
      setState(() {
        _mosques = filtered;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading mosques: $e'),
            backgroundColor: AppColors.errorColor,
          ),
        );
      }
    }
  }

  // Fallback sample data if Firebase is not configured
  List<Mosque> get _sampleMosques => [
        Mosque(
          id: '1',
          name: 'مسجد عثمان غنی',
          established: '1990',
          address: 'شاہ عنایت کالونی قصور',
          area: 'قصور',
          foundingMembers: ['Member 1', 'Member 2'],
          departments: ['ناظرة القرآن', 'حفظ القرآن', 'درس نظامی'],
        ),
        Mosque(
          id: '2',
          name: 'مسجد رحمان',
          established: '1995',
          address: 'قصور',
          area: 'قصور',
          foundingMembers: ['Member 1'],
          departments: ['ناظرة القرآن', 'حفظ القرآن'],
        ),
        Mosque(
          id: '3',
          name: 'مسجد ابو بکر',
          established: '2000',
          address: 'قصور',
          area: 'قصور',
          foundingMembers: ['Member 1'],
          departments: ['ناظرة القرآن', 'ترجمه و تفسیر کلاس'],
        ),
        Mosque(
          id: '4',
          name: 'مسجد عائشہ',
          established: '2005',
          address: 'قصور',
          area: 'قصور',
          foundingMembers: ['Member 1'],
          departments: ['ناظرة القرآن', 'حفظ القرآن', 'ڈپلومہ کورسز'],
        ),
        Mosque(
          id: '5',
          name: 'مسجد المنیر',
          established: '2010',
          address: 'قصور',
          area: 'قصور',
          foundingMembers: ['Member 1'],
          departments: ['ناظرة القرآن', 'درس نظامی'],
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _mosques.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.mosque,
                          size: 64, color: AppColors.textSecondary),
                      const SizedBox(height: 16),
                      Text(
                        widget.filterDepartment != null
                            ? 'No mosques offer ${widget.filterDepartment!.nameEn}'
                            : 'No mosques found',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _loadMosques,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadMosques,
                  child: Column(
                    children: [
                      // Header Section
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 3, 20, 20),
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
                                    Icons.mosque,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Mosques & Madrassas',
                                        style: GoogleFonts.poppins(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        widget.filterDepartment != null
                                            ? '${_mosques.length} in ${widget.filterDepartment!.nameEn}'
                                            : '${_mosques.length} ${_mosques.length == 1 ? 'mosque' : 'mosques'} registered',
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
                      // Mosques List
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _mosques.length,
                          itemBuilder: (context, index) {
                            return _buildMosqueCard(context, _mosques[index]);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddMosqueScreen(),
            ),
          );
          if (result == true) {
            _loadMosques();
          }
        },
        backgroundColor: AppColors.primaryGreen,
        icon: const Icon(Icons.add),
        label: Text(
          'Add Mosque',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildMosqueCard(BuildContext context, Mosque mosque) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MosqueDetailScreen(mosque: mosque),
            ),
          );
          if (result == true) {
            _loadMosques();
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.mosque,
                      color: AppColors.primaryGreen,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mosque.name,
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          mosque.address,
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: mosque.departments.take(3).map((dept) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      dept,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppColors.primaryGreen,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
