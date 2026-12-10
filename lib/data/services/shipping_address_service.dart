import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../../config/api_config.dart';

class ShippingAddressService {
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

  // GET: Retrieve all shipping addresses
  static Future<List<dynamic>> getAddresses() async {
    final response = await http.get(
      Uri.parse('$baseUrl/shipping-addresses'),
      headers: await _getHeaders(),
    );
    print('STATUS CODE: ${response.statusCode}');
    print('RESPONSE BODY: ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return data['addresses'];
    }

    throw Exception(data['message'] ?? 'Could not retrieve addresses.');
  }

  // POST: Save a new shipping address
  static Future<Map<String, dynamic>> addAddress(
      Map<String, dynamic> address,
      ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/shipping-addresses'),
      headers: await _getHeaders(),
      body: jsonEncode(address),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201 && data['success'] == true) {
      return data['address'];
    }

    throw Exception(data['message'] ?? 'Could not save address.');
  }

  // PUT: Update an existing shipping address
  static Future<Map<String, dynamic>> updateAddress(
      String id,
      Map<String, dynamic> address,
      ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/shipping-addresses/$id'),
      headers: await _getHeaders(),
      body: jsonEncode(address),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return data['address'];
    }

    throw Exception(data['message'] ?? 'Could not update address.');
  }

  // DELETE: Remove a shipping address
  static Future<void> deleteAddress(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/shipping-addresses/$id'),
      headers: await _getHeaders(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Could not delete address.');
    }
  }

  // PATCH: Set an address as default
  static Future<Map<String, dynamic>> setDefaultAddress(
      String id,
      ) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/shipping-addresses/$id/default'),
      headers: await _getHeaders(),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      return data['address'];
    }

    throw Exception(data['message'] ?? 'Could not set default address.');
  }
}