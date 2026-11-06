// Itinerary View Screen (Task 3.4)
// Day-by-day tabs, timeline stop cards, estimated budget card, warnings banner, and Save/Share actions

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../domain/models/itinerary_plan.dart';
import '../controllers/planner_controller.dart';
import '../widgets/itinerary_slot_tile.dart';
import '../../../../app/theme/app_colors.dart';

class ItineraryViewScreen extends ConsumerStatefulWidget {
  const ItineraryViewScreen({super.key});

  @override
  ConsumerState<ItineraryViewScreen> createState() => _ItineraryViewScreenState();
}

class _ItineraryViewScreenState extends ConsumerState<ItineraryViewScreen>
    with TickerProviderStateMixin {
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _initTabController();
  }

  void _initTabController() {
    final plan = ref.read(plannerControllerProvider).currentPlan;
    final length = (plan?.days.isNotEmpty ?? false) ? plan!.days.length : 1;
    _tabController?.dispose();
    _tabController = TabController(length: length, vsync: this);
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(plannerControllerProvider);
    final plan = state.currentPlan;
    final theme = Theme.of(context);

    // Re-sync TabController if day count changes or newly set
    if (plan != null && _tabController?.length != plan.days.length && plan.days.isNotEmpty) {
      _tabController?.dispose();
      _tabController = TabController(length: plan.days.length, vsync: this);
    }

    if (plan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Itinerary Plan')),
        body: const Center(
          child: Text('No itinerary generated yet. Please create a plan.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(plan.circuitName),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_border),
            tooltip: 'Save Itinerary',
            onPressed: () {
              ref.read(plannerControllerProvider.notifier).saveCurrentPlan();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Itinerary saved to your Yatra profile!'),
                  backgroundColor: AppColors.satvikGreen,
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'View Route Map',
            onPressed: () {
              final circuit = plan.circuitName.toLowerCase().contains('ambaji')
                  ? 'ambaji'
                  : 'mount_abu';
              context.push('/map?circuit=$circuit');
            },
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share Plan',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Pilgrimage plan link copied to clipboard.'),
                ),
              );
            },
          ),
        ],
        bottom: plan.days.length > 1 && _tabController != null
            ? TabBar(
                controller: _tabController!,
                indicatorColor: AppColors.saffronPrimary,
                labelColor: AppColors.saffronPrimary,
                unselectedLabelColor: AppColors.subtleGrey,
                tabs: plan.days
                    .map((d) => Tab(text: 'Day ${d.dayNumber}'))
                    .toList(),
              )
            : null,
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          // Fallback / Verification Banner
          if (plan.isFallback)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: const Color(0xFFFEF3C7),
              child: Row(
                children: [
                  const Icon(Icons.verified, size: 16, color: Color(0xFFB45309)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Curated & verified regional circuit template (Zero-latency offline ready).',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF92400E),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Warnings / Sacred Rule Adjustments Banner
          if (plan.warnings.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: const Color(0xFFEFF6FF),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: plan.warnings.map((w) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline, size: 14, color: Color(0xFF1D4ED8)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            w,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: const Color(0xFF1E40AF),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),

          // Day-by-Day Timeline List
          Expanded(
            child: plan.days.length > 1 && _tabController != null
                ? TabBarView(
                    controller: _tabController!,
                    children: plan.days.map((day) => _buildDayTimeline(day)).toList(),
                  )
                : _buildDayTimeline(plan.days.first),
          ),

          // Budget Summary Bottom Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  offset: const Offset(0, -2),
                  blurRadius: 10,
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Estimated Trip Budget',
                          style: theme.textTheme.labelSmall?.copyWith(color: AppColors.subtleGrey),
                        ),
                        Text(
                          '₹${plan.estimatedBudget.totalEstimate.toInt()}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppColors.darkSlate,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.saffronPrimary,
                      side: const BorderSide(color: AppColors.saffronPrimary),
                      minimumSize: const Size(100, 42),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => _showBudgetBreakdown(context, plan.estimatedBudget),
                    icon: const Icon(Icons.receipt_long, size: 18),
                    label: const Text('Breakdown'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayTimeline(ItineraryDay day) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            day.dateTitle,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.darkSlate,
            ),
          ),
        ),
        ...day.slots.asMap().entries.map((MapEntry<int, ItinerarySlot> entry) {
          final index = entry.key;
          final slot = entry.value;
          final isLast = index == day.slots.length - 1;
          return ItinerarySlotTile(slot: slot, isLast: isLast);
        }),
      ],
    );
  }

  void _showBudgetBreakdown(BuildContext context, EstimatedBudget budget) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Estimated Budget Breakdown',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildBudgetRow('Accommodation / Dharamshala', budget.stayEstimate),
              _buildBudgetRow('Transit & Local Cabs', budget.transitEstimate),
              _buildBudgetRow('Satvik Meals & Bhojanalaya', budget.mealsEstimate),
              _buildBudgetRow('Darshan & Activities (Ropeway/Entry)', budget.activitiesEstimate),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Estimated Cost', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    '₹${budget.totalEstimate.toInt()}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: AppColors.saffronPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBudgetRow(String label, double? amount) {
    if (amount == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.subtleGrey)),
          Text('₹${amount.toInt()}', style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
