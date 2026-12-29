import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/mock_data.dart';
import 'package:shikshahub/services/api_config_repository.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/utils/razorpay_checkout.dart';
import '../../theme/app_theme.dart';

/// Checkout modal shown when "Enroll Now" is clicked.
class CheckoutSheet extends StatefulWidget {
  final String courseId;
  final NavigationStore app;
  final CourseSessionStore app2;
  const CheckoutSheet({super.key, required this.courseId, required this.app, required this.app2});

  @override
  State<CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<CheckoutSheet> {
  String _paymentMethod = 'upi';
  bool _processing = false;

  @override
  Widget build(BuildContext context) {
    final course = findCourse(widget.courseId);
    if (course == null) return const SizedBox.shrink();
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.ink.withAlpha(30),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(course.gradient[0]), Color(course.gradient[1])],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(course.emoji, style: const TextStyle(fontSize: 24)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Checkout',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                        ),
                      ),
                      Text(
                        course.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: widget.app2.closeCheckout,
                  icon: const Icon(Icons.close_rounded, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle('Order Summary'),
                const SizedBox(height: 10),
                _summaryRow('Course Price', formatINR(course.originalPrice ?? course.price)),
                if (course.originalPrice != null) ...[
                  _summaryRow('Discount', '-${formatINR(course.originalPrice! - course.price)}', isPositive: true),
                ],
                _summaryRow('Platform Fee', '₹0', isPositive: true),
                Divider(color: AppTheme.ink.withAlpha(10), height: 24),
                _summaryRow('Total Payable', formatINR(course.price), isBold: true),
                const SizedBox(height: 20),
                _sectionTitle('Payment Method'),
                const SizedBox(height: 10),
                _paymentOption('upi', 'UPI', 'Pay via GPay, PhonePe, Paytm', Icons.account_balance_wallet_outlined),
                _paymentOption('card', 'Credit / Debit Card', 'Visa, Mastercard, RuPay', Icons.credit_card_outlined),
                _paymentOption('netbanking', 'Net Banking', 'All major banks', Icons.account_balance_outlined),
                const SizedBox(height: 20),
                _sectionTitle('Account Details'),
                const SizedBox(height: 10),
                ..._accountInfoRows(),
                const SizedBox(height: 24),
                if (_processing)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.coral.withAlpha(10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.coral),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Processing payment securely...',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.coral,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: _process,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    icon: const Icon(Icons.lock_outline, size: 18),
                    label: Text('Pay ${formatINR(course.price)} & Enroll'),
                  ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.shield_outlined, size: 12, color: AppTheme.muted),
                    const SizedBox(width: 4),
                    Text(
                      '256-bit encrypted · Instant access on success',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  (String, String) _resolveCustomer() {
    String name = 'Student';
    String email = 'student@vrlearners.edu';
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final metaName = user?.userMetadata?['full_name'] as String?;
      if (metaName != null && metaName.trim().isNotEmpty) {
        name = metaName.trim();
      } else if (user?.email != null && user!.email!.contains('@')) {
        name = user.email!.split('@').first;
      }
      if (user?.email != null) {
        email = user!.email!;
      }
    } catch (_) {}
    return (name, email);
  }

  void _process() async {
    final course = findCourse(widget.courseId);
    if (course == null) return;

    setState(() => _processing = true);
    final (name, email) = _resolveCustomer();
    final keyId = await ApiConfigRepository.fetchPublicGatewayKey('razorpay');

    final payment = await openRazorpayCheckout(
      keyId: keyId,
      amountInPaise: course.price * 100,
      courseTitle: course.title,
      customerName: name,
      customerEmail: email,
      preferredMethod: _paymentMethod,
    );

    if (!mounted) return;
    if (!payment.success) {
      setState(() => _processing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(payment.errorMessage ?? 'Payment cancelled.'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    bool backendVerified = true;
    bool isSignedIn = false;
    try {
      final client = Supabase.instance.client;
      isSignedIn = client.auth.currentUser != null;
      if (isSignedIn) {
        final paymentId = payment.paymentId ??
            'demo_${DateTime.now().millisecondsSinceEpoch}';
        final res = await client.functions.invoke(
          'verify-razorpay-payment',
          body: {
            'razorpay_payment_id': paymentId,
            'razorpay_order_id': payment.orderId,
            'razorpay_signature': payment.signature,
            'course_id': course.id,
            'amount_paise': course.price * 100,
          },
        );
        final data = res.data is Map ? res.data as Map : const {};
        backendVerified = data['verified'] == true;
      }
    } catch (_) {
      if (isSignedIn) {
        backendVerified = false;
      }
    }

    if (!mounted) return;
    if (!backendVerified) {
      setState(() => _processing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Payment verification failed on server. Please contact support.',
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _processing = false);
    widget.app2.completeCheckout();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                payment.demoMode
                    ? 'Enrolled successfully! (Razorpay test mode)'
                    : 'Payment verified (${payment.paymentId})! Enrolled successfully.',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: AppTheme.emerald,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppTheme.muted,
        letterSpacing: 0.05,
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isBold = false, bool isPositive = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: isBold ? 16 : 14,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: isBold ? AppTheme.ink : AppTheme.inkSoft,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: isBold ? 18 : 14,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              color: isPositive
                  ? AppTheme.emerald
                  : isBold
                      ? AppTheme.coral
                      : AppTheme.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentOption(String code, String title, String subtitle, IconData icon) {
    final active = _paymentMethod == code;
    return InkWell(
      onTap: () => setState(() => _paymentMethod = code),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: active ? AppTheme.coral.withAlpha(8) : AppTheme.cream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? AppTheme.coral : AppTheme.ink.withAlpha(10),
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: active ? AppTheme.coral : Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 20, color: active ? Colors.white : AppTheme.inkSoft),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              active ? Icons.radio_button_checked : Icons.radio_button_off,
              color: active ? AppTheme.coral : AppTheme.muted,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _accountInfoRows() {
    String name = 'Student';
    String email = 'Signed-in account';
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final metaName = user?.userMetadata?['full_name'] as String?;
      if (metaName != null && metaName.trim().isNotEmpty) {
        name = metaName.trim();
      } else if (user?.email != null && user!.email!.contains('@')) {
        name = user.email!.split('@').first;
      }
      if (user?.email != null) {
        email = user!.email!;
      }
    } catch (_) {}
    return [
      _infoRow('Name', name),
      _infoRow('Email', email),
    ];
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: AppTheme.muted,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.ink,
            ),
          ),
        ],
      ),
    );
  }
}
