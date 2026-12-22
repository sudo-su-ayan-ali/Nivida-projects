import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';

void showOrganizationDetailsDialog(
  BuildContext context, {
  required Tenant tenant,
  required String revenueText,
}) {
  showDialog<void>(
    context: context,
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tenant.orgName,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _DetailRow(label: 'Owner', value: tenant.contactPerson),
                _DetailRow(label: 'City', value: tenant.city),
                _DetailRow(label: 'Plan', value: tenant.plan),
                _DetailRow(label: 'Tenants', value: '${tenant.seats}'),
                _DetailRow(label: 'Learners', value: '${tenant.seats * 8}'),
                _DetailRow(label: 'Revenue', value: revenueText),
                _DetailRow(label: 'Status', value: tenant.status.label),
                const SizedBox(height: 15),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

void showApprovalDetailsDialog(
  BuildContext context, {
  required Tenant tenant,
  required VoidCallback onApprove,
  required VoidCallback onReject,
}) {
  showDialog<void>(
    context: context,
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Approval Details',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tenant.orgName,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _DetailRow(label: 'Organization', value: tenant.orgName),
                _DetailRow(
                  label: 'Contact Person',
                  value: tenant.contactPerson,
                ),
                _DetailRow(label: 'Email', value: tenant.email),
                _DetailRow(label: 'Phone', value: tenant.phone),
                _DetailRow(label: 'City', value: tenant.city),
                _DetailRow(label: 'Plan', value: tenant.plan),
                _DetailRow(label: 'Seats', value: '${tenant.seats}'),
                _DetailRow(label: 'Documents', value: '${tenant.docs.length}'),
                _DetailRow(label: 'Submitted', value: tenant.submittedOn),
                _DetailRow(label: 'Status', value: tenant.status.label),
                const SizedBox(height: 16),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        onReject();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.coralFg,
                        side: BorderSide(
                          color: AppTheme.coralFg.withAlpha(45),
                        ),
                      ),
                      child: const Text('Reject'),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        onApprove();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.mintFg,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Approve'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                color: AppTheme.muted,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
            ),
          ),
        ],
      ),
    );
  }
}