import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';
import 'super_admin_components.dart';

class ApprovalCard extends StatelessWidget {
  final Tenant tenant;
  final VoidCallback onInspect;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const ApprovalCard({
    super.key,
    required this.tenant,
    required this.onInspect,
    required this.onApprove,
    required this.onReject,
  });

  Color get _statusColor => switch (tenant.status) {
        TenantStatus.approved => AppTheme.mintFg,
        TenantStatus.pending => AppTheme.amberFg,
        TenantStatus.rejected => AppTheme.coralFg,
      };

  Color get _statusBackground => switch (tenant.status) {
        TenantStatus.approved => AppTheme.mintBg,
        TenantStatus.pending => AppTheme.amberBg,
        TenantStatus.rejected => AppTheme.coralBg,
      };

  IconData get _statusIcon => switch (tenant.status) {
        TenantStatus.approved => Icons.check_circle_rounded,
        TenantStatus.pending => Icons.hourglass_top_rounded,
        TenantStatus.rejected => Icons.cancel_rounded,
      };

  bool get _isPending => tenant.status == TenantStatus.pending;

  @override
  Widget build(BuildContext context) {
    final words = tenant.orgName
        .trim()
        .split(' ')
        .where((word) => word.isNotEmpty)
        .take(2)
        .toList();
    final initials = words.map((word) => word[0]).join().toUpperCase();

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _isPending
              ? AppTheme.amber.withAlpha(75)
              : AppTheme.ink.withAlpha(9),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 4, color: _statusColor),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.periwinkle, AppTheme.lavender],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initials.isEmpty ? '?' : initials,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tenant.orgName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${tenant.contactPerson} · ${tenant.city}',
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
                    const SizedBox(width: 8),
                    SuperPillBadge(
                      label: tenant.status.label,
                      color: _statusColor,
                      backgroundColor: _statusBackground,
                      icon: _statusIcon,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _infoPill(Icons.groups_outlined, '${tenant.seats} seats'),
                    _infoPill(
                      Icons.description_outlined,
                      '${tenant.docs.length} documents',
                    ),
                    _infoPill(Icons.event_outlined, tenant.submittedOn),
                    if (tenant.plan.isNotEmpty)
                      _infoPill(Icons.category_outlined, tenant.plan),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onInspect,
                      icon: const Icon(Icons.description_outlined, size: 16),
                      label: const Text('Inspect'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.navy,
                        side: BorderSide(color: AppTheme.ink.withAlpha(22)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    ),
                    if (_isPending) ...[
                      OutlinedButton.icon(
                        onPressed: onReject,
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: const Text('Reject'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.coralFg,
                          side: BorderSide(
                            color: AppTheme.coralFg.withAlpha(75),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: onApprove,
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: const Text('Approve'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.mintFg,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.creamDark,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: AppTheme.inkSoft),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                color: AppTheme.inkSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
