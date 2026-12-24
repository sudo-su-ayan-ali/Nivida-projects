import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';
import 'approval_card.dart';
import '../../super_admin/widget/organization_dialog.dart';
import 'page_heading.dart';

class ApprovalsSection extends StatefulWidget {
  final String activeFilter;
  final ValueChanged<String> onFilterChanged;
  final void Function(String message, Color color) onShowMessage;

  const ApprovalsSection({
    super.key,
    required this.activeFilter,
    required this.onFilterChanged,
    required this.onShowMessage,
  });

  @override
  State<ApprovalsSection> createState() => _ApprovalsSectionState();
}

class _ApprovalsSectionState extends State<ApprovalsSection> {
  List<Tenant> _items = List<Tenant>.from(tenants);
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadLiveRequests();
  }

  Future<void> _loadLiveRequests() async {
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentSession == null) return;
      if (mounted) setState(() => _loading = true);
      final rows = await client
          .from('organization_requests')
          .select()
          .order('created_at', ascending: false);
      if (rows.isNotEmpty && mounted) {
        setState(() {
          _items = rows.map<Tenant>((r) {
            final statusStr = (r['status'] as String?) ?? 'pending';
            final status = switch (statusStr) {
              'approved' || 'provisioned' => TenantStatus.approved,
              'rejected' => TenantStatus.rejected,
              _ => TenantStatus.pending,
            };
            return Tenant(
              id: r['id'].toString(),
              orgName: (r['organization_name'] as String?) ?? 'Organization',
              contactPerson: (r['applicant_name'] as String?) ?? '',
              email: (r['applicant_email'] as String?) ?? '',
              phone: (r['contact_number'] as String?) ?? '',
              city: (r['address'] as String?) ?? '',
              plan: (r['organization_type'] as String?) ?? 'School',
              seats: 100,
              status: status,
              submittedOn: (r['created_at'] as String?)?.split('T').first ?? '',
              docs: const [],
            );
          }).toList();
        });
      }
    } catch (_) {
      // Keep mock tenants fallback in tests/offline mode.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reviewRequest(Tenant tenant, String action) async {
    String? rejectionReason;
    if (action == 'reject') {
      rejectionReason = await _promptRejectionReason(tenant.orgName);
      if (rejectionReason == null || rejectionReason.trim().isEmpty) return;
    }

    final isUuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(tenant.id);

    try {
      final client = Supabase.instance.client;
      if (isUuid && client.auth.currentSession != null) {
        await client.functions.invoke(
          'approve-organization-request',
          body: {
            'requestId': tenant.id,
            'action': action,
            if (rejectionReason != null) 'rejectionReason': rejectionReason,
          },
        );
        await _loadLiveRequests();
      } else {
        final nextStatus = action == 'approve'
            ? TenantStatus.approved
            : TenantStatus.rejected;
        setState(() {
          final idx = _items.indexWhere((t) => t.id == tenant.id);
          if (idx != -1) {
            final old = _items[idx];
            _items[idx] = Tenant(
              id: old.id,
              orgName: old.orgName,
              contactPerson: old.contactPerson,
              email: old.email,
              phone: old.phone,
              city: old.city,
              plan: old.plan,
              seats: old.seats,
              status: nextStatus,
              submittedOn: old.submittedOn,
              docs: old.docs,
              revenue: old.revenue,
              studentsCount: old.studentsCount,
            );
          }
          final mockIdx = tenants.indexWhere((t) => t.id == tenant.id);
          if (mockIdx != -1) {
            final old = tenants[mockIdx];
            tenants[mockIdx] = Tenant(
              id: old.id,
              orgName: old.orgName,
              contactPerson: old.contactPerson,
              email: old.email,
              phone: old.phone,
              city: old.city,
              plan: old.plan,
              seats: old.seats,
              status: nextStatus,
              submittedOn: old.submittedOn,
              docs: old.docs,
              revenue: old.revenue,
              studentsCount: old.studentsCount,
            );
          }
        });
      }
      widget.onShowMessage(
        action == 'approve'
            ? '${tenant.orgName} approved & provisioned'
            : '${tenant.orgName} rejected',
        action == 'approve' ? AppTheme.mintFg : AppTheme.coralFg,
      );
    } catch (e) {
      widget.onShowMessage('Review failed: $e', AppTheme.coralFg);
    }
  }

  Future<String?> _promptRejectionReason(String orgName) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reject $orgName'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Rejection Reason',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  List<Tenant> get _filteredTenants {
    if (widget.activeFilter == 'all') return _items;
    return _items
        .where((tenant) => tenant.status.name == widget.activeFilter)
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
        _items.where((t) => t.status == TenantStatus.pending).length;
    final approvedCount =
        _items.where((t) => t.status == TenantStatus.approved).length;
    final rejectedCount =
        _items.where((t) => t.status == TenantStatus.rejected).length;
    final filtered = _filteredTenants;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: PageHeading(
                title: 'Approvals',
                subtitle: 'Review organization registration requests.',
              ),
            ),
            if (_loading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _StatFilterTile(
                title: 'All',
                value: '${_items.length}',
                color: AppTheme.periwinkleDark,
                pastelColor: _pastelForAccent(AppTheme.periwinkleDark),
                selected: widget.activeFilter == 'all',
                onTap: () => widget.onFilterChanged('all'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatFilterTile(
                title: 'Pending',
                value: '$pendingCount',
                color: AppTheme.amberFg,
                pastelColor: _pastelForAccent(AppTheme.amberFg),
                selected: widget.activeFilter == 'pending',
                onTap: () => widget.onFilterChanged('pending'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatFilterTile(
                title: 'Approved',
                value: '$approvedCount',
                color: AppTheme.mintFg,
                pastelColor: _pastelForAccent(AppTheme.mintFg),
                selected: widget.activeFilter == 'approved',
                onTap: () => widget.onFilterChanged('approved'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatFilterTile(
                title: 'Rejected',
                value: '$rejectedCount',
                color: AppTheme.coralFg,
                pastelColor: _pastelForAccent(AppTheme.coralFg),
                selected: widget.activeFilter == 'rejected',
                onTap: () => widget.onFilterChanged('rejected'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            _FilterPill(
              label: 'All',
              selected: widget.activeFilter == 'all',
              onTap: () => widget.onFilterChanged('all'),
            ),
            const SizedBox(width: 8),
            _FilterPill(
              label: 'Pending',
              selected: widget.activeFilter == 'pending',
              onTap: () => widget.onFilterChanged('pending'),
            ),
            const SizedBox(width: 8),
            _FilterPill(
              label: 'Approved',
              selected: widget.activeFilter == 'approved',
              onTap: () => widget.onFilterChanged('approved'),
            ),
            const SizedBox(width: 8),
            _FilterPill(
              label: 'Rejected',
              selected: widget.activeFilter == 'rejected',
              onTap: () => widget.onFilterChanged('rejected'),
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
                    onApprove: () => _reviewRequest(tenant, 'approve'),
                    onReject: () => _reviewRequest(tenant, 'reject'),
                  ),
                  onApprove: () => _reviewRequest(tenant, 'approve'),
                  onReject: () => _reviewRequest(tenant, 'reject'),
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