import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/admin_controller.dart';
import '../utils/csv_exporter.dart';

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
    (label: 'Analytics & CSV', icon: Icons.analytics_rounded),
    (label: 'Attractions & Aarti', icon: Icons.temple_hindu_rounded),
    (label: 'Sponsored Ads', icon: Icons.ads_click_rounded),
    (label: 'Support Queue', icon: Icons.support_agent_rounded),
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
                          onPressed: () =>
                              GoRouter.maybeOf(context)?.go('/home'),
                          child: const Text('Back to App'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () async {
                            await ref
                                .read(authControllerProvider.notifier)
                                .signOut();
                            if (context.mounted) {
                              GoRouter.maybeOf(context)?.go('/auth/login');
                            }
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
    return Material(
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
              onTap: () => GoRouter.maybeOf(context)?.go('/home'),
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
      case 9:
        return _buildAuditAndHealth(state);
      case 10:
        return _buildAnalyticsAndCsv(state);
      case 11:
        return _buildAttractionsCms(state);
      case 12:
        return _buildSponsoredAds(state);
      default:
        return _buildSupportQueue(state);
    }
  }

  Widget _buildOverview(AdminState state) {
    final s = state.summary;
    final kpis = [
      ('Total Users', '${s.totalUsers}', Icons.people_rounded, AppColors.saffronPrimary, 1),
      ('Businesses', '${s.totalBusinesses}', Icons.storefront_rounded, AppColors.peacockTeal, 2),
      ('Pending KYC', '${s.pendingBusinesses}', Icons.pending_actions_rounded, AppColors.errorRed, 2),
      ('Destinations', '${s.totalDestinations}', Icons.public_rounded, AppColors.satvikGreen, 3),
      ('Attractions', '${s.totalAttractions}', Icons.temple_hindu_rounded, AppColors.marigoldSecondary, 3),
      ('Stories & Reels', '${s.totalStories}', Icons.auto_awesome_rounded, AppColors.saffronPrimary, 4),
      ('Total Bookings', '${s.totalBookings}', Icons.book_online_rounded, AppColors.peacockTeal, 5),
      ('Open Disputes', '${s.openDisputes}', Icons.gavel_rounded, AppColors.errorRed, 5),
      ('Pending Withdrawals', '${s.pendingWithdrawals}', Icons.payments_outlined, AppColors.saffronPrimary, 7),
      ('UPI Top-Ups', '₹${s.upiTopupsInr.toStringAsFixed(0)}', Icons.qr_code_2_rounded, AppColors.satvikGreen, 7),
      ('Active Polls', '${s.activePredictions}', Icons.poll_rounded, AppColors.peacockTeal, 7),
      ('Active Notices', '${s.activeNotices}', Icons.campaign_rounded, AppColors.marigoldSecondary, 8),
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
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => _selectedSection = k.$5),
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
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _userSearch = v),
                  decoration: const InputDecoration(
                    hintText: 'Search users by email, @username, or name...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => _exportCsv(
                  'Users',
                  ['ID', 'Email', 'Username', 'Full Name', 'Role', 'Home City'],
                  filtered
                      .map((u) => [
                            u.id,
                            u.email,
                            u.username ?? '',
                            u.fullName ?? '',
                            u.role,
                            u.homeCity ?? '',
                          ])
                      .toList(),
                ),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Export CSV'),
              ),
            ],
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
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final f in const ['all', 'pending', 'verified'])
                ChoiceChip(
                  label: Text(f.toUpperCase()),
                  selected: _businessFilter == f,
                  onSelected: (_) => setState(() => _businessFilter = f),
                ),
              const SizedBox(width: 8),
              if (state.businesses.any((b) => !b.isVerified))
                ElevatedButton.icon(
                  onPressed: () async {
                    final count = await ref
                        .read(adminControllerProvider.notifier)
                        .bulkVerifyPendingBusinesses();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Bulk verified $count pending businesses.')),
                      );
                    }
                  },
                  icon: const Icon(Icons.done_all_rounded, size: 16),
                  label: const Text('Bulk Verify Pending'),
                ),
              OutlinedButton.icon(
                onPressed: () => _exportCsv(
                  'Businesses',
                  ['ID', 'Name', 'Category', 'City', 'State', 'Status', 'Verified'],
                  list
                      .map((b) => [
                            b.id,
                            b.name,
                            b.category,
                            b.city,
                            b.state,
                            b.verificationStatus,
                            b.isVerified.toString(),
                          ])
                      .toList(),
                ),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Export CSV'),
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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Recent Bookings',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            OutlinedButton.icon(
              onPressed: () => _exportCsv(
                'Bookings',
                ['ID', 'Service', 'Business', 'AmountINR', 'Status', 'PaymentStatus'],
                state.bookings
                    .map((b) => [
                          b.id,
                          b.serviceName,
                          b.businessName,
                          b.totalAmount.toStringAsFixed(2),
                          b.status,
                          b.paymentStatus,
                        ])
                    .toList(),
              ),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: const Text('Export CSV'),
            ),
          ],
        ),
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
                            onPressed: () => _confirmWithdrawal(w.id, 'paid'),
                            child: const Text('Mark Paid'),
                          ),
                          OutlinedButton(
                            onPressed: () => _confirmWithdrawal(w.id, 'rejected'),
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
        const Card(
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Text(
              'Prediction settlement is unavailable until a server-side audited settlement workflow is deployed. No local-only settlement is offered.',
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
            child: SingleChildScrollView(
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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Immutable Operator Audit Trail',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            OutlinedButton.icon(
              onPressed: () => _exportCsv(
                'Audit Logs',
                ['ID', 'Action', 'TargetTable', 'TargetID', 'ActorEmail', 'Details'],
                state.auditLogs
                    .map((a) => [
                          a.id,
                          a.action,
                          a.targetTable,
                          a.targetId,
                          a.actorEmail,
                          a.details.toString(),
                        ])
                    .toList(),
              ),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: const Text('Export CSV'),
            ),
          ],
        ),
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

  Future<void> _exportCsv(
      String label, List<String> headers, List<List<String>> rows) async {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final lines = [
      headers.map(esc).join(','),
      ...rows.map((r) => r.map(esc).join(',')),
    ];
    final csvText = lines.join('\n');
    await Clipboard.setData(ClipboardData(text: csvText));
    final slug = label
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final filename = '${slug.isEmpty ? 'export' : slug}.csv';
    final downloaded = await downloadCsvFile(filename, csvText);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          downloaded
              ? 'Downloaded $filename (${rows.length} rows) & copied to clipboard!'
              : '$label CSV (${rows.length} rows) copied to clipboard!',
        ),
      ),
    );
  }

  Widget _buildAnalyticsAndCsv(AdminState state) {
    final totalBookingInr =
        state.bookings.fold<double>(0, (sum, b) => sum + b.totalAmount);
    final verifiedBusinesses =
        state.businesses.where((b) => b.isVerified).length;
    final activeAds = state.sponsoredAds.where((a) => a.isActive).length;
    final openReports =
        state.supportReports.where((r) => r.status == 'open').length;

    final barItems = [
      ('Users', state.summary.totalUsers, AppColors.saffronPrimary),
      ('Destinations', state.summary.totalDestinations, AppColors.satvikGreen),
      ('Attractions', state.attractions.length, AppColors.marigoldSecondary),
      ('Stories & Reels', state.summary.totalStories, AppColors.peacockTeal),
      ('Verified Biz', verifiedBusinesses, AppColors.satvikGreen),
      ('Bookings', state.bookings.length, AppColors.saffronPrimary),
    ];
    final maxVal = barItems
        .map((e) => e.$2)
        .fold<int>(1, (m, v) => v > m ? v : m);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _statPill('Booking Volume', '₹${totalBookingInr.toStringAsFixed(0)}',
                AppColors.peacockTeal),
            _statPill('UPI Top-Ups', '₹${state.summary.upiTopupsInr.toStringAsFixed(0)}',
                AppColors.satvikGreen),
            _statPill('Active Sponsored Ads', '$activeAds', AppColors.saffronPrimary),
            _statPill('Open Support Queue', '$openReports', AppColors.errorRed),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Platform Content & Ecosystem Breakdown',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                ...barItems.map((item) {
                  final ratio = item.$2 / maxVal;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 120,
                          child: Text(item.$1,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 14,
                              backgroundColor: AppColors.stoneBorder.withAlpha(80),
                              valueColor: AlwaysStoppedAnimation<Color>(item.$3),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 44,
                          child: Text('${item.$2}',
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text('One-Click CSV Exports (Copied to Clipboard)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ElevatedButton.icon(
              onPressed: () => _exportCsv(
                'Users',
                ['ID', 'Email', 'Username', 'Full Name', 'Role', 'Home City'],
                state.users
                    .map((u) => [
                          u.id,
                          u.email,
                          u.username ?? '',
                          u.fullName ?? '',
                          u.role,
                          u.homeCity ?? '',
                        ])
                    .toList(),
              ),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text('Export Users (${state.users.length})'),
            ),
            ElevatedButton.icon(
              onPressed: () => _exportCsv(
                'Businesses',
                ['ID', 'Name', 'Category', 'City', 'State', 'Status', 'Verified'],
                state.businesses
                    .map((b) => [
                          b.id,
                          b.name,
                          b.category,
                          b.city,
                          b.state,
                          b.verificationStatus,
                          b.isVerified.toString(),
                        ])
                    .toList(),
              ),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text('Export Businesses (${state.businesses.length})'),
            ),
            ElevatedButton.icon(
              onPressed: () => _exportCsv(
                'Bookings',
                ['ID', 'Service', 'Business', 'AmountINR', 'Status', 'PaymentStatus'],
                state.bookings
                    .map((b) => [
                          b.id,
                          b.serviceName,
                          b.businessName,
                          b.totalAmount.toStringAsFixed(2),
                          b.status,
                          b.paymentStatus,
                        ])
                    .toList(),
              ),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text('Export Bookings (${state.bookings.length})'),
            ),
            ElevatedButton.icon(
              onPressed: () => _exportCsv(
                'UPI Top-Ups',
                ['ID', 'AmountINR', 'PointsCredited', 'UpiVPA', 'TxnRef', 'Status'],
                state.upiTopups
                    .map((t) => [
                          t.id,
                          t.amountInr.toStringAsFixed(2),
                          '${t.pointsCredited}',
                          t.upiVpa,
                          t.upiTxnRef,
                          t.status,
                        ])
                    .toList(),
              ),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text('Export UPI Top-Ups (${state.upiTopups.length})'),
            ),
            ElevatedButton.icon(
              onPressed: () => _exportCsv(
                'Audit Logs',
                ['ID', 'Action', 'TargetTable', 'TargetID', 'ActorEmail', 'Details'],
                state.auditLogs
                    .map((a) => [
                          a.id,
                          a.action,
                          a.targetTable,
                          a.targetId,
                          a.actorEmail,
                          a.details.toString(),
                        ])
                    .toList(),
              ),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text('Export Audit Trail (${state.auditLogs.length})'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _statPill(String title, String value, Color color) {
    return SizedBox(
      width: 210,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800, color: color)),
              const SizedBox(height: 4),
              Text(title,
                  style: const TextStyle(
                      fontSize: 12.5, color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttractionsCms(AdminState state) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${state.attractions.length} Attractions & Aarti Timings',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: _showAddAttractionDialog,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Attraction / Aarti'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: state.attractions.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final a = state.attractions[i];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.temple_hindu_rounded,
                      color: AppColors.marigoldSecondary),
                  title: Text(a.nameEn,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${a.category} • Hours: ${a.openingHours ?? "06:00 - 21:00"}'
                    '${a.wheelchairAccessible ? " • Wheelchair OK" : ""}'
                    '',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.errorRed),
                    onPressed: () => _confirmDeleteAttraction(a.id, a.nameEn),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDeleteAttraction(String id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete attraction?'),
        content: Text('Delete "$name" permanently?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(adminControllerProvider.notifier).deleteAttraction(id);
    }
  }

  Future<void> _confirmWithdrawal(String id, String status) async {
    final action = status == 'paid' ? 'mark this withdrawal as paid' : 'reject this withdrawal';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm withdrawal action'),
        content: Text('Are you sure you want to $action?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(adminControllerProvider.notifier).processWithdrawal(id, status);
    }
  }

  Future<void> _showAddAttractionDialog() async {
    final nameCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '05:30-21:00');
    var category = 'temple';
    var wheelchair = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('Add Attraction / Aarti Timing'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Attraction Name'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const ['temple', 'ghat', 'heritage', 'museum', 'viewpoint']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setDState(() => category = v ?? 'temple'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: hoursCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Opening / Aarti Hours',
                    hintText: 'HH:mm-HH:mm, e.g. 06:00-20:00',
                  ),
                ),
                CheckboxListTile(
                  value: wheelchair,
                  onChanged: (v) => setDState(() => wheelchair = v ?? false),
                  title: const Text('Wheelchair Accessible'),
                  contentPadding: EdgeInsets.zero,
                ),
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
                await ref
                    .read(adminControllerProvider.notifier)
                    .createAttraction(
                      nameEn: nameCtrl.text,
                      category: category,
                      openingHours: hoursCtrl.text,
                      wheelchairAccessible: wheelchair,
                    );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSponsoredAds(AdminState state) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${state.sponsoredAds.length} Sponsored Campaigns',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: _showAddAdDialog,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Create Sponsored Ad'),
              ),
            ],
          ),
        ),
        Expanded(
          child: state.sponsoredAds.isEmpty
              ? const Center(child: Text('No sponsored ads configured yet.'))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: state.sponsoredAds.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final ad = state.sponsoredAds[i];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          Icons.ads_click_rounded,
                          color: ad.isActive
                              ? AppColors.satvikGreen
                              : Colors.grey,
                        ),
                        title: Text(ad.title,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            'Sponsor: ${ad.sponsorName} • Placement: ${ad.placement.toUpperCase()} • ${ad.destinationName} • ${ad.impressions} views / ${ad.clicks} clicks'),
                        trailing: Switch(
                          value: ad.isActive,
                          onChanged: (v) => ref
                              .read(adminControllerProvider.notifier)
                              .toggleAd(ad.id, v),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _showAddAdDialog() async {
    final titleCtrl = TextEditingController();
    final sponsorCtrl = TextEditingController();
    final destCtrl = TextEditingController(text: 'Varanasi');
    final targetCtrl = TextEditingController();
    var placement = 'moments';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('Create Sponsored Ad'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Campaign Title'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: sponsorCtrl,
                  decoration: const InputDecoration(labelText: 'Sponsor / Business Name'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: placement,
                  decoration: const InputDecoration(labelText: 'Placement'),
                  items: const ['moments', 'explore']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => setDState(() => placement = v ?? 'moments'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: destCtrl,
                  decoration: const InputDecoration(labelText: 'Target Destination'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: targetCtrl,
                  decoration: const InputDecoration(labelText: 'Landing URL (optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty ||
                    sponsorCtrl.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(ctx);
                await ref.read(adminControllerProvider.notifier).createAd(
                      title: titleCtrl.text,
                      sponsorName: sponsorCtrl.text,
                      placement: placement,
                      destinationName: destCtrl.text,
                      targetUrl: targetCtrl.text,
                    );
              },
              child: const Text('Launch Ad'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportQueue(AdminState state) {
    if (state.supportReports.isEmpty) {
      return const Center(
          child: Text('No flagged items or support tickets in queue.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: state.supportReports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final r = state.supportReports[i];
        return Card(
          child: ListTile(
            leading: Icon(
              r.status == 'resolved'
                  ? Icons.check_circle_rounded
                  : Icons.flag_rounded,
              color: r.status == 'resolved'
                  ? AppColors.satvikGreen
                  : AppColors.errorRed,
            ),
            title: Text('[${r.targetType.toUpperCase()}] ${r.reason}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              'From: ${r.reporterEmail} • Status: ${r.status}'
              '${r.adminReply != null && r.adminReply!.isNotEmpty ? "\nReply: ${r.adminReply}" : ""}',
            ),
            trailing: ElevatedButton(
              onPressed: () => _showSupportReplyDialog(r.id, r.adminReply ?? ''),
              child: Text(r.status == 'resolved' ? 'Update' : 'Reply & Resolve'),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showSupportReplyDialog(String reportId, String currentReply) async {
    final replyCtrl = TextEditingController(text: currentReply);
    var status = 'resolved';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('Reply & Resolve Support Ticket'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Resolution Status'),
                  items: const ['in_review', 'resolved', 'dismissed']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setDState(() => status = v ?? 'resolved'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: replyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Admin Reply'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await ref
                    .read(adminControllerProvider.notifier)
                    .replySupportReport(reportId, status, replyCtrl.text);
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }
}
