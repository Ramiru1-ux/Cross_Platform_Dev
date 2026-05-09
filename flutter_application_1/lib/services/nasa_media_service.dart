import 'dart:convert';
import 'package:http/http.dart' as http;

class NasaMediaService {
  // Fetches both images and videos for Explore screen and combines them
  static Future<List<Map<String, dynamic>>> fetchExploreMedia() async {
    final imageUrl = Uri.parse(
      'https://images-api.nasa.gov/search?q=space&media_type=image',
    );

    final videoUrl = Uri.parse(
      'https://images-api.nasa.gov/search?q=space&media_type=video',
    );

    final imageResponse = await http.get(imageUrl);
    final videoResponse = await http.get(videoUrl);

    // ensure both API calls succeed before processing
    if (imageResponse.statusCode != 200 || videoResponse.statusCode != 200) {
      throw Exception('Failed to load NASA media');
    }

    final imageDecoded = json.decode(imageResponse.body);
    final videoDecoded = json.decode(videoResponse.body);

    final List imageItems = imageDecoded['collection']['items'];
    final List videoItems = videoDecoded['collection']['items'];

    final List<Map<String, dynamic>> results = [];

    // add image items with required metadata
    for (var item in imageItems.take(20)) {
      if (item['links'] == null || item['data'] == null) continue;

      final dataItem = item['data'][0];
      final thumbnail = item['links'][0]['href'];

      results.add({
        'title': dataItem['title'] ?? 'No title',
        'description': dataItem['description'] ?? 'No description available',
        'date': dataItem['date_created'] ?? 'Unknown date',
        'author': dataItem['center'] ?? 'NASA',

        'mediaType': 'image',
        'thumbnail': thumbnail,
        'imageUrl': thumbnail,
        'videoUrl': null,
      });
    }

    // add video items with required metadata
    for (var item in videoItems.take(20)) {
      if (item['links'] == null || item['data'] == null) continue;

      final dataItem = item['data'][0];
      final thumbnail = item['links'][0]['href'];

      results.add({
        'title': dataItem['title'] ?? 'No title',
        'description': dataItem['description'] ?? 'No description available',
        'date': dataItem['date_created'] ?? 'Unknown date',
        'author': dataItem['center'] ?? 'NASA',

        'mediaType': 'video',
        'thumbnail': thumbnail,
        'imageUrl': null,
        'videoUrl': dataItem['nasa_id'], // used later to fetch actual video
      });
    }

    return results;
  }

  // Fetches actual playable video file (prioritizes MP4, fallback if needed)
  static Future<String?> fetchVideoMp4(String nasaId) async {
    try {
      final url = Uri.parse('https://images-api.nasa.gov/asset/$nasaId');
      final response = await http.get(url);

      if (response.statusCode != 200) return null;

      final decoded = json.decode(response.body);
      final List items = decoded['collection']['items'];

      String? fallback;

      for (final item in items) {
        final href = item['href'] as String;

        // return MP4 immediately if found
        if (href.toLowerCase().endsWith('.mp4')) {
          return href.replaceFirst("http://", "https://");
        }

        // store fallback formats if MP4 not available
        if (href.toLowerCase().endsWith('.mov') ||
            href.toLowerCase().endsWith('.m4v') ||
            href.toLowerCase().endsWith('.webm')) {
          fallback ??= href.replaceFirst("http://", "https://");
        }
      }

      return fallback;
    } catch (e) {
      // return null on any failure
      return null;
    }
  }
}
