import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../models/shop_product.dart';
import '../../config/api_config.dart';

class ProductService {
  static String get baseUrl => ApiConfig.baseUrl;

  static Future<Map<String, String>> _getHeaders() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please log in to continue.');
    }

    final token = await user.getIdToken();

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _decodeResponse(
      http.Response response,
      ) {
    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid server response.');
    }

    return decoded;
  }

  // GET: Retrieve seller products
  static Future<List<dynamic>> getMyProducts() async {
    final response = await http.get(
      Uri.parse('$baseUrl/my-products'),
      headers: await _getHeaders(),
    );

    final data = _decodeResponse(response);

    if (response.statusCode == 200 && data['success'] == true) {
      return data['data'] ?? [];
    }

    throw Exception(
      data['message'] ?? 'Could not retrieve your products.',
    );
  }

  // POST: Add a product
  static Future<Map<String, dynamic>> addProduct(
      Map<String, dynamic> product,
      ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/products'),
      headers: await _getHeaders(),
      body: jsonEncode(product),
    );

    final data = _decodeResponse(response);

    if (response.statusCode == 201 && data['success'] == true) {
      return Map<String, dynamic>.from(data['data']);
    }

    throw Exception(
      data['message'] ?? 'Could not save product.',
    );
  }

  // PUT: Update a product
  static Future<Map<String, dynamic>> updateProduct(
      String id,
      Map<String, dynamic> product,
      ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/products/$id'),
      headers: await _getHeaders(),
      body: jsonEncode(product),
    );

    final data = _decodeResponse(response);

    if (response.statusCode == 200 && data['success'] == true) {
      return Map<String, dynamic>.from(data['data']);
    }

    throw Exception(
      data['message'] ?? 'Could not update product.',
    );
  }

  // DELETE: Delete a product
  static Future<void> deleteProduct(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/products/$id'),
      headers: await _getHeaders(),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Could not delete product.',
      );
    }
  }

  // POST: Upload product images
  static Future<List<String>> uploadProductImages(
      List<XFile> images,
      ) async {
    if (images.isEmpty) return [];

    final headers = await _getHeaders();
    headers.remove('Content-Type');

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/products/images'),
    );

    request.headers.addAll(headers);

    for (final image in images) {
      request.files.add(
        await http.MultipartFile.fromPath(
          'images',
          image.path,
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final data = _decodeResponse(response);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<String>.from(data['image_urls'] ?? []);
    }

    throw Exception(
      data['message'] ?? 'Could not upload product images.',
    );
  }

  // Convert relative image paths into complete URLs
  static String getImageUrl(String imagePath) {
    if (imagePath.startsWith('http://') ||
        imagePath.startsWith('https://')) {
      return imagePath;
    }

    final serverUrl = baseUrl.replaceFirst('/api', '');

    return '$serverUrl$imagePath';
  }

  // GET: Retrieve all published products for buyers
  // GET: Retrieve all published products for buyers
  static Future<List<ShopProduct>> getAllProducts() async {
    final response = await http.get(
      Uri.parse('$baseUrl/products'),
      headers: await _getHeaders(),
    );

    final data = _decodeResponse(response);

    if (response.statusCode == 200 && data['success'] == true) {
      final products = data['data'] as List;

      return products
          .map(
            (product) => ShopProduct.fromJson(
          Map<String, dynamic>.from(product),
        ),
      )
          .toList();
    }

    throw Exception(
      data['message'] ?? 'Could not retrieve products.',
    );
  }
}