import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/localization/language_selector.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/models/auth_state.dart';
import '../controllers/auth_controller.dart';

class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();

  String _selectedDiet = 'general';
  bool _hasSeniorsOrChildren = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _selectedDiet = user?.dietaryPreference ?? 'general';
    _hasSeniorsOrChildren = user?.hasSeniorsOrChildren ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _onSubmit() {
    if (_formKey.currentState?.validate() ?? false) {
      ref
          .read(authControllerProvider.notifier)
          .completeProfile(
            phone: _phoneController.text.trim(),
            fullName: _nameController.text.trim(),
            homeCity: _cityController.text.trim(),
            dietaryPreference: _selectedDiet,
            hasSeniorsOrChildren: _hasSeniorsOrChildren,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState is AuthLoading;

    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (next is AuthErrorState) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.message),
            backgroundColor: AppColors.errorRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.completeProfileTitle),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: LanguageSelector(isCompact: true),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 20.0,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Text(
                      l10n.completeProfileTitle,
                      style: context.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkSlate,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.completeProfileSubtitle,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: AppColors.subtleGrey,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Pre-filled Full Name
                    Text(
                      l10n.fullNameLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkSlate,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return l10n.invalidNameError;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Pre-filled Email (Read-only verified from Google)
                    Text(
                      l10n.emailLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkSlate,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _emailController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.email_outlined),
                        suffixIcon: Icon(
                          Icons.verified_rounded,
                          color: AppColors.satvikGreen,
                          size: 20,
                        ),
                        fillColor: AppColors.templeStoneSurface,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Mobile Number with +91 Prefix
                    Text(
                      l10n.phoneNumberLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkSlate,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: InputDecoration(
                        prefixIcon: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          margin: const EdgeInsets.only(right: 10),
                          decoration: const BoxDecoration(
                            border: Border(
                              right: BorderSide(
                                color: AppColors.stoneBorder,
                                width: 1,
                              ),
                            ),
                          ),
                          child: const Text(
                            '+91',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkSlate,
                            ),
                          ),
                        ),
                        hintText: l10n.phoneNumberHint,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return l10n.invalidPhoneError;
                        }
                        final clean = value.trim();
                        if (clean.length != 10 ||
                            !RegExp(r'^[6-9]\d{9}$').hasMatch(clean)) {
                          return l10n.invalidPhoneError;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Home City / State
                    Text(
                      l10n.homeCityLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkSlate,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _cityController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.location_city_rounded),
                        hintText: l10n.homeCityHint,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return l10n.invalidCityError;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Dietary Preference Choice Chips
                    Text(
                      l10n.dietaryPreferenceLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkSlate,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _DietChip(
                          label: l10n.dietSatvik,
                          value: 'satvik',
                          selected: _selectedDiet == 'satvik',
                          onSelected: () =>
                              setState(() => _selectedDiet = 'satvik'),
                        ),
                        _DietChip(
                          label: l10n.dietJain,
                          value: 'jain',
                          selected: _selectedDiet == 'jain',
                          onSelected: () =>
                              setState(() => _selectedDiet = 'jain'),
                        ),
                        _DietChip(
                          label: l10n.dietPureVeg,
                          value: 'pure_veg',
                          selected: _selectedDiet == 'pure_veg',
                          onSelected: () =>
                              setState(() => _selectedDiet = 'pure_veg'),
                        ),
                        _DietChip(
                          label: l10n.dietGeneral,
                          value: 'general',
                          selected: _selectedDiet == 'general',
                          onSelected: () =>
                              setState(() => _selectedDiet = 'general'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Senior Citizens / Children Accessibility Toggle
                    Card(
                      child: SwitchListTile.adaptive(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        title: Text(
                          l10n.seniorChildrenLabel,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkSlate,
                          ),
                        ),
                        subtitle: Text(
                          l10n.seniorChildrenSubtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.subtleGrey,
                            height: 1.3,
                          ),
                        ),
                        value: _hasSeniorsOrChildren,
                        activeTrackColor: AppColors.saffronPrimary,
                        onChanged: (val) {
                          setState(() {
                            _hasSeniorsOrChildren = val;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Submit Button
                    AppButton(
                      text: l10n.saveAndContinueButton,
                      isLoading: isLoading,
                      onPressed: _onSubmit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DietChip extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onSelected;

  const _DietChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.saffronPrimary.withAlpha(35),
      checkmarkColor: AppColors.saffronPrimary,
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        color: selected ? AppColors.saffronPrimary : AppColors.darkSlate,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? AppColors.saffronPrimary : AppColors.stoneBorder,
        ),
      ),
    );
  }
}
