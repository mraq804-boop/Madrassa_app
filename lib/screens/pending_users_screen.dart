import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/mosque.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import '../utils/app_colors.dart';

/// Admin-only screen listing madrassa users whose accounts aren't linked to a
/// mosque yet. Each row exposes an "Assign mosque" action.
class PendingUsersScreen extends StatefulWidget {
  const PendingUsersScreen({super.key});

  @override
  State<PendingUsersScreen> createState() => _PendingUsersScreenState();
}

class _PendingUsersScreenState extends State<PendingUsersScreen> {
  final _auth = AuthService();
  final _service = FirebaseService();
  List<UserModel> _pending = const [];
  List<Mosque> _mosques = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Safe initial-letter generator. Returns '?' when the user has neither a
  /// displayName nor an email, instead of crashing with
  /// `Bad state: No element` from `.characters.first` on an empty iterable.
  String _initialFor(UserModel u) {
    final name = (u.displayName?.trim().isNotEmpty == true)
        ? u.displayName!.trim()
        : u.email.trim();
    if (name.isEmpty) return '?';
    return name.characters.first.toUpperCase();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final users = await _auth.getAllUsers(roleFilter: UserRole.madrassa);
    final pending = users
        .where((u) => (u.mosqueId == null || u.mosqueId!.isEmpty) && u.isActive)
        .toList();
    final mosques = await _service.getMosques();
    if (!mounted) return;
    setState(() {
      _pending = pending;
      _mosques = mosques;
      _loading = false;
    });
  }

  Future<void> _assign(UserModel user) async {
    if (_mosques.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No mosques to assign. Create one first.')),
      );
      return;
    }
    String? selectedId;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Assign ${user.displayName ?? user.email}'),
        content: StatefulBuilder(
          builder: (ctx, setLocal) => DropdownButtonFormField<String>(
            value: selectedId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Madrassa',
              border: OutlineInputBorder(),
            ),
            items: _mosques
                .map((m) =>
                    DropdownMenuItem(value: m.id, child: Text(m.name)))
                .toList(),
            onChanged: (v) => setLocal(() => selectedId = v),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Assign'),
          ),
        ],
      ),
    );
    if (confirmed != true || selectedId == null) return;
    final mosque = _mosques.firstWhere((m) => m.id == selectedId);
    await _auth.updateUserInfo(user.copyWith(
      mosqueId: mosque.id,
      mosqueName: mosque.name,
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Assigned ${user.email} to ${mosque.name}')),
    );
    _load();
  }

  Future<void> _deactivate(UserModel user) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Deactivate this user?'),
        content: Text(
            'The account "${user.email}" will be marked inactive and removed from this list. Reactivating requires Firebase Console.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _auth.deleteUser(user.id);
    if (!mounted) return;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.yMMMd().add_jm();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        title: const Text('Pending Approvals'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _pending.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 160),
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                const Icon(Icons.check_circle_outline,
                                    size: 64, color: AppColors.textSecondary),
                                const SizedBox(height: 12),
                                Text(
                                  'No pending users',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Every madrassa user has been assigned a mosque.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      itemCount: _pending.length,
                      itemBuilder: (ctx, i) {
                        final u = _pending[i];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  AppColors.primaryGreen.withOpacity(0.12),
                              child: Text(
                                _initialFor(u),
                                style: const TextStyle(
                                  color: AppColors.primaryGreen,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            title: Text(
                              (u.displayName?.trim().isNotEmpty ?? false)
                                  ? u.displayName!
                                  : '(no name)',
                            ),
                            subtitle: Text(
                              '${u.email}\nSigned up ${df.format(u.createdAt)}',
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Deactivate',
                                  icon: const Icon(Icons.block,
                                      color: Colors.redAccent),
                                  onPressed: () => _deactivate(u),
                                ),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primaryGreen,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.link, size: 18),
                                  label: const Text('Assign Mosque'),
                                  onPressed: () => _assign(u),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
