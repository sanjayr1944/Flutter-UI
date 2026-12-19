/// Razorpay configuration for intern training & sandbox testing.
///
/// IMPORTANT PRODUCTION NOTE:
/// - `keyId` (publishable key) is safe to include in the mobile client.
/// - `keySecret` MUST NEVER be shipped inside a production Flutter app.
///   In production, your backend server stores `keySecret` to:
///   1. Create Razorpay Orders via `POST https://api.razorpay.com/v1/orders`
///   2. Verify the `razorpay_signature` returned after payment success.
///
/// It is included here strictly for local/sandbox demonstration and teaching.
class RazorpayConfig {
  const RazorpayConfig._();

  static const String keyId = 'rzp_test_TeXmllJ4rV3JQH';
  static const String keySecret = '14lI6fbVDZ6Uv76llq4y5dWX';
  static const String merchantName = 'KicksLab Store';
  static const String currency = 'INR';
}
