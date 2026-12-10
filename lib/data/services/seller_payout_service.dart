import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../../config/api_config.dart';

class SellerPayoutService {
  static String get baseUrl => ApiConfig.baseUrl;

  static Future<String> _getToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('You must be logged in.');
    }

    final token = await user.getIdToken();

    if (token == null) {
      throw Exception('Could not retrieve authentication token.');
    }

    return token;
  }

  // SAVE OR UPDATE BANK DETAILS
  static Future<Map<String, dynamic>> saveBankDetails({
    required String bankName,
    required String accountName,
    required String accountNumber,
  }) async {
    final token = await _getToken();

    final response = await http.put(
      Uri.parse('$baseUrl/seller-payout'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'bank_name': bankName,
        'account_name': accountName,
        'account_number': accountNumber,
      }),
    );

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 200 &&
        responseData['success'] == true) {
      return Map<String, dynamic>.from(responseData['data']);
    }

    throw Exception(
      responseData['message'] ?? 'Could not save bank details.',
    );
  }

  // RETRIEVE SAVED BANK DETAILS
  static Future<Map<String, dynamic>?> getBankDetails() async {
    final token = await _getToken();

    final response = await http.get(
      Uri.parse('$baseUrl/seller-payout'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 200 &&
        responseData['success'] == true) {
      final data = responseData['data'];

      return data == null
          ? null
          : Map<String, dynamic>.from(data);
    }

    throw Exception(
      responseData['message'] ?? 'Could not retrieve bank details.',
    );
  }
}