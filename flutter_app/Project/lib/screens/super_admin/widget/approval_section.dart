import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';
import 'approval_card.dart';
import 'organization_dialog.dart';
import 'page_heading.dart';
import 'super_admin_components.dart';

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

  @override
  Widget build(BuildContext context) {
    final pendingCount =
        _items.where((t) => t.status == TenantStatus.pending).length;
    final approvedCount =
        _items.where((t) => t.status == TenantStatus.approved).length;
    final rejectedCount =
        _items.where((t) => t.status == TenantStatus.rejected).length;
    final filtered = _filteredTenants;

    final tiles = [
      (
        key: 'all',
        title: 'All Requests',
        value: '${_items.length}',
        color: AppTheme.periwinkleDark,
        bg: AppTheme.lavender,
      ),
      (
        key: 'pending',
        title: 'Pending',
        value: '$pendingCount',
        color: AppTheme.amberFg,
        bg: AppTheme.amberBg,
      ),
      (
        key: 'approved',
        title: 'Approved',
        value: '$approvedCount',
        color: AppTheme.mintFg,
        bg: AppTheme.mintBg,
      ),
      (
        key: 'rejected',
        title: 'Rejected',
        value: '$rejectedCount',
        color: AppTheme.coralFg,
        bg: AppTheme.coralBg,
      ),
    ];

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
        LayoutBuilder(
          builder: (ctx, c) {
            final cols = c.maxWidth >= 700 ? 4 : 2;
            const gap = 12.0;
            final width = (c.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final tile in tiles)
                  SizedBox(
                    width: width,
                    child: _StatFilterTile(
                      title: tile.title,
                      value: tile.value,
                      color: tile.color,
                      pastelColor: tile.bg,
                      selected: widget.activeFilter == tile.key,
                      onTap: () => widget.onFilterChanged(tile.key),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        SuperFilterChipStrip(
          options: const [
            (value: 'all', label: 'All'),
            (value: 'pending', label: 'Pending'),
            (value: 'approved', label: 'Approved'),
            (value: 'rejected', label: 'Rejected'),
          ],
          selected: widget.activeFilter,
          onSelected: widget.onFilterChanged,
        ),
        const SizedBox(height: 18),
        if (filtered.isEmpty)
          const _EmptyApprovalsCard()
        else
          for (final tenant in filtered)
            Padding(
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
    return Material(
      color: selected ? pastelColor : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: selected ? color.withAlpha(90) : AppTheme.ink.withAlpha(9),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: pastelColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.circle, size: 10, color: color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppTheme.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
      padding: const EdgeInsets.symmetric(vertical: 54),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppTheme.creamDark,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.fact_check_outlined,
              color: AppTheme.muted,
              size: 25,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No approvals found',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'There are no organizations in this status.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }
}
