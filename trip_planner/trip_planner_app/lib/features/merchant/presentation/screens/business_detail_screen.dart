import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/repositories/merchant_repository_impl.dart';
import '../../domain/models/business_model.dart';
import '../widgets/submit_enquiry_sheet.dart';

class BusinessDetailScreen extends ConsumerStatefulWidget {
  final String businessId;

  const BusinessDetailScreen({super.key, required this.businessId});

  @override
  ConsumerState<BusinessDetailScreen> createState() =>
      _BusinessDetailScreenState();
}

class _BusinessDetailScreenState extends ConsumerState<BusinessDetailScreen> {
  BusinessModel? _business;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBusiness();
  }

  Future<void> _loadBusiness() async {
    final repo = ref.read(merchantRepositoryProvider);
    final b = await repo.getBusinessById(widget.businessId);
    if (mounted) {
      setState(() {
        _business = b;
        _isLoading = false;
      });
    }
  }

  void _openEnquirySheet(BuildContext context, BusinessModel business) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SubmitEnquirySheet(business: business),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Partner Service')),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.saffronPrimary),
        ),
      );
    }

    if (_business == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Service Not Found')),
        body: const Center(child: Text('Service not available.')),
      );
    }

    final b = _business!;

    return Scaffold(
      appBar: AppBar(
        title: Text(b.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Verified Partner Trust Banner
            if (b.isVerified)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified, size: 20, color: AppColors.satvikGreen),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Verified Yatra Service Partner',
                            style: TextStyle(
                              color: Color(0xFF166534),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          if (b.kycDocumentType != null)
                            Text(
                              'Verified KYC: ${b.kycDocumentType}',
                              style: const TextStyle(
                                color: Color(0xFF15803D),
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // Header Card
            Text(
              b.name,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.darkSlate,
              ),
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 18),
                const SizedBox(width: 4),
                Text(
                  '${b.rating} (${b.reviewCount} pilgrim reviews)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 12),
                Chip(
                  label: Text(
                    b.operatingTown == 'ambaji' ? 'Ambaji' : 'Mount Abu',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  backgroundColor: AppColors.templeStoneSurface,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Description
            if (b.description != null) ...[
              Text(
                'About Service',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkSlate,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                b.description!,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.darkSlate,
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Pricing & Tariff Details
            if (b.pricingDetails.isNotEmpty) ...[
              Text(
                'Tariff & Pricing Guide',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkSlate,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                elevation: 0,
                color: AppColors.templeStoneSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.stoneBorder),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: b.pricingDetails.entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              entry.key.replaceAll('_', ' ').toUpperCase(),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.subtleGrey,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              entry.value is num
                                  ? '₹${entry.value}'
                                  : entry.value.toString(),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.darkSlate,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Address & Contact
            if (b.address != null) ...[
              Text(
                'Operating Address',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkSlate,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 18, color: AppColors.saffronPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      b.address!,
                      style: const TextStyle(fontSize: 13, color: AppColors.subtleGrey),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
            ],

            // Direct Call & Send Enquiry Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.saffronPrimary,
                      side: const BorderSide(color: AppColors.saffronPrimary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Dialing ${b.name}: ${b.phone}'),
                          backgroundColor: AppColors.peacockTeal,
                        ),
                      );
                    },
                    icon: const Icon(Icons.phone, size: 18),
                    label: const Text('Call Partner'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.peacockTeal,
                      side: const BorderSide(color: AppColors.peacockTeal),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => _openEnquirySheet(context, b),
                    icon: const Icon(Icons.chat_outlined, size: 18),
                    label: const Text('Send Enquiry'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.saffronPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  final priceNum = b.pricingDetails['base_fare'] ?? b.pricingDetails['price_per_night'] ?? 1200.0;
                  final price = (priceNum is num) ? priceNum.toDouble() : 1200.0;
                  context.push(
                    Uri(
                      path: '/checkout',
                      queryParameters: {
                        'businessId': b.id,
                        'businessName': b.name,
                        'serviceName': 'Direct Pilgrimage Booking (${b.category.displayName})',
                        'bookingType': b.category.value,
                        'price': price.toString(),
                      },
                    ).toString(),
                  );
                },
                icon: const Icon(Icons.flash_on, size: 20),
                label: const Text(
                  'Book Now / Instant Reserve',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
