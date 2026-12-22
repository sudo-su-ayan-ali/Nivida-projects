import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';
import 'approval_card.dart';
import '../../super_admin/widget/organization_dialog.dart';
import 'page_heading.dart';

class ApprovalsSection extends StatelessWidget {
  final String activeFilter;
  final ValueChanged<String> onFilterChanged;
  final void Function(String message, Color color) onShowMessage;

  const ApprovalsSection({
    super.key,
    required this.activeFilter,
    required this.onFilterChanged,
    required this.onShowMessage,
  });

  List<Tenant> get _filteredTenants {
    if (activeFilter == 'all') return tenants;
    return tenants
        .where((tenant) => tenant.status.name == activeFilter)
        .toList();
  }

  Color _pastelForAccent(Color color) {
    if (color == AppTheme.violet || color == AppTheme.violetFg) {
      return AppTheme.violetBg;
    }
    if (color == AppTheme.emerald || color == AppTheme.mintFg) {
      return AppTheme.mintBg;
    }
    if (color == AppTheme.amber || color == AppTheme.amberFg) {
      return AppTheme.amberBg;
    }
    if (color == AppTheme.rose || color == AppTheme.coralFg) {
      return AppTheme.coralBg;
    }
    if (color == AppTheme.cyan || color == AppTheme.iceFg) {
      return AppTheme.iceBg;
    }
    return AppTheme.lavender;
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount =
        tenants.where((t) => t.status == TenantStatus.pending).length;
    final approvedCount =
        tenants.where((t) => t.status == TenantStatus.approved).length;
    final rejectedCount =
        tenants.where((t) => t.status == TenantStatus.rejected).length;
    final filtered = _filteredTenants;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Approvals',
          subtitle: 'Review organization registration requests.',
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _StatFilterTile(
                title: 'All',
                value: '${tenants.length}',
                color: AppTheme.periwinkleDark,
                pastelColor: _pastelForAccent(AppTheme.periwinkleDark),
                selected: activeFilter == 'all',
                onTap: () => onFilterChanged('all'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatFilterTile(
                title: 'Pending',
                value: '$pendingCount',
                color: AppTheme.amberFg,
                pastelColor: _pastelForAccent(AppTheme.amberFg),
                selected: activeFilter == 'pending',
                onTap: () => onFilterChanged('pending'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatFilterTile(
                title: 'Approved',
                value: '$approvedCount',
                color: AppTheme.mintFg,
                pastelColor: _pastelForAccent(AppTheme.mintFg),
                selected: activeFilter == 'approved',
                onTap: () => onFilterChanged('approved'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatFilterTile(
                title: 'Rejected',
                value: '$rejectedCount',
                color: AppTheme.coralFg,
                pastelColor: _pastelForAccent(AppTheme.coralFg),
                selected: activeFilter == 'rejected',
                onTap: () => onFilterChanged('rejected'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            _FilterPill(
              label: 'All',
              selected: activeFilter == 'all',
              onTap: () => onFilterChanged('all'),
            ),
            const SizedBox(width: 8),
            _FilterPill(
              label: 'Pending',
              selected: activeFilter == 'pending',
              onTap: () => onFilterChanged('pending'),
            ),
            const SizedBox(width: 8),
            _FilterPill(
              label: 'Approved',
              selected: activeFilter == 'approved',
              onTap: () => onFilterChanged('approved'),
            ),
            const SizedBox(width: 8),
            _FilterPill(
              label: 'Rejected',
              selected: activeFilter == 'rejected',
              onTap: () => onFilterChanged('rejected'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          const _EmptyApprovalsCard()
        else
          Column(
            children: filtered.map((tenant) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ApprovalCard(
                  tenant: tenant,
                  onInspect: () => showApprovalDetailsDialog(
                    context,
                    tenant: tenant,
                    onApprove: () => onShowMessage(
                      '${tenant.orgName} approved',
                      AppTheme.mintFg,
                    ),
                    onReject: () => onShowMessage(
                      '${tenant.orgName} rejected',
                      AppTheme.coralFg,
                    ),
                  ),
                  onApprove: () => onShowMessage(
                    '${tenant.orgName} approved',
                    AppTheme.mintFg,
                  ),
                  onReject: () => onShowMessage(
                    '${tenant.orgName} rejected',
                    AppTheme.coralFg,
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}

class _StatFilterTile extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final Color pastelColor;
  final bool selected;
  final VoidCallback onTap;

  const _StatFilterTile({
    required this.title,
    required this.value,
    required this.color,
    required this.pastelColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? pastelColor : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color.withAlpha(55) : AppTheme.ink.withAlpha(8),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: pastelColor,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.circle, size: 9, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 9,
                      color: AppTheme.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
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
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppTheme.periwinkleDark : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppTheme.periwinkleDark
                : AppTheme.ink.withAlpha(12),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppTheme.inkSoft,
          ),
        ),
      ),
    );
  }
}

class _EmptyApprovalsCard extends StatelessWidget {
  const _EmptyApprovalsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 60),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: AppTheme.creamDark,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.fact_check_outlined,
              color: AppTheme.muted,
              size: 24,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No approvals found',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'There are no organizations in this status.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 9,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }
}