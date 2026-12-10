import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../../config/api_config.dart';

class CartService {
  static String get baseUrl => ApiConfig.baseUrl;

  // Get Firebase authentication headers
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

  // Decode server response
  static Map<String, dynamic> _decodeResponse(
      http.Response response,
      ) {
    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid server response.');
    }

    return decoded;
  }

  // ==========================================
  // ADD PRODUCT TO CART
  // ==========================================

  static Future<Map<String, dynamic>> addToCart({
    required String productId,
    int quantity = 1,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/cart/items'),
      headers: await _getHeaders(),
      body: jsonEncode({
        'product_id': int.tryParse(productId),
        'quantity': quantity,
      }),
    );

    final data = _decodeResponse(response);

    if (response.statusCode == 200 &&
        data['success'] == true) {
      return data;
    }

    throw Exception(
      data['message'] ?? 'Could not add product to cart.',
    );
  }

  // ==========================================
  // GET BUYER CART
  // ==========================================

  static Future<Map<String, dynamic>> getCart() async {
    final response = await http.get(
      Uri.parse('$baseUrl/cart'),
      headers: await _getHeaders(),
    );

    final data = _decodeResponse(response);

    if (response.statusCode == 200 &&
        data['success'] == true) {
      return {
        'items': List<Map<String, dynamic>>.from(
          (data['data'] ?? []).map(
                (item) => Map<String, dynamic>.from(item),
          ),
        ),
        'count': data['count'] ?? 0,
        'subtotal': data['subtotal'] ?? 0,
      };
    }

    throw Exception(
      data['message'] ?? 'Could not retrieve your cart.',
    );
  }

  // ==========================================
  // UPDATE CART QUANTITY
  // ==========================================

  static Future<void> updateQuantity({
    required String cartItemId,
    required int quantity,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/cart/items/$cartItemId'),
      headers: await _getHeaders(),
      body: jsonEncode({
        'quantity': quantity,
      }),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 ||
        data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Could not update quantity.',
      );
    }
  }

  // ==========================================
  // REMOVE PRODUCT FROM CART
  // ==========================================

  static Future<void> removeFromCart({
    required String cartItemId,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/cart/items/$cartItemId'),
      headers: await _getHeaders(),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 ||
        data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Could not remove product.',
      );
    }
  }
}