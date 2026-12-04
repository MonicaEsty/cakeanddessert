import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/product.dart';
import '../services/pending_operation_service.dart';
import '../services/product_api_service.dart';
import '../services/product_local_service.dart';
import '../services/token_storage_service.dart';

class ProductRepository {
  final ProductApiService _apiService;
  final ProductLocalService _localService;
  final PendingOperationService _pendingService;
  final TokenStorageService _tokenStorageService;

  ProductRepository({
    ProductApiService? apiService,
    ProductLocalService? localService,
    PendingOperationService? pendingService,
    TokenStorageService? tokenStorageService,
  })  : _apiService = apiService ?? ProductApiService(),
        _localService = localService ?? ProductLocalService(),
        _pendingService =
            pendingService ?? PendingOperationService(),
        _tokenStorageService =
            tokenStorageService ?? TokenStorageService();

  Future<List<Product>> getProducts() async {
    // Kalau masih ada perubahan offline, coba sinkronkan dulu
    // sebelum data server menggantikan cache lokal.
    final pendingCount =
        await _pendingService.countPendingOperations();

    if (pendingCount > 0) {
      await syncPendingOperations();

      final remainingPending =
          await _pendingService.countPendingOperations();

      // Kalau masih ada pending, pertahankan data lokal
      // supaya perubahan offline tidak menghilang.
      if (remainingPending > 0) {
        return _getCachedProducts();
      }
    }

    try {
      final products = await _apiService
          .getProducts()
          .timeout(
            const Duration(seconds: 10),
          );

      await _localService.replaceProducts(products);

      return products;
    } on SocketException {
      return _getCachedProducts();
    } on http.ClientException {
      return _getCachedProducts();
    } on TimeoutException {
      return _getCachedProducts();
    } on ApiServerException {
      return _getCachedProducts();
    }
  }

  Future<List<Product>> _getCachedProducts() async {
    final products = await _localService.getProducts();

    if (products.isEmpty) {
      throw Exception(
        'Tidak ada koneksi internet dan belum ada data tersimpan.',
      );
    }

    return products;
  }

  Future<Product> createProduct(
    Product product,
  ) async {
    final token = await _tokenStorageService.getToken();

    if (token == null || token.isEmpty) {
      throw SessionExpiredException();
    }

    try {
      final createdProduct = await _apiService
          .createProduct(
            product: product,
            token: token,
          )
          .timeout(
            const Duration(seconds: 10),
          );

      await _localService.saveProduct(
        createdProduct,
      );

      return createdProduct;
    } on SocketException {
      return _saveCreateOffline(product);
    } on http.ClientException {
      return _saveCreateOffline(product);
    } on TimeoutException {
      return _saveCreateOffline(product);
    }
  }

  Future<Product> _saveCreateOffline(
    Product product,
  ) async {
    final localId =
        -DateTime.now().microsecondsSinceEpoch;

    final localProduct = Product(
      id: localId,
      name: product.name,
      slug: 'local-${localId.abs()}',
      description: product.description,
      price: product.price,
      image: product.image,
      isFeatured: product.isFeatured,
      category: product.category,
      discount: product.discount,
    );

    await _localService.saveProduct(
      localProduct,
    );

    final payload = <String, dynamic>{
      'id': localProduct.id,
      'slug': localProduct.slug,
      ...localProduct.toJson(),
    };

    await _pendingService.addCreateOperation(
      localProductId: localProduct.id,
      payload: payload,
    );

    return localProduct;
  }

  Future<void> deleteProduct(
    Product product,
  ) async {
    final token = await _tokenStorageService.getToken();

    if (token == null || token.isEmpty) {
      throw SessionExpiredException();
    }

    // Produk dengan ID negatif berarti produk tersebut
    // dibuat saat offline dan belum pernah masuk server.
    if (product.id < 0) {
      await _localService.deleteProduct(product.id);

      final operations =
          await _pendingService.getPendingOperations();

      for (final operation in operations) {
        if (operation['operation'] == 'create' &&
            operation['local_product_id'] == product.id) {
          await _pendingService.deleteOperation(
            operation['id'] as int,
          );
        }
      }

      return;
    }

    try {
      await _apiService
          .deleteProduct(
            productId: product.id,
            token: token,
          )
          .timeout(
            const Duration(seconds: 10),
          );

      await _localService.deleteProduct(
        product.id,
      );
    } on SocketException {
      await _saveDeleteOffline(product.id);
    } on http.ClientException {
      await _saveDeleteOffline(product.id);
    } on TimeoutException {
      await _saveDeleteOffline(product.id);
    }
  }

  Future<void> _saveDeleteOffline(
    int productId,
  ) async {
    await _localService.deleteProduct(
      productId,
    );

    await _pendingService.addDeleteOperation(
      productId: productId,
    );
  }

  Future<int> syncPendingOperations() async {
    final token = await _tokenStorageService.getToken();

    if (token == null || token.isEmpty) {
      return 0;
    }

    final operations =
        await _pendingService.getPendingOperations();

    var synced = 0;

    for (final operation in operations) {
      final operationId = operation['id'] as int;
      final type = operation['operation'] as String;

      try {
        if (type == 'create') {
          final payloadString =
              operation['payload'] as String?;

          if (payloadString == null) {
            continue;
          }

          final payload =
              jsonDecode(payloadString)
                  as Map<String, dynamic>;

          final localProduct =
              Product.fromJson(payload);

          final serverProduct = await _apiService
              .createProduct(
                product: localProduct,
                token: token,
              )
              .timeout(
                const Duration(seconds: 10),
              );

          await _localService.deleteProduct(
            localProduct.id,
          );

          await _localService.saveProduct(
            serverProduct,
          );

          await _pendingService.deleteOperation(
            operationId,
          );

          synced++;
        }

        if (type == 'delete') {
          final productId =
              operation['local_product_id'] as int;

          await _apiService
              .deleteProduct(
                productId: productId,
                token: token,
              )
              .timeout(
                const Duration(seconds: 10),
              );

          await _pendingService.deleteOperation(
            operationId,
          );

          synced++;
        }
      } on SocketException {
        break;
      } on http.ClientException {
        break;
      } on TimeoutException {
        break;
      } on SessionExpiredException {
        rethrow;
      } on ApiValidationException {
        rethrow;
      } on ApiServerException {
        break;
      }
    }

    return synced;
  }

  Future<int> getPendingCount() {
    return _pendingService.countPendingOperations();
  }
}