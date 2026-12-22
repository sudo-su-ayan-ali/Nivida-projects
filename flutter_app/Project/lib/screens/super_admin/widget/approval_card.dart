import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';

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
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = width < 600;
        final isTablet = width >= 600 && width < 900;

        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(isMobile ? 16 : 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(isMobile ? 14 : 16),
            border: Border.all(color: AppTheme.ink.withAlpha(8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(isMobile: isMobile),
              SizedBox(height: isMobile ? 18 : 20),
              _buildInfoRow(isMobile: isMobile, isTablet: isTablet),
              SizedBox(height: isMobile ? 18 : 20),
              _buildActions(isMobile: isMobile),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader({required bool isMobile}) {
    final words = tenant.orgName
        .trim()
        .split(' ')
        .where((word) => word.isNotEmpty)
        .take(2)
        .toList();
    final initials = words.map((word) => word[0]).join().toUpperCase();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppTheme.lavender,
            borderRadius: BorderRadius.circular(13),
          ),
          alignment: Alignment.center,
          child: Text(
            initials.isEmpty ? '?' : initials,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppTheme.periwinkleDark,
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
                  fontSize: isMobile ? 14 : 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${tenant.contactPerson} · ${tenant.city}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: isMobile ? 10 : 11,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _statusBackground,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_statusIcon, size: 12, color: _statusColor),
              const SizedBox(width: 5),
              Text(
                tenant.status.label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _statusColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow({
    required bool isMobile,
    required bool isTablet,
  }) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 18,
            runSpacing: 10,
            children: [
              _infoItem(Icons.groups_outlined, '${tenant.seats} tenants'),
              _infoItem(
                Icons.description_outlined,
                '${tenant.docs.length} documents',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            tenant.submittedOn,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              color: AppTheme.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _infoItem(Icons.groups_outlined, '${tenant.seats} tenants'),
        const SizedBox(width: 24),
        _infoItem(
          Icons.description_outlined,
          '${tenant.docs.length} documents',
        ),
        const Spacer(),
        Text(
          tenant.submittedOn,
          style: GoogleFonts.plusJakartaSans(
            fontSize: isTablet ? 10 : 11,
            color: AppTheme.muted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildActions({required bool isMobile}) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _inspectButton(fullWidth: true),
          if (_isPending) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _rejectButton(fullWidth: true)),
                const SizedBox(width: 10),
                Expanded(child: _approveButton(fullWidth: true)),
              ],
            ),
          ],
        ],
      );
    }

    return Row(
      children: [
        _inspectButton(),
        const Spacer(),
        if (_isPending) ...[
          _rejectButton(),
          const SizedBox(width: 10),
          _approveButton(),
        ],
      ],
    );
  }

  Widget _inspectButton({bool fullWidth = false}) {
    return OutlinedButton.icon(
      onPressed: onInspect,
      icon: const Icon(Icons.description_outlined, size: 15),
      label: const Text('Inspect'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.inkSoft,
        minimumSize: fullWidth ? const Size.fromHeight(42) : const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        side: BorderSide(color: AppTheme.ink.withAlpha(20)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _rejectButton({bool fullWidth = false}) {
    return OutlinedButton(
      onPressed: onReject,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.coralFg,
        minimumSize: fullWidth ? const Size.fromHeight(42) : const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        side: BorderSide(color: AppTheme.coralFg.withAlpha(45)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: const Text('Reject'),
    );
  }

  Widget _approveButton({bool fullWidth = false}) {
    return ElevatedButton(
      onPressed: onApprove,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.mintFg,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: fullWidth ? const Size.fromHeight(42) : const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: const Text('Approve'),
    );
  }

  Widget _infoItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppTheme.muted),
        const SizedBox(width: 6),
        Text(
          text,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10,
            color: AppTheme.inkSoft,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}