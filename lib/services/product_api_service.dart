import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/product.dart';

class SessionExpiredException implements Exception {
  final String message;

  SessionExpiredException([
    this.message = 'Sesi telah berakhir. Silakan login kembali.',
  ]);

  @override
  String toString() => message;
}

class ApiValidationException implements Exception {
  final String message;

  ApiValidationException(this.message);

  @override
  String toString() => message;
}

class ApiServerException implements Exception {
  final String message;

  ApiServerException(this.message);

  @override
  String toString() => message;
}

class ProductApiService {
  final http.Client _client;

  ProductApiService({
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<List<Product>> getProducts() async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/products'),
      headers: {
        'Accept': 'application/json',
      },
    );

    if (response.statusCode != 200) {
      throw ApiServerException(
        'Gagal mengambil produk (${response.statusCode}).',
      );
    }

    final decoded =
        jsonDecode(response.body) as Map<String, dynamic>;

    final data = decoded['data'] as List<dynamic>;

    return data
        .map(
          (item) => Product.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<Product> createProduct({
    required Product product,
    required String token,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/products'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(
        product.toJson(),
      ),
    );

    final decoded =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode == 201) {
      return Product.fromJson(
        decoded['data'] as Map<String, dynamic>,
      );
    }

    if (response.statusCode == 401 ||
        response.statusCode == 403) {
      throw SessionExpiredException();
    }

    if (response.statusCode == 422) {
      throw ApiValidationException(
        decoded['message']?.toString() ??
            'Data produk ditolak server.',
      );
    }

    throw ApiServerException(
      'Gagal menambahkan produk (${response.statusCode}).',
    );
  }

  Future<void> deleteProduct({
    required int productId,
    required String token,
  }) async {
    final response = await _client.delete(
      Uri.parse(
        '${ApiConfig.baseUrl}/products/$productId',
      ),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200 ||
        response.statusCode == 204) {
      return;
    }

    if (response.statusCode == 401 ||
        response.statusCode == 403) {
      throw SessionExpiredException();
    }

    if (response.statusCode == 422) {
      final decoded =
          jsonDecode(response.body) as Map<String, dynamic>;

      throw ApiValidationException(
        decoded['message']?.toString() ??
            'Permintaan ditolak server.',
      );
    }

    throw ApiServerException(
      'Gagal menghapus produk (${response.statusCode}).',
    );
  }
}