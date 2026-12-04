import 'category.dart';
import 'discount.dart';

class Product {
  final int id;
  final String name;
  final String slug;
  final String description;
  final double price;
  final String image;
  final bool isFeatured;
  final Category category;
  final Discount? discount;

  const Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.price,
    required this.image,
    required this.isFeatured,
    required this.category,
    this.discount,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final discountPercent =
        (json['discount_percent'] as num?)?.toInt();

    return Product(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      price: double.tryParse(json['price'].toString()) ?? 0,
      image: json['image']?.toString() ?? '',
      isFeatured:
          json['is_featured'] == true ||
          json['is_featured'] == 1,
      category: Category(
        id: 0,
        name: json['category']?.toString() ?? 'Lainnya',
      ),
      discount: discountPercent != null &&
              discountPercent > 0
          ? Discount(
              id: 0,
              title: 'Promo',
              description: '',
              percent: discountPercent,
              bannerImage: '',
              startDate: DateTime(2026, 1, 1),
              endDate: DateTime(2099, 12, 31),
              status: 'active',
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'category': category.name,
      'image': image.isEmpty ? null : image,
      'is_featured': isFeatured,
      'discount_percent': discount?.percent,
    };
  }

  double get finalPrice {
    if (discount != null) {
      return price * (100 - discount!.percent) / 100;
    }

    return price;
  }
}