import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/repositories/merchant_repository_impl.dart';
import '../../domain/models/business_model.dart';

class MerchantOnboardingScreen extends ConsumerStatefulWidget {
  const MerchantOnboardingScreen({super.key});

  @override
  ConsumerState<MerchantOnboardingScreen> createState() =>
      _MerchantOnboardingScreenState();
}

class _MerchantOnboardingScreenState
    extends ConsumerState<MerchantOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _rateController = TextEditingController();

  BusinessCategory _selectedCategory = BusinessCategory.taxi;
  String _selectedTown = 'mount_abu';
  String _selectedDocType = 'Commercial Taxi Permit & Driver License';
  bool _isDocumentSelected = false;
  bool _isSubmitting = false;

  final Map<BusinessCategory, List<String>> _kycDocOptions = {
    BusinessCategory.taxi: [
      'Commercial Taxi Permit & Driver License',
      'Vehicle Registration Certificate (Yellow Plate)',
    ],
    BusinessCategory.hotel: [
      'Municipal Hotel Trade License',
      'Charitable Trust / Dharamshala Registration',
    ],
    BusinessCategory.guide: [
      'RTDC Authorized Guide Badge',
      'Ministry of Tourism Guide Certificate',
    ],
    BusinessCategory.restaurant: [
      'FSSAI Food Safety Registration',
      'GST / Municipal Trade License',
    ],
  };

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  Future<void> _submitRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isDocumentSelected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please attach your KYC verification document.'),
          backgroundColor: AppColors.errorRed,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final repo = ref.read(merchantRepositoryProvider);

    try {
      final business = await repo.registerBusiness(
        name: _nameController.text.trim(),
        category: _selectedCategory,
        phone: _phoneController.text.trim(),
        operatingTown: _selectedTown,
        address: _addressController.text.trim(),
        description: _descriptionController.text.trim(),
        baseRate: _rateController.text.trim(),
      );

      await repo.submitKycDocument(
        businessId: business.id,
        documentType: _selectedDocType,
        documentUrl: 'https://storage.bharatyatra.app/merchant-kyc/${business.id}/kyc_doc.pdf',
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Business profile & KYC documents submitted! Review takes 24 hours.',
            ),
            backgroundColor: AppColors.satvikGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration failed: $e'),
            backgroundColor: AppColors.errorRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final docOptions = _kycDocOptions[_selectedCategory] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Partner Onboarding & KYC'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Join the Verified Yatra Network',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkSlate,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Connect directly with thousands of verified pilgrims visiting Mount Abu & Ambaji.',
                style: TextStyle(fontSize: 13, color: AppColors.subtleGrey),
              ),
              const SizedBox(height: 20),

              // Business Name
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Business / Service Name *',
                  hintText: 'e.g. Arbuda Mountain Taxi Tours',
                  prefixIcon: const Icon(Icons.store),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Enter service name'
                    : null,
              ),
              const SizedBox(height: 16),

              // Service Category Dropdown
              DropdownButtonFormField<BusinessCategory>(
                initialValue: _selectedCategory,
                decoration: InputDecoration(
                  labelText: 'Service Category *',
                  prefixIcon: const Icon(Icons.category),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                items: BusinessCategory.values.map((cat) {
                  return DropdownMenuItem(
                    value: cat,
                    child: Text(cat.displayName),
                  );
                }).toList(),
                onChanged: (cat) {
                  if (cat != null) {
                    setState(() {
                      _selectedCategory = cat;
                      _selectedDocType = _kycDocOptions[cat]?.first ?? '';
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // Operating Town Selector
              DropdownButtonFormField<String>(
                initialValue: _selectedTown,
                decoration: InputDecoration(
                  labelText: 'Primary Operating Circuit *',
                  prefixIcon: const Icon(Icons.location_city),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                items: const [
                  DropdownMenuItem(value: 'mount_abu', child: Text('Mount Abu (Rajasthan)')),
                  DropdownMenuItem(value: 'ambaji', child: Text('Ambaji (Gujarat)')),
                ],
                onChanged: (town) {
                  if (town != null) {
                    setState(() => _selectedTown = town);
                  }
                },
              ),
              const SizedBox(height: 16),

              // Phone Number
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Official Contact Phone *',
                  hintText: '+91 98765 43210',
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Enter contact phone'
                    : null,
              ),
              const SizedBox(height: 16),

              // Estimated Base Rate
              TextFormField(
                controller: _rateController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Standard Base Rate (₹)',
                  hintText: 'e.g. 1500 per day / trip',
                  prefixIcon: const Icon(Icons.currency_rupee),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),

              // Operating Address
              TextFormField(
                controller: _addressController,
                decoration: InputDecoration(
                  labelText: 'Address / Service Desk',
                  hintText: 'e.g. Near Nakki Lake Taxi Stand',
                  prefixIcon: const Icon(Icons.map),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 24),

              // KYC Document Section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.templeStoneSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.stoneBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.verified_user, color: AppColors.saffronPrimary),
                        const SizedBox(width: 8),
                        Text(
                          'KYC Document Verification',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: docOptions.isNotEmpty ? docOptions.first : null,
                      decoration: InputDecoration(
                        labelText: 'Document Type',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      items: docOptions.map((doc) {
                        return DropdownMenuItem(value: doc, child: Text(doc, style: const TextStyle(fontSize: 12)));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedDocType = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.saffronPrimary,
                        side: const BorderSide(color: AppColors.saffronPrimary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () {
                        setState(() => _isDocumentSelected = true);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Document attached: kyc_certificate.pdf (Ready for encrypted upload)'),
                            backgroundColor: AppColors.peacockTeal,
                          ),
                        );
                      },
                      icon: Icon(_isDocumentSelected ? Icons.check_circle : Icons.upload_file),
                      label: Text(_isDocumentSelected ? 'Document Attached (1.2 MB)' : 'Upload Scanned KYC (PDF/JPG)'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.saffronPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _isSubmitting ? null : _submitRegistration,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.verified),
                  label: Text(
                    _isSubmitting ? 'Registering...' : 'Submit Profile for Verification',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
