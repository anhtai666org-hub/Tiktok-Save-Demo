import 'dart:convert';

import 'package:downloader_app/models/Tiktok.dart';
import 'package:http/http.dart' as http;

class TiktokApiClient {
  String apiUrl;

  TiktokApiClient({required this.apiUrl});

  Future<Tiktok?> fetchTiktokInfo() async {
    if (apiUrl.trim().isEmpty) return null;

    final uri = Uri.https('www.tikwm.com', '/api/', {
      'url': apiUrl.trim(),
      'hd': '1',
    });

    final response = await http.get(uri).timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) {
      throw Exception('Tikwm API returned HTTP ${response.statusCode}');
    }

    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Invalid Tikwm API response');
    }
    return Tiktok.fromJson(json);
  }
}
