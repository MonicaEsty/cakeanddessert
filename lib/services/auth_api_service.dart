import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class AuthApiService {
  final http.Client _client;

  AuthApiService({
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<String> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/login'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    final decoded =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode == 200) {
      return decoded['token'] as String;
    }

    if (response.statusCode == 422) {
      throw Exception(
        decoded['message'] ??
            'Email atau password tidak sesuai.',
      );
    }

    if (response.statusCode == 401 ||
        response.statusCode == 403) {
      throw Exception(
        'Sesi telah berakhir. Silakan login kembali.',
      );
    }

    throw Exception(
      'Login gagal (${response.statusCode}).',
    );
  }

  Future<String> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/register'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
      }),
    );

    final decoded =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode == 201) {
      return decoded['token'] as String;
    }

    if (response.statusCode == 422) {
      throw Exception(
        decoded['message'] ?? 'Registrasi gagal.',
      );
    }

    throw Exception(
      'Registrasi gagal (${response.statusCode}).',
    );
  }

  Future<Map<String, dynamic>> getCurrentUser({
    required String token,
  }) async {
    final response = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/user'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final decoded =
          jsonDecode(response.body) as Map<String, dynamic>;

      return decoded['user'] as Map<String, dynamic>;
    }

    if (response.statusCode == 401 ||
        response.statusCode == 403) {
      throw Exception(
        'Sesi telah berakhir. Silakan login kembali.',
      );
    }

    throw Exception(
      'Gagal memeriksa sesi (${response.statusCode}).',
    );
  }
}