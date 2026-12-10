import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http_parser/http_parser.dart';
import '../../config/api_config.dart';

class SellerProfileService {
  static String get baseUrl => ApiConfig.baseUrl;

  static Future<String> _getToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('You must be logged in to access your profile.');
    }

    final token = await user.getIdToken();

    if (token == null) {
      throw Exception('Could not retrieve authentication token.');
    }

    return token;
  }

  // GET SELLER PROFILE
  static Future<Map<String, dynamic>?> getSellerProfile() async {
    final token = await _getToken();

    final response = await http.get(
      Uri.parse('$baseUrl/seller-profile'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 200 &&
        responseData['success'] == true) {

      if (responseData['data'] == null) {
        return null;
      }

      final profile = Map<String, dynamic>.from(
        responseData['data'],
      );

      final imagePath = profile['profile_image_url'];

      if (imagePath != null &&
          imagePath.toString().isNotEmpty &&
          !imagePath.toString().startsWith('http')) {

        profile['profile_image_url'] =
            Uri.parse(baseUrl).resolve(imagePath).toString();
      }

      return profile;
    }

    throw Exception(
      responseData['message'] ?? 'Could not retrieve seller profile.',
    );
  }


  // CREATE OR UPDATE SELLER PROFILE
  static Future<Map<String, dynamic>> saveSellerProfile({
    String? fullName,
    String? phoneNumber,
    String? profileImageUrl,
    String? storeName,
    String? storeDescription,
    String? storeCategory,
    String? storeLocation,
  }) async {
    final token = await _getToken();

    final response = await http.put(
      Uri.parse('$baseUrl/seller-profile'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'full_name': fullName,
        'phone_number': phoneNumber,
        'profile_image_url': profileImageUrl,
        'store_name': storeName,
        'store_description': storeDescription,
        'store_category': storeCategory,
        'store_location': storeLocation,
      }),
    );

    final responseData = jsonDecode(response.body);

    if (response.statusCode == 200 && responseData['success'] == true) {
      return Map<String, dynamic>.from(responseData['data']);
    }

    throw Exception(
      responseData['message'] ?? 'Could not save seller profile.',
    );
  }

  // UPLOAD SELLER PROFILE PICTURE
  static Future<String> uploadProfileImage(XFile image) async {
    final token = await _getToken();

    final extension = image.name.split('.').last.toLowerCase();

    final mimeTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
    };

    final mimeType = mimeTypes[extension];

    if (mimeType == null) {
      throw Exception('Please select a JPG, PNG or WebP image.');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/seller-profile/image'),
    );

    request.headers['Authorization'] = 'Bearer $token';

    request.files.add(
      http.MultipartFile.fromBytes(
        'image',
        await image.readAsBytes(),
        filename: image.name,
        contentType: MediaType.parse(mimeType),
      ),
    );

    final streamedResponse = await request.send();
    final responseBody = await streamedResponse.stream.bytesToString();
    print('UPLOAD STATUS: ${streamedResponse.statusCode}');
    print('UPLOAD RESPONSE: $responseBody');
    final responseData = jsonDecode(responseBody);

    if (streamedResponse.statusCode == 200 &&
        responseData['success'] == true) {
      final imagePath = responseData['data']['profile_image_url'];

      // Convert the backend's relative image path into an absolute URL.
      return Uri.parse(baseUrl).resolve(imagePath).toString();
    }

    throw Exception(
      responseData['message'] ?? 'Could not upload profile picture.',
    );
  }
}