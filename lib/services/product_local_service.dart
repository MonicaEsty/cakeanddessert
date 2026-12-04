import 'package:sqflite/sqflite.dart';
import '../models/category.dart';
import '../models/discount.dart';
import '../models/product.dart';
import 'local_database_service.dart';

class ProductLocalService {
  final LocalDatabaseService _databaseService =
      LocalDatabaseService.instance;

  Future<void> replaceProducts(
    List<Product> products,
  ) async {
    final db = await _databaseService.database;

    await db.transaction((txn) async {
      await txn.delete('products');

      for (final product in products) {
        await txn.insert(
          'products',
          _productToMap(product),
        );
      }
    });
  }

  Future<List<Product>> getProducts() async {
    final db = await _databaseService.database;

    final rows = await db.query(
      'products',
      orderBy: 'id DESC',
    );

    return rows
        .map(_productFromMap)
        .toList();
  }

  Future<void> saveProduct(
    Product product,
  ) async {
    final db = await _databaseService.database;

    await db.insert(
      'products',
      _productToMap(product),
      conflictAlgorithm:
          ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteProduct(
    int productId,
  ) async {
    final db = await _databaseService.database;

    await db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [productId],
    );
  }

  Map<String, dynamic> _productToMap(
    Product product,
  ) {
    return {
      'id': product.id,
      'name': product.name,
      'slug': product.slug,
      'description': product.description,
      'price': product.price,
      'category': product.category.name,
      'image': product.image,
      'is_featured':
          product.isFeatured ? 1 : 0,
      'discount_percent':
          product.discount?.percent,
    };
  }

  Product _productFromMap(
    Map<String, dynamic> map,
  ) {
    final discountPercent =
        map['discount_percent'] as int?;

    return Product(
      id: map['id'] as int,
      name: map['name'] as String,
      slug: map['slug'] as String,
      description:
          map['description']?.toString() ?? '',
      price: (map['price'] as num).toDouble(),
      image: map['image']?.toString() ?? '',
      isFeatured:
          (map['is_featured'] as int) == 1,
      category: Category(
        id: 0,
        name: map['category'] as String,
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
}