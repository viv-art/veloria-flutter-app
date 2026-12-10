import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

import '../../config/api_config.dart';

class OrderService {
  static String get baseUrl => ApiConfig.baseUrl;

  // ==========================================
  // AUTHENTICATION HEADERS
  // ==========================================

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

  // ==========================================
  // DECODE SERVER RESPONSE
  // ==========================================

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
  // BUYER: BUY NOW
  // ==========================================

  static Future<Map<String, dynamic>> createOrder({
    required String productId,
    required int quantity,
    required Map<String, dynamic> shippingAddress,
    required String paymentMethod,
  }) async {
    final parsedProductId = int.tryParse(productId);

    if (parsedProductId == null) {
      throw Exception('Invalid product ID.');
    }

    final headers = await _getHeaders();

    final response = await http.post(
      Uri.parse('$baseUrl/orders'),
      headers: headers,
      body: jsonEncode({
        'product_id': parsedProductId,
        'quantity': quantity,
        'shipping_address': shippingAddress,
        'payment_method': paymentMethod,
      }),
    );

    final decoded = _decodeResponse(response);

    if (response.statusCode == 201 && decoded['success'] == true) {
      return Map<String, dynamic>.from(decoded['data']);
    }

    throw Exception(
      decoded['message'] ?? 'Unable to place your order.',
    );
  }

  // ==========================================
  // BUYER: CHECKOUT ENTIRE CART
  // ==========================================

  static Future<Map<String, dynamic>> checkoutCart({
    required Map<String, dynamic> shippingAddress,
    required String paymentMethod,
  }) async {
    final headers = await _getHeaders();

    final response = await http.post(
      Uri.parse('$baseUrl/orders/cart'),
      headers: headers,
      body: jsonEncode({
        'shipping_address': shippingAddress,
        'payment_method': paymentMethod,
      }),
    );

    final decoded = _decodeResponse(response);

    if (response.statusCode == 201 && decoded['success'] == true) {
      return Map<String, dynamic>.from(decoded['data']);
    }

    throw Exception(
      decoded['message'] ?? 'Unable to complete cart checkout.',
    );
  }

  // ==========================================
  // BUYER: GET MY ORDERS
  // ==========================================

  static Future<List<Map<String, dynamic>>> getMyOrders() async {
    final headers = await _getHeaders();

    final response = await http.get(
      Uri.parse('$baseUrl/my-orders'),
      headers: headers,
    );

    final decoded = _decodeResponse(response);

    if (response.statusCode == 200 && decoded['success'] == true) {
      final data = decoded['data'];

      if (data == null || data['orders'] == null) {
        return [];
      }

      return List<Map<String, dynamic>>.from(
        (data['orders'] as List).map(
          (order) => Map<String, dynamic>.from(order),
        ),
      );
    }

    throw Exception(
      decoded['message'] ?? 'Unable to retrieve your orders.',
    );
  }

  // ==========================================
  // SELLER: GET MY ORDERS
  // ==========================================

  static Future<List<Map<String, dynamic>>> getSellerOrders() async {
    final headers = await _getHeaders();

    final response = await http.get(
      Uri.parse('$baseUrl/seller/orders'),
      headers: headers,
    );

    final decoded = _decodeResponse(response);

    if (response.statusCode == 200 && decoded['success'] == true) {
      final data = decoded['data'];

      if (data == null || data['orders'] == null) {
        return [];
      }

      return List<Map<String, dynamic>>.from(
        (data['orders'] as List).map(
          (order) => Map<String, dynamic>.from(order),
        ),
      );
    }

    throw Exception(
      decoded['message'] ?? 'Unable to retrieve seller orders.',
    );
  }

  // ==========================================
  // SELLER: UPDATE ORDER STATUS
  // ==========================================

  static Future<Map<String, dynamic>> updateSellerOrderStatus({
    required String orderId,
    required String status,
  }) async {
    final headers = await _getHeaders();

    final response = await http.patch(
      Uri.parse('$baseUrl/seller/orders/$orderId/status'),
      headers: headers,
      body: jsonEncode({
        'status': status,
      }),
    );

    final decoded = _decodeResponse(response);

    if (response.statusCode == 200 && decoded['success'] == true) {
      return Map<String, dynamic>.from(decoded['data']);
    }

    throw Exception(
      decoded['message'] ?? 'Unable to update order status.',
    );
  }
}
