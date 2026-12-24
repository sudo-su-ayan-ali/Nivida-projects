import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';

class OrganizationDetailScreen extends StatefulWidget {
  final Tenant tenant;
  final String revenueText;

  const OrganizationDetailScreen({
    super.key,
    required this.tenant,
    required this.revenueText,
  });

  @override
  State<OrganizationDetailScreen> createState() =>
      _OrganizationDetailScreenState();
}

class _OrganizationDetailScreenState extends State<OrganizationDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late TenantStatus _status;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _status = widget.tenant.status;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tenant;
    final orgCourses = courses
        .where((c) => c.org.toLowerCase() == t.orgName.toLowerCase())
        .toList();
    final displayCourses = orgCourses.isNotEmpty ? orgCourses : courses.take(3).toList();
    final learners = t.studentsCount > 0 ? t.studentsCount : t.seats * 8;

    final (statusColor, statusBg) = switch (_status) {
      TenantStatus.approved => (AppTheme.mintFg, AppTheme.mintBg),
      TenantStatus.pending => (AppTheme.amberFg, AppTheme.amberBg),
      TenantStatus.rejected => (AppTheme.coralFg, AppTheme.coralBg),
    };

    return Scaffold(
      backgroundColor: AppTheme.cream,
      appBar: AppBar(
        backgroundColor: AppTheme.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        ),
        title: Text(
          t.orgName,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(999),
            ),
            alignment: Alignment.center,
            child: Text(
              _status.label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: statusColor,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _status = _status == TenantStatus.approved
                      ? TenantStatus.rejected
                      : TenantStatus.approved;
                });
                _showFeedback(
                  '${t.orgName} status updated to ${_status.label}.',
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withAlpha(80)),
              ),
              icon: const Icon(Icons.swap_horiz_rounded, size: 16),
              label: Text(
                _status == TenantStatus.approved ? 'Suspend' : 'Activate',
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.navy, AppTheme.navyLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppTheme.periwinkle.withAlpha(40),
                  child: Text(
                    t.orgName.isNotEmpty ? t.orgName[0].toUpperCase() : 'O',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.periwinkle,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${t.contactPerson} · ${t.city}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${t.email} · ${t.phone}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: Colors.white.withAlpha(180),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(20),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${t.plan} Plan',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.periwinkle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: AppTheme.periwinkleDark,
              unselectedLabelColor: AppTheme.muted,
              indicatorColor: AppTheme.periwinkleDark,
              indicatorWeight: 3,
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Courses & Batches'),
                Tab(text: 'Documents'),
                Tab(text: 'Billing & Usage'),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 720;
                final cards = [
                  _KpiCard(
                    label: 'Total Learners',
                    value: '$learners',
                    icon: Icons.school_rounded,
                    color: AppTheme.skyFg,
                    bg: AppTheme.skyBg,
                  ),
                  _KpiCard(
                    label: 'Seat Capacity',
                    value: '${t.seats} seats',
                    icon: Icons.event_seat_rounded,
                    color: AppTheme.violetFg,
                    bg: AppTheme.violetBg,
                  ),
                  _KpiCard(
                    label: 'Monthly Revenue',
                    value: widget.revenueText,
                    icon: Icons.payments_rounded,
                    color: AppTheme.mintFg,
                    bg: AppTheme.mintBg,
                  ),
                  _KpiCard(
                    label: 'Subscription Plan',
                    value: t.plan,
                    icon: Icons.workspace_premium_rounded,
                    color: AppTheme.amberFg,
                    bg: AppTheme.amberBg,
                  ),
                ];

                if (isWide) {
                  return Row(
                    children: cards
                        .map(
                          (c) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: c,
                            ),
                          ),
                        )
                        .toList(),
                  );
                }
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: cards
                      .map(
                        (c) => SizedBox(
                          width: (constraints.maxWidth - 12) / 2,
                          child: c,
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(t, learners),
                _buildCoursesTab(displayCourses),
                _buildDocumentsTab(t),
                _buildBillingTab(t, learners),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(Tenant t, int learners) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _sectionCard(
          title: 'Organization Profile',
          children: [
            _infoRow('Organization Name', t.orgName),
            _infoRow('Master Admin / Contact', t.contactPerson),
            _infoRow('Official Email', t.email),
            _infoRow('Phone Number', t.phone),
            _infoRow('City / Location', t.city),
            _infoRow('Onboarded / Submitted', t.submittedOn),
          ],
        ),
        const SizedBox(height: 16),
        _sectionCard(
          title: 'Active Coordinators & Staff',
          children: coordinators
              .map(
                (c) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.lavender,
                    child: Text(
                      c.name.isNotEmpty ? c.name[0] : 'C',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.periwinkleDark,
                      ),
                    ),
                  ),
                  title: Text(
                    c.name,
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('${c.coursesCount} courses · ${c.studentsCount} students'),
                  trailing: Text(
                    c.status,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.mintFg,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildCoursesTab(List<Course> list) {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final c = list[i];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.ink.withAlpha(8)),
          ),
          child: Row(
            children: [
              Text(c.emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${c.category} · ${c.instructor} · ${c.lessons} lessons · ${c.students} enrolled',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                formatINR(c.price),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDocumentsTab(Tenant t) {
    if (t.docs.isEmpty) {
      return Center(
        child: Text(
          'No verification documents uploaded.',
          style: GoogleFonts.plusJakartaSans(color: AppTheme.muted),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: t.docs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final d = t.docs[i];
        return ListTile(
          tileColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AppTheme.ink.withAlpha(8)),
          ),
          leading: Icon(
            Icons.description_outlined,
            color: d.verified ? AppTheme.mintFg : AppTheme.amberFg,
          ),
          title: Text(
            d.name,
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
          ),
          subtitle: Text('${d.type} · ${d.size}'),
          trailing: Chip(
            label: Text(d.verified ? 'Verified' : 'Pending Review'),
            backgroundColor: d.verified ? AppTheme.mintBg : AppTheme.amberBg,
            labelStyle: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: d.verified ? AppTheme.mintFg : AppTheme.amberFg,
            ),
          ),
        );
      },
    );
  }

  Widget _buildBillingTab(Tenant t, int learners) {
    final utilization = (learners / (t.seats * 10)).clamp(0.1, 1.0);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _sectionCard(
          title: 'Subscription & Revenue',
          children: [
            _infoRow('Active Plan', t.plan),
            _infoRow('Monthly Recurring Revenue', widget.revenueText),
            _infoRow('Seat Allocation', '${t.seats} instructor/admin seats'),
            _infoRow('Active Learners', '$learners students'),
            const SizedBox(height: 12),
            Text(
              'Capacity Utilization (${(utilization * 100).round()}%)',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.inkSoft,
              ),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: utilization,
              minHeight: 8,
              borderRadius: BorderRadius.circular(999),
              color: AppTheme.periwinkleDark,
              backgroundColor: AppTheme.creamDark,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () =>
                  _showFeedback('Billing statement exported for ${t.orgName}.'),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: const Text('Export Billing Statement'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 190,
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: AppTheme.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
