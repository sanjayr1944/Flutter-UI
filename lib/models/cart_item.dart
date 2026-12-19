import 'product.dart';

/// Represents a product line item added to the cart / checkout.
class CartItem {
  const CartItem({
    required this.product,
    required this.selectedSize,
    this.quantity = 1,
  });

  final Product product;
  final int selectedSize;
  final int quantity;

  int get totalInr => product.priceInr * quantity;

  /// Total amount in paise (1 INR = 100 paise) required by Razorpay.
  int get totalPaise => product.priceInPaise * quantity;

  CartItem copyWith({
    int? selectedSize,
    int? quantity,
  }) {
    return CartItem(
      product: product,
      selectedSize: selectedSize ?? this.selectedSize,
      quantity: quantity ?? this.quantity,
    );
  }
}
