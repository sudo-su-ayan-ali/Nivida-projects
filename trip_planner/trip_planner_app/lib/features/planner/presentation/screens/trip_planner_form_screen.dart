// Trip Planner Preferences Form Screen (Task 3.4)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../controllers/planner_controller.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/localization/language_selector.dart';

class TripPlannerFormScreen extends ConsumerWidget {
  const TripPlannerFormScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(plannerControllerProvider);
    final notifier = ref.read(plannerControllerProvider.notifier);
    final theme = Theme.of(context);

    // Listen for generation status
    ref.listen<PlannerState>(plannerControllerProvider, (prev, next) {
      if (next.status == PlannerStatus.success && next.currentPlan != null) {
        context.push('/planner/itinerary');
      } else if (next.status == PlannerStatus.error && next.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: AppColors.errorRed,
          ),
        );
      }
    });

    final isGenerating = state.status == PlannerStatus.generating;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Pilgrimage Planner'),
        actions: const [
          LanguageSelector(),
          SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Intro Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppColors.saffronPrimary,
                    AppColors.marigoldSecondary,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 36),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sacred Circuit Synthesizer',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Creates custom sacred itineraries respecting Aarti schedules, darshan breaks, and elder accessibility.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Select Pilgrimage Circuit
            Text(
              'Select Pilgrimage Circuit',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildCircuitChip(
                  label: 'Mount Abu & Ambaji (Circuit)',
                  value: 'mount_abu_ambaji',
                  selected: state.request.circuit == 'mount_abu_ambaji',
                  onSelected: () => notifier.updateCircuit('mount_abu_ambaji'),
                ),
                _buildCircuitChip(
                  label: 'Mount Abu Only',
                  value: 'mount_abu',
                  selected: state.request.circuit == 'mount_abu',
                  onSelected: () => notifier.updateCircuit('mount_abu'),
                ),
                _buildCircuitChip(
                  label: 'Ambaji Shaktipeeth Only',
                  value: 'ambaji',
                  selected: state.request.circuit == 'ambaji',
                  onSelected: () => notifier.updateCircuit('ambaji'),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Duration in Days
            Text(
              'Trip Duration',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [1, 2, 3].map((days) {
                final isSel = state.request.durationDays == days;
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ChoiceChip(
                    label: Text('$days ${days == 1 ? "Day" : "Days"}'),
                    selected: isSel,
                    selectedColor: AppColors.saffronPrimary,
                    labelStyle: TextStyle(
                      color: isSel ? Colors.white : AppColors.darkSlate,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (_) => notifier.updateDuration(days),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // Party Composition
            Text(
              'Who is Travelling?',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                _buildChoiceChip(
                  label: 'Family with Elders',
                  icon: Icons.elderly,
                  selected: state.request.partyType == 'family_with_elders',
                  onSelected: () => notifier.updatePartyType('family_with_elders'),
                ),
                _buildChoiceChip(
                  label: 'Couple / Duo',
                  icon: Icons.people,
                  selected: state.request.partyType == 'couple',
                  onSelected: () => notifier.updatePartyType('couple'),
                ),
                _buildChoiceChip(
                  label: 'Solo Pilgrim',
                  icon: Icons.person,
                  selected: state.request.partyType == 'solo',
                  onSelected: () => notifier.updatePartyType('solo'),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Senior Mobility Toggle
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Senior Citizen Accessible (Low Steps / Ropeway)'),
              subtitle: const Text('Prefers ropeways, flat promenades, and 45-min rest buffers.'),
              activeTrackColor: AppColors.saffronPrimary,
              value: state.request.hasSeniors,
              onChanged: (val) => notifier.updateHasSeniors(val),
            ),
            const Divider(height: 32),

            // Dietary Preferences
            Text(
              'Dietary Guidelines',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                _buildDietChip('Pure Veg', 'vegetarian', state.request.dietary, notifier),
                _buildDietChip('Jain Satvik (No Root Veg)', 'jain', state.request.dietary, notifier),
                _buildDietChip('Swaminarayan', 'swaminarayan', state.request.dietary, notifier),
              ],
            ),
            const SizedBox(height: 24),

            // Travel Pacing
            Text(
              'Travel Pacing',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildPacingChip('Relaxed (Peaceful)', 'relaxed', state.request.pacing, notifier),
                const SizedBox(width: 8),
                _buildPacingChip('Moderate (Standard)', 'moderate', state.request.pacing, notifier),
              ],
            ),
            const SizedBox(height: 36),

            // Generate Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.saffronPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: isGenerating ? null : () => notifier.generateItinerary(),
                icon: isGenerating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(
                  isGenerating ? 'Synthesizing Sacred Itinerary...' : 'Generate Itinerary',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCircuitChip({
    required String label,
    required String value,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.saffronPrimary,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.darkSlate,
        fontWeight: FontWeight.bold,
      ),
      onSelected: (_) => onSelected(),
    );
  }

  Widget _buildChoiceChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      avatar: Icon(icon, size: 16, color: selected ? Colors.white : AppColors.subtleGrey),
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.saffronPrimary,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.darkSlate,
        fontWeight: FontWeight.bold,
      ),
      onSelected: (_) => onSelected(),
    );
  }

  Widget _buildDietChip(
    String label,
    String value,
    String current,
    PlannerNotifier notifier,
  ) {
    final isSel = current == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSel,
      selectedColor: AppColors.satvikGreen,
      labelStyle: TextStyle(
        color: isSel ? Colors.white : AppColors.darkSlate,
        fontWeight: FontWeight.bold,
      ),
      onSelected: (_) => notifier.updateDietary(value),
    );
  }

  Widget _buildPacingChip(
    String label,
    String value,
    String current,
    PlannerNotifier notifier,
  ) {
    final isSel = current == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSel,
      selectedColor: AppColors.darkSlate,
      labelStyle: TextStyle(
        color: isSel ? Colors.white : AppColors.darkSlate,
        fontWeight: FontWeight.bold,
      ),
      onSelected: (_) => notifier.updatePacing(value),
    );
  }
}
