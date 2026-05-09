import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class NasaApiService {
  // reads API key from .env file (keeps key secure)
  static final String _apiKey = dotenv.env['NASA_API_KEY'] ?? '';

  // fetches Astronomy Picture of the Day (APOD) data from NASA API
  static Future<Map<String, dynamic>> fetchApod() async {
    final url = Uri.parse(
      'https://api.nasa.gov/planetary/apod?api_key=$_apiKey',
    );

    final response = await http.get(url);

    // returns decoded JSON if successful, otherwise throws error
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception("Failed to load APOD");
    }
  }
}
