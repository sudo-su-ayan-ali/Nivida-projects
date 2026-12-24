import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';
import 'organization_detail_screen.dart';

class OrganizationTable extends StatelessWidget {
  final List<Tenant> tenantList;

  const OrganizationTable({
    super.key,
    required this.tenantList,
  });

  String _mockRevenue(int index) {
    const values = [1200000, 375000, 290000, 185000, 145000];
    return formatINR(values[index % values.length]);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 900),
            child: Column(
              children: [
                _buildHeader(),
                ...tenantList.asMap().entries.map(
                      (entry) => _buildRow(
                        context,
                        tenant: entry.value,
                        revenueText: _mockRevenue(entry.key),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: AppTheme.creamDark,
      child: const Row(
        children: [
          SizedBox(width: 220, child: Text('Organization')),
          SizedBox(width: 150, child: Text('Owner')),
          SizedBox(width: 100, child: Text('Tenants')),
          SizedBox(width: 130, child: Text('Revenue')),
          SizedBox(width: 110, child: Text('Status')),
          SizedBox(width: 120, child: Text('Action')),
        ],
      ),
    );
  }

  Widget _buildRow(
    BuildContext context, {
    required Tenant tenant,
    required String revenueText,
  }) {
    final initials = tenant.orgName
        .substring(0, tenant.orgName.length >= 2 ? 2 : 1)
        .toUpperCase();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppTheme.ink.withAlpha(6)),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 220,
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.lavender,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initials,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.periwinkleDark,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tenant.orgName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tenant.city,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 8,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _tableCell(tenant.contactPerson, width: 150),
          _tableCell('${tenant.seats}', width: 100),
          _tableCell(revenueText, width: 130),
          SizedBox(
            width: 110,
            child: _StatusBadge(status: tenant.status),
          ),
          SizedBox(
            width: 120,
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => OrganizationDetailScreen(
                    tenant: tenant,
                    revenueText: revenueText,
                  ),
                ),
              ),
              child: Text(
                'View',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.periwinkleDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableCell(String value, {required double width}) {
    return SizedBox(
      width: width,
      child: Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 9,
          color: AppTheme.inkSoft,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final TenantStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, background) = switch (status) {
      TenantStatus.approved => (AppTheme.mintFg, AppTheme.mintBg),
      TenantStatus.pending => (AppTheme.amberFg, AppTheme.amberBg),
      TenantStatus.rejected => (AppTheme.coralFg, AppTheme.coralBg),
    };

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          status.label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 8,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }
}