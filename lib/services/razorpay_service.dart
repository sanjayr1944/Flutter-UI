import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../config/razorpay_config.dart';

/// Service encapsulating Razorpay helper operations for sandbox training.
class RazorpayService {
  const RazorpayService._();

  static final Uri _ordersUri = Uri.parse('https://api.razorpay.com/v1/orders');

  /// Formats an integer INR amount with Indian-style thousands separators
  /// (e.g. `12000` -> `₹12,000`, `120000` -> `₹1,20,000`).
  static String formatInr(int amountInr) {
    final str = amountInr.toString();
    if (str.length <= 3) return '₹$str';

    final lastThree = str.substring(str.length - 3);
    var remaining = str.substring(0, str.length - 3);
    final groups = <String>[];
    while (remaining.length > 2) {
      groups.insert(0, remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) {
      groups.insert(0, remaining);
    }
    return '₹${groups.join(',')},$lastThree';
  }

  /// Creates a Razorpay Order using Basic Auth (`keyId:keySecret`).
  ///
  /// In production, this call MUST happen on your backend server so `keySecret`
  /// is never exposed in the client binary.
  static Future<String> createOrder({
    required int amountInPaise,
    required String receipt,
    http.Client? client,
  }) async {
    final httpClient = client ?? http.Client();
    final basicAuth = base64Encode(
      utf8.encode('${RazorpayConfig.keyId}:${RazorpayConfig.keySecret}'),
    );

    try {
      final response = await httpClient.post(
        _ordersUri,
        headers: {
          'Authorization': 'Basic $basicAuth',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'amount': amountInPaise,
          'currency': RazorpayConfig.currency,
          'receipt': receipt,
          'payment_capture': 1,
        }),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final orderId = data['id'] as String?;
        if (orderId != null && orderId.isNotEmpty) {
          return orderId;
        }
        throw Exception('Razorpay order response did not contain an id.');
      }

      throw Exception(
        'Failed to create Razorpay order (${response.statusCode}): ${response.body}',
      );
    } finally {
      if (client == null) {
        httpClient.close();
      }
    }
  }

  /// Verifies the payment signature using HMAC-SHA256:
  /// `HMAC_SHA256("$orderId|$paymentId", keySecret) == signature`.
  ///
  /// In production, this verification MUST happen on your backend server.
  static bool verifySignature({
    required String orderId,
    required String paymentId,
    required String signature,
    String secret = RazorpayConfig.keySecret,
  }) {
    if (orderId.isEmpty || paymentId.isEmpty || signature.isEmpty) {
      return false;
    }
    final payload = utf8.encode('$orderId|$paymentId');
    final hmac = Hmac(sha256, utf8.encode(secret));
    final expected = hmac.convert(payload).toString();
    return expected == signature;
  }
}
