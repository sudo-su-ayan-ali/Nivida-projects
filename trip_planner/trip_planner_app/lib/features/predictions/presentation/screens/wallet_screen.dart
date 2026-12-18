import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../controllers/prediction_wallet_controller.dart';

/// In-app Points/Coins Wallet, Conversion & Withdrawal History screen.
class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  final _convertCtrl = TextEditingController(text: '100');
  final _withdrawCtrl = TextEditingController(text: '100');
  final _upiAmountCtrl = TextEditingController(text: '100');
  final _upiIdCtrl = TextEditingController();
  final _upiRefCtrl = TextEditingController();
  bool _isProcessingUpi = false;
  String _method = 'UPI';

  @override
  void dispose() {
    _convertCtrl.dispose();
    _withdrawCtrl.dispose();
    _upiAmountCtrl.dispose();
    _upiIdCtrl.dispose();
    _upiRefCtrl.dispose();
    super.dispose();
  }

  Future<void> _launchUpiIntent() async {
    final amount = double.tryParse(_upiAmountCtrl.text.trim()) ?? 0;
    if (amount < PredictionWalletController.minUpiTopUpInr) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimum UPI top-up is ₹10.'),
          backgroundColor: AppColors.errorRed,
        ),
      );
      return;
    }
    final upiUri = Uri.parse(
      'upi://pay?pa=bharatyatra@upi&pn=Bharat%20Yatra&am=${amount.toStringAsFixed(2)}&cu=INR&tn=Yatra%20Points%20TopUp',
    );
    await launchUrl(upiUri, mode: LaunchMode.externalApplication);
  }

  Future<void> _submitUpiTopUp(PredictionWalletController controller) async {
    if (_isProcessingUpi) return;
    final amount = double.tryParse(_upiAmountCtrl.text.trim()) ?? 0;
    final ref = _upiRefCtrl.text.trim().isNotEmpty
        ? _upiRefCtrl.text.trim()
        : 'UPI${DateTime.now().millisecondsSinceEpoch}';

    setState(() => _isProcessingUpi = true);
    final err = await controller.topUpWithUpi(
      amountInr: amount,
      upiVpa: _upiIdCtrl.text,
      upiTxnRef: ref,
    );
    if (!mounted) return;
    setState(() => _isProcessingUpi = false);

    if (err == null) {
      _upiRefCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Added ${(amount * PredictionWalletController.pointsPerInr).round()} pts via UPI!',
          ),
          backgroundColor: AppColors.satvikGreen,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.errorRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(predictionWalletProvider);
    final controller = ref.read(predictionWalletProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.templeStoneSurface,
      appBar: AppBar(
        title: const Text('Yatra Wallet & Rewards'),
        backgroundColor: AppColors.pureWhite,
        elevation: 0.5,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Balance Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppColors.saffronPrimary,
                  AppColors.marigoldSecondary,
                ],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Available Points / Coins',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 4),
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: state.pointsBalance),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (_, value, _) => Text(
                    '$value pts (₹$value)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Withdrawable: ₹${state.withdrawableInr.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Total Earned: ${state.totalEarnedPoints} pts',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Add Points via UPI
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.qr_code_2_rounded,
                          color: AppColors.saffronPrimary),
                      SizedBox(width: 8),
                      Text(
                        'Add Points via UPI (₹1 = ${PredictionWalletController.pointsPerInr} pts)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkSlate,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [50, 100, 500].map((amt) {
                      final pts = amt * PredictionWalletController.pointsPerInr;
                      return ActionChip(
                        label: Text('₹$amt ($pts pts)'),
                        onPressed: () {
                          setState(() => _upiAmountCtrl.text = '$amt');
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _upiAmountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Amount (INR)',
                      prefixText: '₹ ',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _upiIdCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Your UPI ID',
                      hintText: 'e.g. yatri@okicici or 9876543210@ybl',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _upiRefCtrl,
                    decoration: const InputDecoration(
                      labelText: 'UPI Reference / UTR (optional in sandbox)',
                      hintText: 'Auto-generated if left blank',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _launchUpiIntent,
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: const Text('Pay in UPI App'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isProcessingUpi
                              ? null
                              : () => _submitUpiTopUp(controller),
                          child: _isProcessingUpi
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Verify & Credit'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Convert Points -> INR
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Convert Points to Money (${PredictionWalletController.pointsPerInr} pts = ₹1)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkSlate,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _convertCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Points',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () {
                          final pts = int.tryParse(_convertCtrl.text.trim()) ?? 0;
                          final err = controller.convertPointsToInr(pts);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(err ?? 'Converted $pts pts!'),
                              backgroundColor: err != null
                                  ? AppColors.errorRed
                                  : AppColors.satvikGreen,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.saffronPrimary,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Convert'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Request Withdrawal
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Request Withdrawal (Min ₹100)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkSlate,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _withdrawCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Amount (₹)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<String>(
                        value: _method,
                        items: const [
                          DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                          DropdownMenuItem(value: 'Bank', child: Text('Bank')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _method = v);
                        },
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          final amt =
                              double.tryParse(_withdrawCtrl.text.trim()) ?? 0;
                          final err = controller.requestWithdrawal(amt, _method);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                err ?? 'Withdrawal of ₹$amt requested via $_method',
                              ),
                              backgroundColor: err != null
                                  ? AppColors.errorRed
                                  : AppColors.satvikGreen,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.peacockTeal,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Withdraw'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Transaction History
          const Text(
            'Transaction History',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: AppColors.darkSlate,
            ),
          ),
          const SizedBox(height: 8),
          ...state.transactions.map(
            (tx) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                leading: Icon(
                  tx.pointsDelta >= 0
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  color: tx.pointsDelta >= 0
                      ? AppColors.satvikGreen
                      : AppColors.saffronPrimary,
                ),
                title: Text(
                  tx.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  tx.pointsDelta != 0
                      ? '${tx.pointsDelta > 0 ? '+' : ''}${tx.pointsDelta} pts'
                      : '${tx.inrDelta > 0 ? '+' : ''}₹${tx.inrDelta.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: tx.pointsDelta >= 0 && tx.inrDelta >= 0
                        ? AppColors.satvikGreen
                        : AppColors.darkSlate,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
