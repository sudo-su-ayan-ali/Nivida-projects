import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';
import 'organization_table.dart';
import 'page_heading.dart';
import 'super_admin_components.dart';

class MasterAdminsSection extends StatefulWidget {
  const MasterAdminsSection({super.key});

  @override
  State<MasterAdminsSection> createState() => _MasterAdminsSectionState();
}

class _MasterAdminsSectionState extends State<MasterAdminsSection> {
  String _query = '';
  String _statusFilter = 'all';

  int get _totalLearners =>
      tenants.fold(0, (sum, tenant) => sum + (tenant.seats * 8));

  @override
  Widget build(BuildContext context) {
    final filtered = tenants.where((t) {
      if (_statusFilter != 'all' && t.status.name != _statusFilter) {
        return false;
      }
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return t.orgName.toLowerCase().contains(q) ||
          t.contactPerson.toLowerCase().contains(q) ||
          t.city.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Master Admins',
          subtitle: 'Manage organizations, seats, and platform activity.',
        ),
        const SizedBox(height: 18),
        SuperKpiGrid(
          desktopColumns: 3,
          items: [
            (
              label: 'Organizations',
              value: '${tenants.length}',
              delta: 'Registered',
              icon: Icons.business_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
            (
              label: 'Learners',
              value: '$_totalLearners',
              delta: 'Across orgs',
              icon: Icons.groups_rounded,
              color: AppTheme.mintFg,
              positive: true,
            ),
            (
              label: 'Revenue',
              value: formatINR(platformMetrics.totalRevenue),
              delta: '+12.4%',
              icon: Icons.payments_rounded,
              color: AppTheme.violetFg,
              positive: true,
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
              SuperFilterChipStrip(
                options: const [
                  (value: 'all', label: 'All'),
                  (value: 'approved', label: 'Approved'),
                  (value: 'pending', label: 'Pending'),
                  (value: 'rejected', label: 'Rejected'),
                ],
                selected: _statusFilter,
                onSelected: (v) => setState(() => _statusFilter = v),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  onChanged: (val) => setState(() => _query = val),
                  decoration: InputDecoration(
                    hintText: 'Search organization or owner...',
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
        const PageHeading(
          title: 'All Organizations',
          subtitle: 'Organization-level details, seats, and revenue.',
        ),
        const SizedBox(height: 12),
        OrganizationTable(tenantList: filtered),
      ],
    );
  }
}
