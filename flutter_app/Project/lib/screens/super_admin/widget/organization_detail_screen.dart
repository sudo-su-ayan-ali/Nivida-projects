import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../utils/browser_open.dart';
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

class _OrganizationDetailScreenState extends State<OrganizationDetailScreen> {
  int _selectedSection = 0;
  late TenantStatus _status;
  late List<TenantDoc> _docs;

  static const _sections = [
    (label: 'Overview', icon: Icons.dashboard_rounded),
    (label: 'Courses & Batches', icon: Icons.menu_book_rounded),
    (label: 'Documents', icon: Icons.folder_copy_rounded),
    (label: 'Billing & Usage', icon: Icons.receipt_long_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _status = widget.tenant.status;
    _docs = List<TenantDoc>.from(widget.tenant.docs);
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
                  final idx = tenants.indexWhere((item) => item.id == t.id);
                  if (idx != -1) {
                    final old = tenants[idx];
                    tenants[idx] = Tenant(
                      id: old.id,
                      orgName: old.orgName,
                      contactPerson: old.contactPerson,
                      email: old.email,
                      phone: old.phone,
                      city: old.city,
                      plan: old.plan,
                      seats: old.seats,
                      status: _status,
                      submittedOn: old.submittedOn,
                      docs: old.docs,
                      revenue: old.revenue,
                      studentsCount: old.studentsCount,
                    );
                  }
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
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 760;
                final activeView = switch (_selectedSection) {
                  0 => _buildOverviewTab(t, learners),
                  1 => _buildCoursesTab(displayCourses),
                  2 => _buildDocumentsTab(t),
                  _ => _buildBillingTab(t, learners),
                };

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 220,
                        color: AppTheme.navy,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 16,
                        ),
                        child: Column(
                          children: List.generate(_sections.length, (i) {
                            final item = _sections[i];
                            final selected = _selectedSection == i;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: InkWell(
                                onTap: () => setState(() => _selectedSection = i),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppTheme.periwinkle.withAlpha(35)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        item.icon,
                                        size: 18,
                                        color: selected
                                            ? AppTheme.periwinkle
                                            : Colors.white.withAlpha(160),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          item.label,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 13,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: selected
                                                ? Colors.white
                                                : Colors.white.withAlpha(180),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      Expanded(child: activeView),
                    ],
                  );
                }

                return Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Row(
                        children: List.generate(_sections.length, (i) {
                          final item = _sections[i];
                          final selected = _selectedSection == i;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(item.label),
                              selected: selected,
                              onSelected: (_) =>
                                  setState(() => _selectedSection = i),
                            ),
                          );
                        }),
                      ),
                    ),
                    Expanded(child: activeView),
                  ],
                );
              },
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
                (c) => Material(
                  color: Colors.transparent,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _CoordinatorDetailScreen(
                          coordinator: c,
                          orgName: t.orgName,
                        ),
                      ),
                    ),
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
        return InkWell(
          onTap: () => _showFeedback(
            '${c.title} · ${c.syllabus.length} modules · ${c.students} students',
          ),
          borderRadius: BorderRadius.circular(16),
          child: Container(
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
          ),
        );
      },
    );
  }

  Widget _buildDocumentsTab(Tenant t) {
    if (_docs.isEmpty) {
      return Center(
        child: Text(
          'No verification documents uploaded.',
          style: GoogleFonts.plusJakartaSans(color: AppTheme.muted),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: _docs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final d = _docs[i];
        return ListTile(
          tileColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AppTheme.ink.withAlpha(8)),
          ),
          onTap: () {
            showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(d.name),
                content: Text(
                  'Type: ${d.type}\nSize: ${d.size}\nStatus: ${d.verified ? "Verified" : "Pending Review"}',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close'),
                  ),
                  if (!d.verified)
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _docs[i] = TenantDoc(
                            name: d.name,
                            type: d.type,
                            size: d.size,
                            verified: true,
                          );
                        });
                        Navigator.of(ctx).pop();
                        _showFeedback('${d.name} marked as Verified.');
                      },
                      child: const Text('Verify Document'),
                    ),
                ],
              ),
            );
          },
          leading: Icon(
            Icons.description_outlined,
            color: d.verified ? AppTheme.mintFg : AppTheme.amberFg,
          ),
          title: Text(
            d.name,
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
          ),
          subtitle: Text('${d.type} · ${d.size}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Chip(
                label: Text(d.verified ? 'Verified' : 'Pending Review'),
                backgroundColor: d.verified ? AppTheme.mintBg : AppTheme.amberBg,
                labelStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: d.verified ? AppTheme.mintFg : AppTheme.amberFg,
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  if (kIsWeb) {
                    final html =
                        '<html><head><title>${d.name}</title></head><body style="font-family:sans-serif;padding:40px;background:#FDFBF7;color:#1A1A1A;"><h2>${d.name}</h2><p><b>Organization:</b> ${t.orgName}</p><p><b>Type:</b> ${d.type}</p><p><b>Size:</b> ${d.size}</p><p><b>Status:</b> ${d.verified ? "Verified" : "Pending Review"}</p></body></html>';
                    openHtmlInNewTab(html);
                    _showFeedback('Opened ${d.name} in a new browser tab.');
                  } else {
                    _showFeedback('Opening ${d.name} (${d.type}, ${d.size})...');
                  }
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 15),
                label: const Text('Open'),
              ),
            ],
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
              onPressed: () {
                final statement =
                    'VRLearners Billing Statement\nOrganization: ${t.orgName}\nPlan: ${t.plan}\nMRR: ${widget.revenueText}\nSeats: ${t.seats}\nActive Learners: $learners\nStatus: ${_status.label}';
                if (kIsWeb) {
                  final html = '''
<html><head><title>Billing Statement - ${t.orgName}</title>
<style>body{font-family:sans-serif;padding:40px;color:#1A1A1A;}h1{color:#0F172A;}table{width:100%;border-collapse:collapse;margin-top:20px;}td,th{border:1px solid #CBD5E1;padding:12px;text-align:left;}th{background:#F1F5F9;}</style>
</head><body>
<h1>VRLearners — Billing Statement</h1>
<p><b>Organization:</b> ${t.orgName} (${t.city})</p>
<table>
<tr><th>Item</th><th>Details</th></tr>
<tr><td>Subscription Plan</td><td>${t.plan}</td></tr>
<tr><td>Monthly Recurring Revenue</td><td>${widget.revenueText}</td></tr>
<tr><td>Seat Allocation</td><td>${t.seats} seats</td></tr>
<tr><td>Active Learners</td><td>$learners students</td></tr>
<tr><td>Status</td><td>${_status.label}</td></tr>
</table>
<script>window.onload=function(){window.print();};</script>
</body></html>''';
                  openHtmlInNewTab(html);
                  _showFeedback('Opened printable PDF billing statement.');
                  return;
                }
                showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Billing Statement'),
                    content: SelectableText(statement),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Close'),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: statement));
                          Navigator.of(ctx).pop();
                          _showFeedback(
                            'Billing statement copied to clipboard.',
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Copy Statement'),
                      ),
                    ],
                  ),
                );
              },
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


class _CoordinatorDetailScreen extends StatelessWidget {
  final Coordinator coordinator;
  final String orgName;

  const _CoordinatorDetailScreen({
    required this.coordinator,
    required this.orgName,
  });

  @override
  Widget build(BuildContext context) {
    final c = coordinator;
    return Scaffold(
      backgroundColor: AppTheme.cream,
      appBar: AppBar(
        backgroundColor: AppTheme.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          c.name,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.navy, AppTheme.navyLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppTheme.periwinkle.withAlpha(40),
                  child: Text(
                    c.name.isNotEmpty ? c.name[0] : 'C',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.periwinkle,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$orgName · ${c.email} · ${c.phone}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: Colors.white.withAlpha(180),
                        ),
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(c.status),
                  backgroundColor: AppTheme.mintBg,
                  labelStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.mintFg,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  label: 'Courses Running',
                  value: '${c.coursesCount}',
                  icon: Icons.menu_book_rounded,
                  color: AppTheme.skyFg,
                  bg: AppTheme.skyBg,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KpiCard(
                  label: 'Enrolled Students',
                  value: '${c.studentsCount}',
                  icon: Icons.people_rounded,
                  color: AppTheme.violetFg,
                  bg: AppTheme.violetBg,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KpiCard(
                  label: 'Revenue',
                  value: formatINR(c.revenueFromCourses),
                  icon: Icons.payments_rounded,
                  color: AppTheme.mintFg,
                  bg: AppTheme.mintBg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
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
                  'Courses Taught by ${c.name}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 12),
                ...c.courseNames.map(
                  (name) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 16,
                          color: AppTheme.periwinkleDark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            name,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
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
