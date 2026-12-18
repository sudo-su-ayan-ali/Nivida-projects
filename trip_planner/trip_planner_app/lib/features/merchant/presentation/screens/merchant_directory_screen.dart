import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../controllers/merchant_controller.dart';
import '../../domain/models/business_model.dart';

class MerchantDirectoryScreen extends ConsumerWidget {
  const MerchantDirectoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(merchantControllerProvider);
    final controller = ref.read(merchantControllerProvider.notifier);
    final theme = Theme.of(context);

    final categories = [
      {'key': 'all', 'label': 'All Services', 'icon': Icons.apps},
      {'key': 'taxi', 'label': 'Taxis & Ghat Transit', 'icon': Icons.local_taxi},
      {'key': 'hotel', 'label': 'Hotels & Dharamshalas', 'icon': Icons.hotel},
      {'key': 'guide', 'label': 'Tour Guides', 'icon': Icons.badge},
      {'key': 'restaurant', 'label': 'Satvik Dining', 'icon': Icons.restaurant},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Verified Yatra Services',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/merchant/onboard'),
            icon: const Icon(Icons.add_business, size: 18),
            label: const Text('Partner With Us'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.saffronPrimary,
              textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Town Selector (All / Mount Abu / Ambaji)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildTownChip(context, controller, 'all', 'All Locations', state.selectedTown == 'all'),
                const SizedBox(width: 8),
                _buildTownChip(context, controller, 'mount_abu', 'Mount Abu', state.selectedTown == 'mount_abu'),
                const SizedBox(width: 8),
                _buildTownChip(context, controller, 'ambaji', 'Ambaji', state.selectedTown == 'ambaji'),
              ],
            ),
          ),

          // 2. Category Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: categories.map((cat) {
                final isSelected = state.selectedCategory == cat['key'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    avatar: Icon(
                      cat['icon'] as IconData,
                      size: 16,
                      color: isSelected ? Colors.white : AppColors.saffronPrimary,
                    ),
                    label: Text(
                      cat['label'] as String,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppColors.darkSlate,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppColors.saffronPrimary,
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: isSelected ? AppColors.saffronPrimary : AppColors.stoneBorder,
                      ),
                    ),
                    onSelected: (_) => controller.setCategory(cat['key'] as String),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),

          // 3. Business List
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.saffronPrimary))
                : state.businesses.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.store_mall_directory_outlined,
                                size: 48, color: AppColors.subtleGrey),
                            const SizedBox(height: 12),
                            Text(
                              'No partner services found in this category.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.subtleGrey,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: state.businesses.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final b = state.businesses[index];
                          return _buildBusinessCard(context, b);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildTownChip(
    BuildContext context,
    MerchantController controller,
    String town,
    String label,
    bool isSelected,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => controller.setTown(town),
      selectedColor: AppColors.saffronPrimary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.darkSlate,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    );
  }

  Widget _buildBusinessCard(BuildContext context, BusinessModel b) {
    final theme = Theme.of(context);
    final baseRate = b.pricingDetails['base_rate'];
    final unit = b.pricingDetails['unit'] ?? 'service rate';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push('/business/${b.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.templeStoneSurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _getIconForCategory(b.category),
                      color: AppColors.saffronPrimary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                b.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkSlate,
                                ),
                              ),
                            ),
                            if (b.isVerified)
                              const Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(
                                  Icons.verified,
                                  color: AppColors.satvikGreen,
                                  size: 18,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 15),
                            const SizedBox(width: 3),
                            Text(
                              '${b.rating} (${b.reviewCount})',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '•  ${b.operatingTown == 'ambaji' ? 'Ambaji' : 'Mount Abu'}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.subtleGrey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (b.description != null) ...[
                const SizedBox(height: 10),
                Text(
                  b.description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: AppColors.subtleGrey),
                ),
              ],
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estimated Tariff',
                        style: TextStyle(fontSize: 11, color: AppColors.subtleGrey),
                      ),
                      Text(
                        baseRate != null ? '₹$baseRate / $unit' : 'Contact for quote',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkSlate,
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.saffronPrimary,
                      side: const BorderSide(color: AppColors.saffronPrimary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    onPressed: () => context.push('/business/${b.id}'),
                    child: const Text('View & Enquire'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIconForCategory(BusinessCategory category) {
    switch (category) {
      case BusinessCategory.taxi:
        return Icons.local_taxi;
      case BusinessCategory.hotel:
        return Icons.hotel;
      case BusinessCategory.guide:
        return Icons.badge;
      case BusinessCategory.restaurant:
        return Icons.restaurant;
    }
  }
}
