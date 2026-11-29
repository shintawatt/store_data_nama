import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'pizza.dart';

// Class untuk menyimpan pesan error dari API.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

// Class untuk mengatur semua koneksi ke API.
class HttpHelper {
  // Buat objek HttpHelper hanya satu kali (singleton).
  static final HttpHelper _httpHelper = HttpHelper._internal();
  HttpHelper._internal();
  factory HttpHelper() {
    return _httpHelper;
  }

  final String authority = 'g47oz7.wiremockapi.cloud';
  static const String _listPath = '/pizzalist';
  static const String _pizzaPath = '/pizza';
  static const Duration _timeout = Duration(seconds: 15);
  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json',
  };

  // Ambil daftar pizza dari server (GET).
  Future<List<Pizza>> getPizzaList() async {
    final url = Uri.https(authority, _listPath);
    final response = await _runRequest(() => http.get(url));

    switch (response.statusCode) {
      case 200:
      case 201:
        final decoded = json.decode(response.body);
        if (decoded is! List) {
          throw ApiException('Format data dari server tidak sesuai.');
        }
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(Pizza.fromJson)
            .toList();
      case 404:
        throw ApiException(
          'Daftar pizza tidak ditemukan (404 Not Found).',
          statusCode: 404,
        );
      case 500:
        throw ApiException(
          'Server bermasalah, coba lagi nanti (500 Internal Server Error).',
          statusCode: 500,
        );
      default:
        throw ApiException(
          'Gagal mengambil data pizza (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
    }
  }

  // Tambah data pizza baru (POST).
  Future<String> postPizza(Pizza pizza) async {
    final url = Uri.https(authority, _pizzaPath);
    final payload = json.encode(pizza.toJson());
    final response = await _runRequest(
      () => http.post(url, headers: _jsonHeaders, body: payload),
    );
    return _handleMutationResponse(
      response,
      okMessage: 'Pizza berhasil disimpan (200 OK).',
      createdMessage: 'Pizza baru berhasil ditambahkan (201 Created).',
    );
  }

  // Ubah data pizza yang sudah ada (PUT).
  Future<String> putPizza(Pizza pizza) async {
    final url = Uri.https(authority, _pizzaPath);
    final payload = json.encode(pizza.toJson());
    final response = await _runRequest(
      () => http.put(url, headers: _jsonHeaders, body: payload),
    );
    return _handleMutationResponse(
      response,
      okMessage: 'Data pizza berhasil diperbarui (200 OK).',
      createdMessage: 'Data pizza berhasil disimpan (201 Created).',
    );
  }

  // Hapus data pizza dari server (DELETE).
  Future<String> deletePizza(int id) async {
    final url = Uri.https(authority, _pizzaPath);
    final response = await _runRequest(() => http.delete(url));
    return _handleMutationResponse(
      response,
      okMessage: 'Pizza #$id berhasil dihapus (200 OK).',
      createdMessage: 'Pizza #$id berhasil diproses (201 Created).',
    );
  }

  // Jalankan request dengan batas waktu 15 detik.
  Future<http.Response> _runRequest(
    Future<http.Response> Function() requestFn,
  ) async {
    try {
      return await requestFn().timeout(_timeout);
    } on TimeoutException {
      throw ApiException('Koneksi ke server timeout. Cek jaringan Anda.');
    } on http.ClientException {
      throw ApiException('Tidak dapat terhubung ke server WireMock.');
    }
  }

  // Cek kode status balasan dari server (200, 201, 404, 500).
  String _handleMutationResponse(
    http.Response response, {
    required String okMessage,
    required String createdMessage,
  }) {
    switch (response.statusCode) {
      case 200:
        return _extractMessage(response.body, okMessage);
      case 201:
        return _extractMessage(response.body, createdMessage);
      case 404:
        throw ApiException(
          'Endpoint /pizza tidak ditemukan (404 Not Found).',
          statusCode: 404,
        );
      case 500:
        throw ApiException(
          'Server gagal memproses permintaan (500 Internal Server Error).',
          statusCode: 500,
        );
      default:
        throw ApiException(
          'Permintaan gagal dengan status HTTP ${response.statusCode}.',
          statusCode: response.statusCode,
        );
    }
  }

  // Ambil teks pesan dari balasan server.
  String _extractMessage(String body, String fallback) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return fallback;
    try {
      final decoded = json.decode(trimmed);
      if (decoded is Map<String, dynamic> && decoded['message'] != null) {
        return decoded['message'].toString();
      }
    } catch (_) {
      // Kalau bukan JSON, pakai teks aslinya.
    }
    return trimmed;
  }
}
