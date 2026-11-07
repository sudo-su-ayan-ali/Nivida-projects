import 'package:flutter/material.dart';
import '../../domain/models/dispute_model.dart';

class DisputeDialog extends StatefulWidget {
  final String bookingId;
  final String businessName;
  final Future<DisputeModel?> Function(String reason, String description) onSubmit;

  const DisputeDialog({
    super.key,
    required this.bookingId,
    required this.businessName,
    required this.onSubmit,
  });

  @override
  State<DisputeDialog> createState() => _DisputeDialogState();
}

class _DisputeDialogState extends State<DisputeDialog> {
  final _formKey = GlobalKey<FormState>();
  String _selectedReason = 'Merchant Absent / Unreachable';
  final _descriptionController = TextEditingController();
  bool _isSubmitting = false;

  final List<String> _reasons = [
    'Merchant Absent / Unreachable',
    'Service Substantially Different from Listing',
    'Overcharging / Forced Extra Fees',
    'Unsanitary or Unsafe Facility',
    'Darshan / Entry Denied with Valid Pass',
    'Other Grievance',
  ];

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmittal() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final res = await widget.onSubmit(_selectedReason, _descriptionController.text.trim());
    setState(() => _isSubmitting = false);

    if (mounted) {
      if (res != null) {
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to lodge dispute. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(Icons.report_problem_outlined, color: theme.colorScheme.error),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Lodge Grievance / Dispute',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Regarding: ${widget.businessName}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedReason,
                decoration: InputDecoration(
                  labelText: 'Primary Reason',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                items: _reasons.map((r) => DropdownMenuItem(value: r, child: Text(r, style: const TextStyle(fontSize: 13)))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedReason = val);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Detailed Explanation',
                  hintText: 'Describe clearly what happened and provide any receipt/ref numbers...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  alignLabelWithHint: true,
                ),
                validator: (val) {
                  if (val == null || val.trim().length < 10) {
                    return 'Please enter at least 10 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.amber.shade900),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Our Pilgrim Support & Grievance desk reviews disputes within 24 business hours. If approved, refunds are processed back to the original payment source.',
                        style: TextStyle(fontSize: 11, color: Colors.amber.shade900),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: Colors.white,
          ),
          onPressed: _isSubmitting ? null : _handleSubmittal,
          child: _isSubmitting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Submit Grievance'),
        ),
      ],
    );
  }
}
