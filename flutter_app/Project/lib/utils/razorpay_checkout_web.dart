import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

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

@JS('Razorpay')
external JSFunction? get _razorpayConstructor;

Future<RazorpayPaymentResult> openRazorpayCheckout({
  required String keyId,
  required int amountInPaise,
  required String courseTitle,
  required String customerName,
  required String customerEmail,
  required String preferredMethod,
}) {
  if (keyId.trim().isEmpty || _razorpayConstructor == null) {
    return Future.value(const RazorpayPaymentResult(success: true, demoMode: true));
  }

  final completer = Completer<RazorpayPaymentResult>();

  final options = JSObject()
    ..['key'] = keyId.toJS
    ..['amount'] = amountInPaise.toJS
    ..['currency'] = 'INR'.toJS
    ..['name'] = 'VRLearners (ShikshaHub)'.toJS
    ..['description'] = courseTitle.toJS
    ..['prefill'] = (JSObject()
      ..['name'] = customerName.toJS
      ..['email'] = customerEmail.toJS
      ..['method'] = preferredMethod.toJS)
    ..['theme'] = (JSObject()..['color'] = '#0F172A'.toJS)
    ..['modal'] = (JSObject()
      ..['ondismiss'] = (() {
        if (!completer.isCompleted) {
          completer.complete(
            const RazorpayPaymentResult(
              success: false,
              errorMessage: 'Payment cancelled.',
            ),
          );
        }
      }).toJS)
    ..['handler'] = ((JSObject response) {
      if (!completer.isCompleted) {
        final paymentId =
            (response['razorpay_payment_id'] as JSString?)?.toDart;
        final orderId = (response['razorpay_order_id'] as JSString?)?.toDart;
        final signature =
            (response['razorpay_signature'] as JSString?)?.toDart;
        completer.complete(
          RazorpayPaymentResult(
            success: true,
            paymentId: paymentId,
            orderId: orderId,
            signature: signature,
          ),
        );
      }
    }).toJS;

  try {
    final instance = _razorpayConstructor!.callAsConstructor<JSObject>(options);
    instance.callMethod('on'.toJS, 'payment.failed'.toJS, ((JSObject resp) {
      if (!completer.isCompleted) {
        final err = resp['error'] as JSObject?;
        final desc = (err?['description'] as JSString?)?.toDart ?? 'Payment failed.';
        completer.complete(
          RazorpayPaymentResult(success: false, errorMessage: desc),
        );
      }
    }).toJS);
    instance.callMethod('open'.toJS);
  } catch (e) {
    if (!completer.isCompleted) {
      completer.complete(
        RazorpayPaymentResult(success: false, errorMessage: e.toString()),
      );
    }
  }

  return completer.future;
}
