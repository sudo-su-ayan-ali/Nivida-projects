import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  String _method = 'UPI';

  @override
  void dispose() {
    _convertCtrl.dispose();
    _withdrawCtrl.dispose();
    super.dispose();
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
                Text(
                  '${state.pointsBalance} pts',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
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
