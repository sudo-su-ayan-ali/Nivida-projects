import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/prediction_wallet_controller.dart';

/// Modal sheet to create a new Prediction Moment inside the Moments tab.
class CreatePredictionSheet extends ConsumerStatefulWidget {
  const CreatePredictionSheet({super.key});

  @override
  ConsumerState<CreatePredictionSheet> createState() =>
      _CreatePredictionSheetState();
}

class _CreatePredictionSheetState
    extends ConsumerState<CreatePredictionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _questionCtrl = TextEditingController();
  final _optACtrl = TextEditingController();
  final _optBCtrl = TextEditingController();
  final _optCCtrl = TextEditingController();
  final _entryCtrl = TextEditingController(text: '100');
  int _durationHours = 24;

  @override
  void dispose() {
    _questionCtrl.dispose();
    _optACtrl.dispose();
    _optBCtrl.dispose();
    _optCCtrl.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    final creator = user?.fullName?.isNotEmpty == true
        ? user!.fullName!
        : (user?.email?.split('@').first ?? 'Yatri Creator');
    final entry = int.tryParse(_entryCtrl.text.trim()) ?? 100;

    ref.read(predictionWalletProvider.notifier).createPrediction(
          creatorName: creator,
          question: _questionCtrl.text.trim(),
          optionTexts: [
            _optACtrl.text.trim(),
            _optBCtrl.text.trim(),
            _optCCtrl.text.trim(),
          ],
          entryAmount: entry,
          duration: Duration(hours: _durationHours),
        );

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Prediction Moment published!'),
        backgroundColor: AppColors.satvikGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppColors.stoneBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const Text(
                  'Create Prediction Moment',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkSlate,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _questionCtrl,
                  decoration: InputDecoration(
                    labelText: 'Prediction Question',
                    hintText: 'e.g., How many views will this reel get?',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _optACtrl,
                  decoration: InputDecoration(
                    labelText: 'Option A',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _optBCtrl,
                  decoration: InputDecoration(
                    labelText: 'Option B',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _optCCtrl,
                  decoration: InputDecoration(
                    labelText: 'Option C (Optional)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _entryCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Entry (Points)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _durationHours,
                        decoration: InputDecoration(
                          labelText: 'Duration',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('1 Hour')),
                          DropdownMenuItem(value: 6, child: Text('6 Hours')),
                          DropdownMenuItem(value: 24, child: Text('24 Hours')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _durationHours = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.saffronPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Publish Prediction',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
