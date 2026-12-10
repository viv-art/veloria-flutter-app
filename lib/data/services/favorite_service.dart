import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../../config/api_config.dart';

class FavoriteService {
  static String get baseUrl => ApiConfig.baseUrl;

  // GET FIREBASE AUTHENTICATION HEADERS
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

  // DECODE SERVER RESPONSE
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
  // GET BUYER FAVOURITES
  // ==========================================

  static Future<List<Map<String, dynamic>>> getFavorites() async {
    final response = await http.get(
      Uri.parse('$baseUrl/favorites'),
      headers: await _getHeaders(),
    );

    final data = _decodeResponse(response);

    if (response.statusCode == 200 && data['success'] == true) {
      return List<Map<String, dynamic>>.from(
        (data['data'] ?? []).map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );
    }

    throw Exception(
      data['message'] ?? 'Could not retrieve your favourites.',
    );
  }

  // ==========================================
  // ADD PRODUCT TO FAVOURITES
  // ==========================================

  static Future<void> addFavorite({
    required String productId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/favorites'),
      headers: await _getHeaders(),
      body: jsonEncode({
        'product_id': int.tryParse(productId),
      }),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Could not add product to favourites.',
      );
    }
  }

  // ==========================================
  // REMOVE PRODUCT FROM FAVOURITES
  // ==========================================

  static Future<void> removeFavorite({
    required String productId,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/favorites/$productId'),
      headers: await _getHeaders(),
    );

    final data = _decodeResponse(response);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(
        data['message'] ?? 'Could not remove product from favourites.',
      );
    }
  }
}
