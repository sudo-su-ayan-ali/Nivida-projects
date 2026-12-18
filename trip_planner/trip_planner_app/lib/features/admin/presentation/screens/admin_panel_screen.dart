import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../predictions/presentation/controllers/prediction_wallet_controller.dart';
import '../controllers/admin_controller.dart';

class AdminPanelScreen extends ConsumerStatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  ConsumerState<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends ConsumerState<AdminPanelScreen> {
  int _selectedSection = 0;
  String _userSearch = '';
  String _businessFilter = 'all';

  static const _sections = [
    (label: 'Overview', icon: Icons.dashboard_rounded),
    (label: 'Users & Roles', icon: Icons.people_alt_rounded),
    (label: 'Businesses & KYC', icon: Icons.storefront_rounded),
    (label: 'Destinations CMS', icon: Icons.public_rounded),
    (label: 'Content Moderation', icon: Icons.verified_outlined),
    (label: 'Bookings & Disputes', icon: Icons.receipt_long_rounded),
    (label: 'Crowd Reports', icon: Icons.groups_rounded),
    (label: 'Wallet, UPI & Polls', icon: Icons.account_balance_wallet_rounded),
    (label: 'Official Notices', icon: Icons.campaign_rounded),
    (label: 'Audit & Health', icon: Icons.security_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final isOperator = user != null &&
        (user.role == 'platform_admin' || user.role == 'content_moderator');

    if (!isOperator) {
      return Scaffold(
        backgroundColor: AppColors.templeStoneSurface,
        appBar: AppBar(title: const Text('Bharat Yatra Admin Portal')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              margin: const EdgeInsets.all(24),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.admin_panel_settings_outlined,
                        size: 56, color: AppColors.saffronPrimary),
                    const SizedBox(height: 12),
                    const Text(
                      'Operator Access Required',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      user == null
                          ? 'Please sign in with a platform_admin or content_moderator account.'
                          : 'Signed in as ${user.email ?? user.id} (role: ${user.role}). Only platform_admin or content_moderator roles can access this panel.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.subtleGrey),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton(
                          onPressed: () => context.go('/home'),
                          child: const Text('Back to App'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () async {
                            await ref
                                .read(authControllerProvider.notifier)
                                .signOut();
                            if (context.mounted) context.go('/auth/login');
                          },
                          child: const Text('Switch Account'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final adminState = ref.watch(adminControllerProvider);
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: AppColors.templeStoneSurface,
      appBar: isWide
          ? null
          : AppBar(
              title: Text(_sections[_selectedSection].label),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () =>
                      ref.read(adminControllerProvider.notifier).loadAll(),
                ),
              ],
            ),
      drawer: isWide ? null : Drawer(child: _buildSidebar(user.role)),
      body: Row(
        children: [
          if (isWide) SizedBox(width: 250, child: _buildSidebar(user.role)),
          Expanded(
            child: Column(
              children: [
                if (isWide) _buildTopBar(adminState, user.email ?? '', user.role),
                if (adminState.errorMessage != null)
                  MaterialBanner(
                    backgroundColor: AppColors.errorRed.withAlpha(24),
                    content: Text(
                      adminState.errorMessage!,
                      style: const TextStyle(color: AppColors.errorRed),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => ref
                            .read(adminControllerProvider.notifier)
                            .loadAll(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                Expanded(
                  child: adminState.isLoading && adminState.users.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : _buildSectionBody(adminState, user.role),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(String role) {
    return Container(
      color: const Color(0xFF1E293B),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
              child: Row(
                children: [
                  const Icon(Icons.temple_hindu_rounded,
                      color: AppColors.saffronPrimary, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Bharat Yatra',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Admin • $role',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12),
            Expanded(
              child: ListView.builder(
                itemCount: _sections.length,
                itemBuilder: (context, i) {
                  final sec = _sections[i];
                  final selected = _selectedSection == i;
                  return ListTile(
                    selected: selected,
                    selectedTileColor: AppColors.saffronPrimary.withAlpha(45),
                    leading: Icon(
                      sec.icon,
                      size: 20,
                      color: selected
                          ? AppColors.saffronPrimary
                          : Colors.white70,
                    ),
                    title: Text(
                      sec.label,
                      style: TextStyle(
                        color: selected ? Colors.white : Colors.white70,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 13.5,
                      ),
                    ),
                    onTap: () {
                      setState(() => _selectedSection = i);
                      if (!MediaQuery.of(context).size.width.isNaN &&
                          MediaQuery.of(context).size.width < 900) {
                        Navigator.of(context).maybePop();
                      }
                    },
                  );
                },
              ),
            ),
            const Divider(color: Colors.white12),
            ListTile(
              leading: const Icon(Icons.phone_android_rounded,
                  color: Colors.white70, size: 20),
              title: const Text('Back to App',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              onTap: () => context.go('/home'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(AdminState state, String email, String role) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: AppColors.pureWhite,
        border: Border(bottom: BorderSide(color: AppColors.stoneBorder)),
      ),
      child: Row(
        children: [
          Text(
            _sections[_selectedSection].label,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.darkSlate,
            ),
          ),
          const Spacer(),
          Text(
            '$email ($role)',
            style: const TextStyle(fontSize: 12.5, color: AppColors.subtleGrey),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: state.isLoading
                ? null
                : () => ref.read(adminControllerProvider.notifier).loadAll(),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionBody(AdminState state, String currentRole) {
    switch (_selectedSection) {
      case 0:
        return _buildOverview(state);
      case 1:
        return _buildUsers(state, currentRole);
      case 2:
        return _buildBusinesses(state);
      case 3:
        return _buildDestinations(state);
      case 4:
        return _buildStoriesModeration(state);
      case 5:
        return _buildBookingsAndDisputes(state);
      case 6:
        return _buildCrowdReports(state);
      case 7:
        return _buildWalletAndPolls(state, currentRole);
      case 8:
        return _buildOfficialNotices(state);
      default:
        return _buildAuditAndHealth(state);
    }
  }

  Widget _buildOverview(AdminState state) {
    final s = state.summary;
    final kpis = [
      ('Total Users', '${s.totalUsers}', Icons.people_rounded, AppColors.saffronPrimary),
      ('Businesses', '${s.totalBusinesses}', Icons.storefront_rounded, AppColors.peacockTeal),
      ('Pending KYC', '${s.pendingBusinesses}', Icons.pending_actions_rounded, AppColors.errorRed),
      ('Destinations', '${s.totalDestinations}', Icons.public_rounded, AppColors.satvikGreen),
      ('Attractions', '${s.totalAttractions}', Icons.temple_hindu_rounded, AppColors.marigoldSecondary),
      ('Stories & Reels', '${s.totalStories}', Icons.auto_awesome_rounded, AppColors.saffronPrimary),
      ('Total Bookings', '${s.totalBookings}', Icons.book_online_rounded, AppColors.peacockTeal),
      ('Open Disputes', '${s.openDisputes}', Icons.gavel_rounded, AppColors.errorRed),
      ('Pending Withdrawals', '${s.pendingWithdrawals}', Icons.payments_outlined, AppColors.saffronPrimary),
      ('UPI Top-Ups', '₹${s.upiTopupsInr.toStringAsFixed(0)}', Icons.qr_code_2_rounded, AppColors.satvikGreen),
      ('Active Polls', '${s.activePredictions}', Icons.poll_rounded, AppColors.peacockTeal),
      ('Active Notices', '${s.activeNotices}', Icons.campaign_rounded, AppColors.marigoldSecondary),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: kpis
                .map(
                  (k) => SizedBox(
                    width: 210,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(k.$3, color: k.$4, size: 22),
                            const SizedBox(height: 10),
                            Text(
                              k.$2,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppColors.darkSlate,
                              ),
                            ),
                            Text(
                              k.$1,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.subtleGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 24),
          const Text(
            'System Health Snapshot',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...state.healthChecks.map(
            (h) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  h.healthy ? Icons.check_circle_rounded : Icons.error_rounded,
                  color: h.healthy ? AppColors.satvikGreen : AppColors.errorRed,
                ),
                title: Text(h.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(h.detail),
                trailing: Text('${h.latencyMs} ms'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsers(AdminState state, String currentRole) {
    final q = _userSearch.trim().toLowerCase();
    final filtered = state.users.where((u) {
      if (q.isEmpty) return true;
      return u.email.toLowerCase().contains(q) ||
          (u.username?.toLowerCase().contains(q) ?? false) ||
          (u.fullName?.toLowerCase().contains(q) ?? false);
    }).toList();

    const roles = [
      'traveller',
      'pilgrim',
      'business_owner',
      'content_moderator',
      'platform_admin',
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (v) => setState(() => _userSearch = v),
            decoration: const InputDecoration(
              hintText: 'Search users by email, @username, or name...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final u = filtered[i];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.saffronPrimary.withAlpha(26),
                    child: Text(
                      (u.fullName?.isNotEmpty == true
                              ? u.fullName![0]
                              : (u.email.isNotEmpty ? u.email[0] : 'Y'))
                          .toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.saffronPrimary,
                      ),
                    ),
                  ),
                  title: Text(
                    u.fullName?.isNotEmpty == true ? u.fullName! : u.email,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${u.email}${u.username?.isNotEmpty == true ? " • @${u.username}" : ""} • ${u.homeCity ?? "India"}',
                  ),
                  trailing: currentRole == 'platform_admin'
                      ? DropdownButton<String>(
                          value: roles.contains(u.role) ? u.role : 'traveller',
                          items: roles
                              .map((r) => DropdownMenuItem(
                                    value: r,
                                    child: Text(r, style: const TextStyle(fontSize: 12.5)),
                                  ))
                              .toList(),
                          onChanged: (newRole) async {
                            if (newRole != null && newRole != u.role) {
                              await ref
                                  .read(adminControllerProvider.notifier)
                                  .updateUserRole(u.id, newRole);
                            }
                          },
                        )
                      : Chip(label: Text(u.role)),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBusinesses(AdminState state) {
    final list = state.businesses.where((b) {
      if (_businessFilter == 'pending') return !b.isVerified;
      if (_businessFilter == 'verified') return b.isVerified;
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              for (final f in const ['all', 'pending', 'verified'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f.toUpperCase()),
                    selected: _businessFilter == f,
                    onSelected: (_) => setState(() => _businessFilter = f),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('No businesses match this filter.'))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final b = list[i];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          b.isVerified
                              ? Icons.verified_rounded
                              : Icons.hourglass_top_rounded,
                          color: b.isVerified
                              ? AppColors.satvikGreen
                              : AppColors.saffronPrimary,
                        ),
                        title: Text(b.name,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            '${b.category} • ${b.city}, ${b.state} • ${b.verificationStatus}'),
                        trailing: Wrap(
                          spacing: 8,
                          children: [
                            if (!b.isVerified)
                              ElevatedButton(
                                onPressed: () => ref
                                    .read(adminControllerProvider.notifier)
                                    .verifyBusiness(b.id, true,
                                        notes: 'Approved via Admin Panel'),
                                child: const Text('Verify'),
                              ),
                            if (b.isVerified)
                              OutlinedButton(
                                onPressed: () => ref
                                    .read(adminControllerProvider.notifier)
                                    .verifyBusiness(b.id, false,
                                        notes: 'Revoked via Admin Panel'),
                                child: const Text('Revoke'),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDestinations(AdminState state) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDestinationDialog,
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Add Destination'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.destinations.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final d = state.destinations[i];
          return Card(
            child: ListTile(
              leading: const Icon(Icons.temple_hindu_rounded,
                  color: AppColors.saffronPrimary),
              title: Text(d.nameEn,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${d.state} • Circuit: ${d.circuit}'),
              trailing: Chip(
                label: Text(d.isActive ? 'Active' : 'Inactive'),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showAddDestinationDialog() async {
    final nameCtrl = TextEditingController();
    final stateCtrl = TextEditingController();
    final circuitCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Pan-India Destination'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Destination Name')),
              const SizedBox(height: 8),
              TextField(
                  controller: stateCtrl,
                  decoration: const InputDecoration(labelText: 'State / UT')),
              const SizedBox(height: 8),
              TextField(
                  controller: circuitCtrl,
                  decoration: const InputDecoration(labelText: 'Tourism Circuit')),
              const SizedBox(height: 8),
              TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Overview')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              await ref.read(adminControllerProvider.notifier).createDestination(
                    nameEn: nameCtrl.text,
                    stateName: stateCtrl.text,
                    circuit: circuitCtrl.text,
                    descriptionEn: descCtrl.text,
                  );
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Widget _buildStoriesModeration(AdminState state) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: state.stories.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final s = state.stories[i];
        return Card(
          child: ListTile(
            title: Text(s.title,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
                'By ${s.authorName} • ${s.targetDestination} • ${s.mediaType.toUpperCase()} • ${s.likesCount} likes'),
            trailing: Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => ref
                      .read(adminControllerProvider.notifier)
                      .moderateStory(s.id, s.isVerified ? 'unverify' : 'verify'),
                  child: Text(s.isVerified ? 'Unverify' : 'Verify'),
                ),
                TextButton(
                  onPressed: () => ref
                      .read(adminControllerProvider.notifier)
                      .moderateStory(s.id, 'delete'),
                  child: const Text('Delete',
                      style: TextStyle(color: AppColors.errorRed)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBookingsAndDisputes(AdminState state) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Disputes',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (state.disputes.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No active disputes.'),
            ),
          )
        else
          ...state.disputes.map(
            (d) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('${d.reason} (${d.status})',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(d.description),
                trailing: d.status == 'resolved'
                    ? const Chip(label: Text('Resolved'))
                    : ElevatedButton(
                        onPressed: () => ref
                            .read(adminControllerProvider.notifier)
                            .resolveDispute(
                                d.id, 'resolved', 'Resolved by platform operator'),
                        child: const Text('Resolve'),
                      ),
              ),
            ),
          ),
        const SizedBox(height: 18),
        const Text('Recent Bookings',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...state.bookings.map(
          (b) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${b.serviceName} • ${b.businessName}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle:
                  Text('₹${b.totalAmount.toStringAsFixed(0)} • ${b.status} • ${b.paymentStatus}'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCrowdReports(AdminState state) {
    if (state.crowdReports.isEmpty) {
      return const Center(child: Text('No crowd reports submitted yet.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: state.crowdReports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final r = state.crowdReports[i];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.groups_rounded,
                color: AppColors.saffronPrimary),
            title: Text('${r.attractionName} — ${r.crowdLevel.toUpperCase()}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
                'Wait: ${r.waitMinutes ?? 0} mins${r.notes != null ? " • ${r.notes}" : ""}'),
            trailing: Chip(
              label: Text(r.isVerified ? 'Verified' : 'Unverified'),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWalletAndPolls(AdminState state, String currentRole) {
    final walletState = ref.watch(predictionWalletProvider);
    final walletNotifier = ref.read(predictionWalletProvider.notifier);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Withdrawal Requests',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (state.withdrawals.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No withdrawal requests.'),
            ),
          )
        else
          ...state.withdrawals.map(
            (w) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('₹${w.amountInr.toStringAsFixed(0)} via ${w.method}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('User: ${w.userId} • Status: ${w.status}'),
                trailing: (w.status == 'pending' && currentRole == 'platform_admin')
                    ? Wrap(
                        spacing: 8,
                        children: [
                          ElevatedButton(
                            onPressed: () => ref
                                .read(adminControllerProvider.notifier)
                                .processWithdrawal(w.id, 'paid'),
                            child: const Text('Mark Paid'),
                          ),
                          OutlinedButton(
                            onPressed: () => ref
                                .read(adminControllerProvider.notifier)
                                .processWithdrawal(w.id, 'rejected'),
                            child: const Text('Reject'),
                          ),
                        ],
                      )
                    : Chip(label: Text(w.status)),
              ),
            ),
          ),
        const SizedBox(height: 18),
        const Text('UPI Top-Ups (1 pt = ₹1)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...state.upiTopups.map(
          (t) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.qr_code_2_rounded,
                  color: AppColors.satvikGreen),
              title: Text(
                  '₹${t.amountInr.toStringAsFixed(0)} → +${t.pointsCredited} pts',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${t.upiVpa} • Ref: ${t.upiTxnRef}'),
              trailing: Chip(label: Text(t.status)),
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text('Prediction Polls Settlement',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...walletState.predictions.map(
          (p) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.question,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: p.options
                        .map(
                          (o) => OutlinedButton(
                            onPressed: () {
                              walletNotifier.declareResult(p.id, o.id,
                                  rankIfWon: 1);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Declared Option ${o.label} as winner!'),
                                ),
                              );
                            },
                            child: Text('Declare Winner: ${o.label}'),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOfficialNotices(AdminState state) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showPublishNoticeDialog,
        icon: const Icon(Icons.campaign_rounded),
        label: const Text('Publish Notice'),
      ),
      body: state.notices.isEmpty
          ? const Center(child: Text('No official notices published yet.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.notices.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final n = state.notices[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.verified_user_rounded,
                        color: AppColors.satvikGreen),
                    title: Text('${n.title} (${n.destinationName})',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${n.body}\nSource: ${n.sourceName}'),
                    isThreeLine: true,
                    trailing: Chip(label: Text(n.severity.toUpperCase())),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _showPublishNoticeDialog() async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final destCtrl = TextEditingController(text: 'Ambaji');
    final sourceCtrl = TextEditingController(text: 'Shree Arasuri Ambaji Devasthan Trust');
    final urlCtrl = TextEditingController();
    var severity = 'advisory';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Publish Official Temple / Travel Notice'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Notice Title')),
                const SizedBox(height: 8),
                TextField(
                    controller: destCtrl,
                    decoration: const InputDecoration(labelText: 'Destination')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: severity,
                  decoration: const InputDecoration(labelText: 'Severity'),
                  items: const [
                    DropdownMenuItem(value: 'info', child: Text('Info')),
                    DropdownMenuItem(value: 'advisory', child: Text('Advisory')),
                    DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => severity = v);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                    controller: sourceCtrl,
                    decoration: const InputDecoration(labelText: 'Official Source Name')),
                const SizedBox(height: 8),
                TextField(
                    controller: urlCtrl,
                    decoration: const InputDecoration(labelText: 'Official URL (optional)')),
                const SizedBox(height: 8),
                TextField(
                    controller: bodyCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Notice Body')),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty ||
                    bodyCtrl.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(ctx);
                await ref.read(adminControllerProvider.notifier).publishNotice(
                      title: titleCtrl.text,
                      body: bodyCtrl.text,
                      destination: destCtrl.text,
                      severity: severity,
                      sourceName: sourceCtrl.text,
                      sourceUrl: urlCtrl.text,
                    );
              },
              child: const Text('Publish'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuditAndHealth(AdminState state) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Integration & System Health',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...state.healthChecks.map(
          (h) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(
                h.healthy ? Icons.check_circle_rounded : Icons.error_rounded,
                color: h.healthy ? AppColors.satvikGreen : AppColors.errorRed,
              ),
              title: Text(h.name,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(h.detail),
              trailing: Text('${h.latencyMs} ms'),
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text('Immutable Operator Audit Trail',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (state.auditLogs.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No operator actions recorded yet.'),
            ),
          )
        else
          ...state.auditLogs.map(
            (a) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.history_edu_rounded,
                    color: AppColors.peacockTeal),
                title: Text('${a.action} → ${a.targetTable} (${a.targetId})',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13)),
                subtitle: Text('By ${a.actorEmail} • ${a.details}'),
              ),
            ),
          ),
      ],
    );
  }
}
