import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../predictions/presentation/controllers/prediction_wallet_controller.dart';
import '../controllers/booking_controller.dart';

class BookingCheckoutScreen extends ConsumerStatefulWidget {
  final String businessId;
  final String businessName;
  final String serviceName;
  final String bookingType;
  final double basePrice;

  const BookingCheckoutScreen({
    super.key,
    required this.businessId,
    required this.businessName,
    required this.serviceName,
    this.bookingType = 'service',
    this.basePrice = 1200.0,
  });

  @override
  ConsumerState<BookingCheckoutScreen> createState() => _BookingCheckoutScreenState();
}

class _BookingCheckoutScreenState extends ConsumerState<BookingCheckoutScreen> {
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 0);
  int _guestCount = 1;
  final _specialRequestsController = TextEditingController();

  String _selectedPaymentMethod = 'upi_gpay'; // upi_gpay, upi_phonepe, netbanking, card
  bool _isProcessing = false;

  @override
  void dispose() {
    _specialRequestsController.dispose();
    super.dispose();
  }

  double get _totalPrice => widget.basePrice * _guestCount;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _processPaymentAndConfirm() async {
    setState(() => _isProcessing = true);

    final timeString =
        '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}';

    final controller = ref.read(bookingControllerProvider.notifier);

    // 1. Create reservation (with atomic concurrency lock)
    final reservation = await controller.createReservation(
      businessId: widget.businessId,
      businessName: widget.businessName,
      serviceName: widget.serviceName,
      bookingType: widget.bookingType,
      serviceDate: _selectedDate,
      serviceTime: timeString,
      guestCount: _guestCount,
      totalAmount: _totalPrice,
      specialRequests: _specialRequestsController.text.trim(),
    );

    if (reservation == null) {
      final errMsg = ref.read(bookingControllerProvider).errorMessage ??
          'Reservation hold failed. Capacity may be fully booked for this slot.';
      setState(() => _isProcessing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errMsg),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // 2. Process via Yatra Wallet Points (1 pt = ₹1) or Razorpay Test/Live Gateway
    if (!mounted) return;
    bool? paymentSuccess;
    String payIdPrefix = 'pay';
    String? createdOrderId;

    if (_selectedPaymentMethod == 'yatra_wallet') {
      final neededPts = _totalPrice.round();
      final err = await ref.read(predictionWalletProvider.notifier).spendPoints(
            points: neededPts,
            description: 'Booking: ${widget.serviceName} (${widget.businessName})',
          );
      if (err != null) {
        if (mounted) {
          setState(() => _isProcessing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err), backgroundColor: Colors.red),
          );
        }
        return;
      }
      paymentSuccess = true;
      payIdPrefix = 'wallet_pay';
    } else {
      try {
        final orderRes = await Supabase.instance.client.functions.invoke(
          'create-razorpay-order',
          body: {
            'booking_id': reservation.id,
            'amount_inr': _totalPrice,
            'purpose': 'booking',
          },
        );
        if (orderRes.data is Map) {
          createdOrderId = (orderRes.data as Map)['order_id'] as String?;
        }
      } catch (_) {}
      if (!mounted) return;
      paymentSuccess =
          await _showRazorpaySimulatedSheet(reservation.id, _totalPrice);
    }

    if (paymentSuccess == true) {
      final fakePayId =
          '${payIdPrefix}_${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
      final fakeOrderId = createdOrderId ??
          'order_${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';

      if (_selectedPaymentMethod != 'yatra_wallet') {
        try {
          await Supabase.instance.client.functions.invoke(
            'verify-razorpay-payment',
            body: {
              'razorpay_order_id': fakeOrderId,
              'razorpay_payment_id': fakePayId,
              'razorpay_signature': 'sandbox_test_sig',
            },
          );
        } catch (_) {}
      }

      final confirmed = await controller.confirmBookingWithPayment(
        bookingId: reservation.id,
        razorpayPaymentId: fakePayId,
        razorpayOrderId: fakeOrderId,
      );

      setState(() => _isProcessing = false);

      if (mounted && confirmed) {
        _showSuccessDialog(reservation.id);
      }
    } else {
      setState(() => _isProcessing = false);
    }
  }

  Future<bool?> _showRazorpaySimulatedSheet(String bookingId, double amount) {
    return showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0C2340),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Razorpay',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ],
              ),
              const Divider(height: 24),
              Text(
                'Amount to Pay: ₹${amount.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text('Merchant: ${widget.businessName}', style: TextStyle(color: Colors.grey.shade700)),
              if (_selectedPaymentMethod.startsWith('upi_')) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.qr_code_2_rounded,
                        size: 110,
                        color: Color(0xFF0C2340),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Scan QR with any UPI App',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        'UPI ID: bharatyatra@upi • ₹${amount.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.security, color: Color(0xFF0C2340), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Paying via ${_getPaymentLabel(_selectedPaymentMethod)} with 256-bit encryption.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0C2340),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text('Approve & Pay ₹${amount.toStringAsFixed(0)}'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSuccessDialog(String bookingId) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green.shade600, size: 28),
            const SizedBox(width: 8),
            const Text('Booking Confirmed!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your reservation at ${widget.businessName} has been secured.'),
            const SizedBox(height: 8),
            Text(
              'Booking ID: $bookingId',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade800, fontSize: 13),
            ),
            const SizedBox(height: 6),
            const Text(
              'Instant confirmation SMS & in-app pass have been issued. You can manage or cancel this anytime in My Bookings.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.go('/bookings');
            },
            child: const Text('View in My Bookings'),
          ),
        ],
      ),
    );
  }

  String _getPaymentLabel(String key) {
    switch (key) {
      case 'upi_gpay':
        return 'Google Pay (UPI)';
      case 'upi_phonepe':
        return 'PhonePe / Paytm (UPI)';
      case 'netbanking':
        return 'NetBanking (All Major Indian Banks)';
      case 'card':
        return 'Credit / Debit Card (Visa, RuPay, Mastercard)';
      default:
        return 'UPI';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirm & Checkout'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service Summary Card
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.businessName,
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.serviceName,
                      style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600),
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Base Fare per person:'),
                        Text('₹${widget.basePrice.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Date & Time Selection
            Text('Schedule Service', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text('${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.access_time, size: 18),
                    label: Text(_selectedTime.format(context)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Guests Count
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Guests / Attendees', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    IconButton.outlined(
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: _guestCount > 1 ? () => setState(() => _guestCount--) : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text('$_guestCount', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                    IconButton.outlined(
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: _guestCount < 10 ? () => setState(() => _guestCount++) : null,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Special requests
            TextFormField(
              controller: _specialRequestsController,
              decoration: InputDecoration(
                labelText: 'Special Requests / Notes (Optional)',
                hintText: 'e.g. Ground floor preference, Jain meal preparation...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 24),

            // Payment Options
            Text('Select Payment Method', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Builder(
              builder: (context) {
                final walletPts =
                    ref.watch(predictionWalletProvider).pointsBalance;
                return _buildPaymentOption(
                  'yatra_wallet',
                  'Yatra Wallet Points ($walletPts pts • 1 pt = ₹1)',
                  Icons.stars_rounded,
                );
              },
            ),
            _buildPaymentOption('upi_gpay', 'Google Pay (UPI)', Icons.account_balance_wallet_outlined),
            _buildPaymentOption('upi_phonepe', 'PhonePe / Paytm (UPI)', Icons.phone_android_outlined),
            _buildPaymentOption('netbanking', 'NetBanking (SBI, HDFC, ICICI, etc.)', Icons.account_balance_outlined),
            _buildPaymentOption('card', 'Credit / Debit Card', Icons.credit_card_outlined),

            const SizedBox(height: 24),

            // Price Breakdown
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Subtotal ($_guestCount guest${_guestCount > 1 ? 's' : ''})'),
                      Text('₹${_totalPrice.toStringAsFixed(0)}'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Pilgrimage Convenience Fee'),
                      Text('₹0 (Waived)', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Payable', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(
                        '₹${_totalPrice.toStringAsFixed(0)}',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: theme.colorScheme.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isProcessing ? null : _processPaymentAndConfirm,
                child: _isProcessing
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                          SizedBox(width: 12),
                          Text('Locking reservation...'),
                        ],
                      )
                    : Text(
                        'Pay & Confirm Booking (₹${_totalPrice.toStringAsFixed(0)})',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption(String value, String title, IconData icon) {
    final isSelected = _selectedPaymentMethod == value;
    final primaryColor = Theme.of(context).colorScheme.primary;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _selectedPaymentMethod = value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? primaryColor : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 12),
            Icon(icon, color: primaryColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
