/// Represents a sneaker product available in the store.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.subtitle,
    required this.description,
    required this.priceInr,
    required this.imageAsset,
    required this.availableSizes,
  });

  final String id;
  final String name;
  final String brand;
  final String subtitle;
  final String description;
  final int priceInr;
  final String imageAsset;
  final List<int> availableSizes;

  /// Razorpay expects amounts in the smallest currency unit (paise for INR).
  int get priceInPaise => priceInr * 100;

  /// Featured shoe product for the demo store.
  static const Product featuredShoe = Product(
    id: 'shoe_dunk_botanical_001',
    name: 'Dunk Low Botanical Canvas',
    brand: 'Nike',
    subtitle: 'Limited Edition • Floral Jacquard & Hemp',
    description:
        'Crafted with textured cream hemp canvas and vibrant botanical jacquard overlays, '
        'finished with a tumbled black Swoosh and speckled rubber outsole.',
    priceInr: 12000,
    imageAsset: 'assets/images/shoe.jpg',
    availableSizes: [7, 8, 9, 10, 11],
  );
}
