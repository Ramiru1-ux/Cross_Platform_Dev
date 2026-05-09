import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class ImageStorageService {
  // Downloads an image from a URL and saves it locally for offline use
  static Future<String?> downloadAndSaveImage(String url) async {
    try {
      final response = await http.get(Uri.parse(url));

      // proceed only if request is successful
      if (response.statusCode == 200) {
        // get app-specific storage directory
        final dir = await getApplicationDocumentsDirectory();

        // generate unique filename using timestamp
        final fileName = "${DateTime.now().millisecondsSinceEpoch}.jpg";

        final file = File('${dir.path}/$fileName');

        // write image bytes to file
        await file.writeAsBytes(response.bodyBytes);

        return file.path; // return saved file path for later access
      }
    } catch (e) {
      // return null if any error occurs
      return null;
    }

    return null;
  }
}
