class RazorpayPaymentResult {
  final bool success;
  final bool demoMode;
  final String? paymentId;
  final String? orderId;
  final String? signature;
  final String? errorMessage;

  const RazorpayPaymentResult({
    required this.success,
    this.demoMode = false,
    this.paymentId,
    this.orderId,
    this.signature,
    this.errorMessage,
  });
}

Future<RazorpayPaymentResult> openRazorpayCheckout({
  required String keyId,
  required int amountInPaise,
  required String courseTitle,
  required String customerName,
  required String customerEmail,
  required String preferredMethod,
}) async {
  if (keyId.trim().isEmpty) {
    return const RazorpayPaymentResult(success: true, demoMode: true);
  }
  // Non-web platforms fall back to demo confirmation unless native SDK is wired.
  return const RazorpayPaymentResult(success: true, demoMode: true);
}
