import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/screens/Register%20screen/Widgets/password_strength_checker.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/responsive.dart';
import 'coordinator_detail_card.dart';
import 'master_admin_components.dart';

class MasterCoordinatorsSection extends StatefulWidget {
  final VoidCallback onInviteCoordinator;
  final ValueChanged<Coordinator> onProcessPayout;

  const MasterCoordinatorsSection({
    super.key,
    required this.onInviteCoordinator,
    required this.onProcessPayout,
  });

  @override
  State<MasterCoordinatorsSection> createState() =>
      _MasterCoordinatorsSectionState();
}

class _MasterCoordinatorsSectionState extends State<MasterCoordinatorsSection> {
  String _statusFilter = 'All';
  String _searchQuery = '';
  int _lastSyncedRevision = -1;

  @override
  void initState() {
    super.initState();
    _syncCoordinators();
  }

  Future<void> _syncCoordinators() async {
    final changed = await PersistenceRepository().syncCoordinatorRecords();
    if (changed && mounted) {
      setState(() {});
    }
  }

  List<Coordinator> get _filteredCoordinators {
    return coordinators.where((c) {
      if (_statusFilter != 'All' && c.status != _statusFilter) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        return c.name.toLowerCase().contains(q) ||
            c.email.toLowerCase().contains(q) ||
            c.courseNames.any((course) => course.toLowerCase().contains(q));
      }
      return true;
    }).toList();
  }

  void _handleProcessPayout(Coordinator coordinator) {
    final index = coordinators.indexWhere((c) => c.id == coordinator.id);
    if (index == -1) return;

    final updated = Coordinator(
      id: coordinator.id,
      name: coordinator.name,
      email: coordinator.email,
      phone: coordinator.phone,
      avatar: coordinator.avatar,
      coursesCount: coordinator.coursesCount,
      studentsCount: coordinator.studentsCount,
      revenueFromCourses: coordinator.revenueFromCourses,
      status: coordinator.status,
      payoutStatus: 'Paid',
      salaryAmount: coordinator.salaryAmount,
      leavesTaken: coordinator.leavesTaken,
      leavesTotal: coordinator.leavesTotal,
      courseNames: coordinator.courseNames,
      joinedOn: coordinator.joinedOn,
    );

    setState(() {
      coordinators[index] = updated;
    });
    PersistenceRepository().upsertCoordinatorRecord(updated);
    widget.onProcessPayout(updated);
  }

  Future<void> _openProfileDialog(Coordinator coordinator) async {
    final updated = await showDialog<Coordinator>(
      context: context,
      builder: (ctx) => _CoordinatorProfileDialog(coordinator: coordinator),
    );
    if (updated == null || !mounted) return;

    final index = coordinators.indexWhere((c) => c.id == coordinator.id);
    if (index != -1) {
      setState(() {
        coordinators[index] = updated;
      });
      PersistenceRepository().upsertCoordinatorRecord(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Updated profile for ${updated.name}',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.emerald,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Future<void> _openEditPasswordDialog(Coordinator coordinator) async {
    final result = await showDialog<({bool ok, String message})>(
      context: context,
      builder: (_) => _EditCoordinatorPasswordDialog(coordinator: coordinator),
    );
    if (result == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result.message,
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: result.ok ? AppTheme.emerald : AppTheme.rose,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    RealtimeSyncService? realtime;
    try {
      realtime = context.watch<RealtimeSyncService?>();
    } catch (_) {}
    if (realtime != null && realtime.revision != _lastSyncedRevision) {
      _lastSyncedRevision = realtime.revision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncCoordinators();
      });
    }

    final filtered = _filteredCoordinators;
    final activeCount = coordinators.where((c) => c.status == 'Active').length;
    final leaveCount = coordinators.where((c) => c.status == 'On Leave').length;
    final paidCount =
        coordinators.where((c) => c.payoutStatus == 'Paid').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Coordinators',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.ink,
                    letterSpacing: -0.02,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${filtered.length} of ${coordinators.length} coordinators • Manage logins, payouts & leaves',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
            ElevatedButton.icon(
              onPressed: widget.onInviteCoordinator,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.navy,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
              label: const Text('Invite Coordinator'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        MasterKpiGrid(
          items: [
            (
              label: 'Total Team',
              value: '${coordinators.length}',
              delta: null,
              icon: Icons.groups_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
            (
              label: 'Active',
              value: '$activeCount',
              delta: 'On duty',
              icon: Icons.check_circle_rounded,
              color: AppTheme.emerald,
              positive: true,
            ),
            (
              label: 'On Leave',
              value: '$leaveCount',
              delta: leaveCount > 0 ? 'Away' : null,
              icon: Icons.beach_access_rounded,
              color: AppTheme.amberFg,
              positive: leaveCount == 0,
            ),
            (
              label: 'Payroll Paid',
              value: '$paidCount/${coordinators.length}',
              delta: paidCount == coordinators.length ? 'Clear' : 'Pending',
              icon: Icons.payments_rounded,
              color: AppTheme.violet,
              positive: paidCount == coordinators.length,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.ink.withAlpha(9)),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              MasterFilterChipStrip(
                options: const ['All', 'Active', 'On Leave', 'Suspended'],
                selected: _statusFilter,
                onSelected: (label) => setState(() => _statusFilter = label),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search name, email, or course...',
                    hintStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppTheme.muted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: AppTheme.muted,
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    filled: true,
                    fillColor: AppTheme.creamDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (filtered.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.ink.withAlpha(9)),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.people_outline_rounded,
                  size: 36,
                  color: AppTheme.muted,
                ),
                const SizedBox(height: 10),
                Text(
                  'No coordinators match the current filter',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Try adjusting the status filter or search query.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          )
        else
          for (final coordinator in filtered)
            CoordinatorDetailCard(
              coordinator: coordinator,
              onProcessPayout: () => _handleProcessPayout(coordinator),
              onViewProfile: () => _openProfileDialog(coordinator),
              onEditPassword: () => _openEditPasswordDialog(coordinator),
            ),
      ],
    );
  }
}

class _CoordinatorProfileDialog extends StatefulWidget {
  final Coordinator coordinator;

  const _CoordinatorProfileDialog({required this.coordinator});

  @override
  State<_CoordinatorProfileDialog> createState() =>
      _CoordinatorProfileDialogState();
}

class _CoordinatorProfileDialogState extends State<_CoordinatorProfileDialog> {
  late String _status;
  late int _leavesTaken;

  @override
  void initState() {
    super.initState();
    _status = widget.coordinator.status;
    _leavesTaken = widget.coordinator.leavesTaken;
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.muted),
          const SizedBox(width: 10),
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: AppTheme.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: AppTheme.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.coordinator;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppBreakpoints.formMax),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      c.name,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppTheme.muted),
                  ),
                ],
              ),
              Text(
                'Joined ${c.joinedOn}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 16),
              _infoRow(Icons.email_outlined, 'Email', c.email),
              _infoRow(Icons.phone_outlined, 'Phone', c.phone),
              _infoRow(
                Icons.account_balance_wallet_outlined,
                'Salary',
                '${formatINR(c.salaryAmount)} (${c.payoutStatus})',
              ),
              _infoRow(
                Icons.menu_book_outlined,
                'Courses',
                c.courseNames.join(', '),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Status'),
                items: ['Active', 'On Leave', 'Suspended']
                    .map(
                      (s) => DropdownMenuItem(value: s, child: Text(s)),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _status = val);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Leaves Used: $_leavesTaken / ${c.leavesTotal}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _leavesTaken > 0
                        ? () => setState(() => _leavesTaken--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  IconButton(
                    onPressed: _leavesTaken < c.leavesTotal
                        ? () => setState(() => _leavesTaken++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final res =
                            await showDialog<({bool ok, String message})>(
                          context: context,
                          builder: (_) =>
                              _EditCoordinatorPasswordDialog(coordinator: c),
                        );
                        if (res == null || !context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                res.message,
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              backgroundColor:
                                  res.ok ? AppTheme.emerald : AppTheme.rose,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                      },
                      icon: const Icon(Icons.lock_reset_rounded, size: 16),
                      label: const Text('Edit Password'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(
                          context,
                          Coordinator(
                            id: c.id,
                            name: c.name,
                            email: c.email,
                            phone: c.phone,
                            avatar: c.avatar,
                            coursesCount: c.coursesCount,
                            studentsCount: c.studentsCount,
                            revenueFromCourses: c.revenueFromCourses,
                            status: _status,
                            payoutStatus: c.payoutStatus,
                            salaryAmount: c.salaryAmount,
                            leavesTaken: _leavesTaken,
                            leavesTotal: c.leavesTotal,
                            courseNames: c.courseNames,
                            joinedOn: c.joinedOn,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.navy,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Save Changes'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditCoordinatorPasswordDialog extends StatefulWidget {
  final Coordinator coordinator;

  const _EditCoordinatorPasswordDialog({required this.coordinator});

  @override
  State<_EditCoordinatorPasswordDialog> createState() =>
      _EditCoordinatorPasswordDialogState();
}

class _EditCoordinatorPasswordDialogState
    extends State<_EditCoordinatorPasswordDialog> {
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _passwordCtrl.text;
    final confirm = _confirmCtrl.text;
    if (!PasswordStrengthChecker.isStrong(password)) {
      setState(
        () => _error = 'Password must meet all strength requirements below.',
      );
      return;
    }
    if (password != confirm) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final res = await PersistenceRepository().updateCoordinatorPassword(
      email: widget.coordinator.email,
      fullName: widget.coordinator.name,
      newPassword: password,
    );
    if (!mounted) return;
    if (!res.ok) {
      setState(() {
        _saving = false;
        _error = res.message;
      });
      return;
    }
    Navigator.of(context).pop((ok: true, message: res.message));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.coordinator;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppBreakpoints.formMax),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.violetBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.lock_reset_rounded,
                      color: AppTheme.violetFg,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Edit Coordinator Password',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.ink,
                          ),
                        ),
                        Text(
                          '${c.name} · ${c.email}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppTheme.muted),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordCtrl,
                obscureText: _obscureNew,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'New Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _obscureNew = !_obscureNew),
                    icon: Icon(
                      _obscureNew
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _confirmCtrl,
                obscureText: _obscureConfirm,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Confirm Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              PasswordStrengthChecker(password: _passwordCtrl.text),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.rose,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton.icon(
                    onPressed: _saving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.navy,
                      foregroundColor: Colors.white,
                    ),
                    icon: _saving
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 16),
                    label: Text(_saving ? 'Updating...' : 'Update Password'),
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
