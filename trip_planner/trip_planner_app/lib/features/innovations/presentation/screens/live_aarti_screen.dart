import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/innovations_controller.dart';
import '../widgets/live_aarti_countdown_card.dart';
import '../../../../app/theme/app_colors.dart';

class LiveAartiScreen extends ConsumerWidget {
  const LiveAartiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(innovationsControllerProvider);
    final theme = Theme.of(context);

    final filtered = state.activeFilterTown == null
        ? state.aartiSchedules
        : state.aartiSchedules.where((s) => s.operatingTown == state.activeFilterTown).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Aarti & Kapat Timings'),
      ),
      body: Column(
        children: [
          // Header explanatory card
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.saffronPrimary.withValues(alpha: 0.08),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: AppColors.saffronPrimary, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Real-Time Temple Gate Tracker',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.darkSlate),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Curtains (Kapat) close during Rajbhog and Shayan rituals. Timings dynamically calibrate with solar dawn/dusk.',
                        style: theme.textTheme.bodySmall?.copyWith(color: AppColors.subtleGrey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Town filter pills
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All Circuits'),
                  selected: state.activeFilterTown == null,
                  onSelected: (_) => ref.read(innovationsControllerProvider.notifier).filterSchedulesByTown(null),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Ambaji Shaktipeeth'),
                  selected: state.activeFilterTown == 'ambaji',
                  onSelected: (_) => ref.read(innovationsControllerProvider.notifier).filterSchedulesByTown('ambaji'),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Mount Abu'),
                  selected: state.activeFilterTown == 'mount_abu',
                  onSelected: (_) => ref.read(innovationsControllerProvider.notifier).filterSchedulesByTown('mount_abu'),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final item = filtered[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: LiveAartiCountdownCard(item: item),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
