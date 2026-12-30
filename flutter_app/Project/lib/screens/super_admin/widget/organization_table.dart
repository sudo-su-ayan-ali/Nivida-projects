import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';
import 'organization_detail_screen.dart';
import 'super_admin_components.dart';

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

  String _initialsFor(String orgName) {
    final trimmed = orgName.trim();
    if (trimmed.isEmpty) return '?';
    final words = trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final letters = words.take(2).map((w) => w[0]).join().toUpperCase();
    return letters.isEmpty ? trimmed.substring(0, 1).toUpperCase() : letters;
  }

  (Color fg, Color bg) _statusColors(TenantStatus status) => switch (status) {
        TenantStatus.approved => (AppTheme.mintFg, AppTheme.mintBg),
        TenantStatus.pending => (AppTheme.amberFg, AppTheme.amberBg),
        TenantStatus.rejected => (AppTheme.coralFg, AppTheme.coralBg),
      };

  void _openDetail(BuildContext context, Tenant tenant, String revenueText) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrganizationDetailScreen(
          tenant: tenant,
          revenueText: revenueText,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (tenantList.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.ink.withAlpha(9)),
        ),
        child: Center(
          child: Text(
            'No organizations match your search.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: AppTheme.muted,
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 700;
        if (compact) {
          return Column(
            children: [
              for (var i = 0; i < tenantList.length; i++)
                _buildMobileCard(
                  context,
                  tenant: tenantList[i],
                  revenueText: _mockRevenue(i),
                ),
            ],
          );
        }

        return Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.ink.withAlpha(9)),
          ),
          child: Column(
            children: [
              Container(
                color: AppTheme.creamDark,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(flex: 3, child: _headerText('ORGANIZATION')),
                    Expanded(flex: 2, child: _headerText('OWNER')),
                    Expanded(flex: 1, child: _headerText('SEATS')),
                    Expanded(flex: 2, child: _headerText('REVENUE')),
                    Expanded(flex: 2, child: _headerText('STATUS')),
                    SizedBox(width: 78, child: _headerText('ACTION')),
                  ],
                ),
              ),
              for (var i = 0; i < tenantList.length; i++)
                _buildDesktopRow(
                  context,
                  tenant: tenantList[i],
                  revenueText: _mockRevenue(i),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _headerText(String label) {
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        color: AppTheme.muted,
        letterSpacing: 0.6,
      ),
    );
  }

  Widget _buildDesktopRow(
    BuildContext context, {
    required Tenant tenant,
    required String revenueText,
  }) {
    final (fg, bg) = _statusColors(tenant.status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.ink.withAlpha(6))),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.periwinkle, AppTheme.lavender],
                    ),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _initialsFor(tenant.orgName),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tenant.orgName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                      Text(
                        tenant.city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              tenant.contactPerson,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                color: AppTheme.inkSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              '${tenant.seats}',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                color: AppTheme.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              revenueText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: AppTheme.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SuperPillBadge(
                label: tenant.status.label,
                color: fg,
                backgroundColor: bg,
              ),
            ),
          ),
          SizedBox(
            width: 78,
            child: OutlinedButton(
              onPressed: () => _openDetail(context, tenant, revenueText),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.navy,
                side: BorderSide(color: AppTheme.ink.withAlpha(18)),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                minimumSize: const Size(0, 34),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('View'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileCard(
    BuildContext context, {
    required Tenant tenant,
    required String revenueText,
  }) {
    final (fg, bg) = _statusColors(tenant.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.periwinkle, AppTheme.lavender],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  _initialsFor(tenant.orgName),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tenant.orgName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    Text(
                      '${tenant.contactPerson} · ${tenant.city}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SuperPillBadge(
                label: tenant.status.label,
                color: fg,
                backgroundColor: bg,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '${tenant.seats} seats · $revenueText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkSoft,
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: () => _openDetail(context, tenant, revenueText),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.navy,
                  side: BorderSide(color: AppTheme.ink.withAlpha(18)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  minimumSize: const Size(0, 34),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('View'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
