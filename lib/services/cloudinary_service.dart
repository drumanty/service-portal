import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class CloudinaryService {
  static const String _cloudName = 'mugqepmk';
  static const String _uploadPreset = 'service_portal_qr_unsigned';

  static Future<String> uploadImage({
    required Uint8List imageBytes,
    required String fileName,
    required String folder,
  }) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['folder'] = folder
      ..files.add(
        http.MultipartFile.fromBytes('file', imageBytes, filename: fileName),
      );

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Cloudinary upload failed: $responseBody');
    }

    final result = jsonDecode(responseBody) as Map<String, dynamic>;
    final secureUrl = result['secure_url']?.toString();

    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Cloudinary did not return an image URL.');
    }

    return secureUrl;
  }

  static Future<String> uploadQrImage({
    required Uint8List imageBytes,
    required String fileName,
  }) {
    return uploadImage(
      imageBytes: imageBytes,
      fileName: fileName,
      folder: 'service-portal/qr',
    );
  }

  static Future<String> uploadInvoiceImage({
    required Uint8List imageBytes,
    required String fileName,
  }) {
    return uploadImage(
      imageBytes: imageBytes,
      fileName: fileName,
      folder: 'service-portal/invoices',
    );
  }
}
