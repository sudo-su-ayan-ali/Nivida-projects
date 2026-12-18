/// Failure types for error handling in Bharat Yatra.
abstract class Failure {
  final String message;
  const Failure(this.message);

  @override
  String toString() => message;
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);

  factory AuthFailure.invalidPhoneNumber() =>
      const AuthFailure('Please enter a valid 10-digit Indian mobile number.');

  factory AuthFailure.invalidOtp() =>
      const AuthFailure('Please enter a valid 6-digit OTP code.');

  factory AuthFailure.networkError() => const AuthFailure(
    'Network error. Please check your internet connection.',
  );

  factory AuthFailure.serverError([String? detail]) =>
      AuthFailure(detail ?? 'Authentication service error. Please try again.');
}
