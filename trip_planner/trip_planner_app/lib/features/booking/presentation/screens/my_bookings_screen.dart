import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/booking_model.dart';
import '../controllers/booking_controller.dart';
import '../widgets/dispute_dialog.dart';

class MyBookingsScreen extends ConsumerStatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  ConsumerState<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends ConsumerState<MyBookingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _getStatusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.confirmed:
        return Colors.green.shade700;
      case BookingStatus.pendingPayment:
        return Colors.orange.shade800;
      case BookingStatus.cancelled:
        return Colors.red.shade700;
      case BookingStatus.refunded:
        return Colors.purple.shade700;
      case BookingStatus.completed:
        return Colors.teal.shade700;
      default:
        return Colors.grey.shade600;
    }
  }

  void _showCancellationConfirmation(BuildContext context, BookingModel booking) {
    final now = DateTime.now();
    final parts = booking.serviceTime.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 12 : 12;
    final min = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final serviceDateTime = DateTime(
      booking.serviceDate.year,
      booking.serviceDate.month,
      booking.serviceDate.day,
      hour,
      min,
    );

    final hoursLeft = serviceDateTime.difference(now).inMinutes / 60.0;
    double refundPercent = 0.0;
    if (hoursLeft >= 24.0) {
      refundPercent = 100.0;
    } else if (hoursLeft >= 12.0) {
      refundPercent = 50.0;
    } else {
      refundPercent = 0.0;
    }

    final refundEst = (booking.totalAmount * (refundPercent / 100.0)).toStringAsFixed(0);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Booking?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to cancel your reservation with ${booking.businessName}?'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: refundPercent > 0 ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: refundPercent > 0 ? Colors.green.shade200 : Colors.red.shade200,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Time to service: ${hoursLeft.toStringAsFixed(1)} hours remaining',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Refund Tier: ${refundPercent.toStringAsFixed(0)}% (₹$refundEst back)',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: refundPercent > 0 ? Colors.green.shade900 : Colors.red.shade900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hoursLeft >= 24
                        ? 'Full 100% refund as per >24h sacred pilgrimage guarantee.'
                        : hoursLeft >= 12
                            ? '50% refund applied for cancellation between 12-24 hours.'
                            : 'No refund eligible within 12 hours of scheduled slot.',
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Keep Booking'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final result = await ref.read(bookingControllerProvider.notifier).cancelBooking(
                    bookingId: booking.id,
                    reason: 'Pilgrim cancellation through app',
                  );
              if (context.mounted && result != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Reservation cancelled. Refund: ₹${result['refund_amount'] ?? 0}'),
                    backgroundColor: Colors.orange.shade800,
                  ),
                );
              }
            },
            child: const Text('Confirm Cancel'),
          ),
        ],
      ),
    );
  }

  void _openDisputeModal(BuildContext dialogContext, BookingModel booking) async {
    final submitted = await showDialog<bool>(
      context: dialogContext,
      builder: (ctx) => DisputeDialog(
        bookingId: booking.id,
        businessName: booking.businessName,
        onSubmit: (reason, desc) async {
          return await ref.read(bookingControllerProvider.notifier).submitDispute(
                bookingId: booking.id,
                reason: reason,
                description: desc,
              );
        },
      ),
    );

    if (!mounted || submitted != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Grievance lodged successfully. Tracking Ticket generated.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookingState = ref.watch(bookingControllerProvider);
    final theme = Theme.of(context);

    final activeBookings = bookingState.myBookings.where((b) {
      return b.status == BookingStatus.confirmed || b.status == BookingStatus.pendingPayment;
    }).toList();

    final historyBookings = bookingState.myBookings.where((b) {
      return b.status == BookingStatus.completed ||
          b.status == BookingStatus.cancelled ||
          b.status == BookingStatus.refunded;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings & Passes'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'Active (${activeBookings.length})'),
            Tab(text: 'History (${historyBookings.length})'),
          ],
        ),
      ),
      body: bookingState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildBookingList(activeBookings, isActiveTab: true, theme: theme),
                _buildBookingList(historyBookings, isActiveTab: false, theme: theme),
              ],
            ),
    );
  }

  Widget _buildBookingList(List<BookingModel> bookings, {required bool isActiveTab, required ThemeData theme}) {
    if (bookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActiveTab ? Icons.confirmation_number_outlined : Icons.history_toggle_off,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                isActiveTab ? 'No active bookings' : 'No past bookings history',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                isActiveTab
                    ? 'Explore hotels, darshan slots, guides, or satvik dining to book your spiritual trip.'
                    : 'Completed and cancelled bookings will be archived here.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        final b = bookings[index];
        final statusColor = _getStatusColor(b.status);

        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        b.businessName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        b.status.name.toUpperCase(),
                        style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  b.serviceName,
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Divider(height: 20),
                Row(
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      '${b.serviceDate.day}/${b.serviceDate.month}/${b.serviceDate.year} at ${b.serviceTime}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const Spacer(),
                    Icon(Icons.group_outlined, size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 4),
                    Text('${b.passengerCount} Guests', style: const TextStyle(fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total: ₹${b.totalAmount.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    if (b.refundAmount > 0)
                      Text(
                        'Refunded: ₹${b.refundAmount.toStringAsFixed(0)}',
                        style: TextStyle(fontSize: 13, color: Colors.purple.shade700, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
                if (b.specialRequests != null && b.specialRequests!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Note: ${b.specialRequests}',
                    style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey.shade700),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (isActiveTab && b.status == BookingStatus.confirmed) ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showCancellationConfirmation(context, b),
                          icon: const Icon(Icons.cancel_outlined, size: 16),
                          label: const Text('Cancel'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red.shade700,
                            side: BorderSide(color: Colors.red.shade300),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () => _openDisputeModal(context, b),
                        icon: const Icon(Icons.shield_outlined, size: 16),
                        label: const Text('Help / Grievance'),
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
