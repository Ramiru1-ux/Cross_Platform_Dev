import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/nasa_api_service.dart';
import '../services/image_storage_service.dart'; // Handles offline image storage

// APOD SCREEN
// Displays NASA's Astronomy Picture of the Day (APOD)
class ApodScreen extends StatefulWidget {
  const ApodScreen({super.key});

  @override
  State<ApodScreen> createState() => _ApodScreenState();
}

class _ApodScreenState extends State<ApodScreen> {
  // Holds the API response for APOD
  late Future<Map<String, dynamic>> apodData;

  @override
  void initState() {
    super.initState();
    // Fetch APOD data when the screen loads
    apodData = NasaApiService.fetchApod();
  }

  // Adds an item to favorites using SharedPreferences
  // Prevents duplicates using the 'date' field
  Future<void> _addToFavorites(Map<String, dynamic> item) async {
    final prefs = await SharedPreferences.getInstance();

    // Get existing favorites list
    final data = prefs.getStringList('favorites') ?? [];

    // Check if item already exists (based on unique date)
    bool alreadyExists = data.any((e) {
      final decoded = jsonDecode(e);
      return decoded['date'] == item['date'];
    });

    if (!alreadyExists) {
      data.add(jsonEncode(item));

      // Save updated favorites list
      await prefs.setStringList('favorites', data);

      if (!mounted) return;

      // Notify user
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Added to favorites")));
    } else {
      if (!mounted) return;

      // Notify duplicate entry
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Already in favorites")));
    }
  }

  // Converts date format from YYYY-MM-DD to DD-MM-YYYY
  String formatDate(String date) {
    try {
      final parts = date.split("-");
      return "${parts[2]}-${parts[1]}-${parts[0]}";
    } catch (_) {
      // Return original if parsing fails
      return date;
    }
  }

  // Opens video URL externally (YouTube, browser, etc.)
  Future<void> _openVideo(String url) async {
    final uri = Uri.parse(url);

    // Try launching external app
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Could not open video")));
    }
  }

  // Handles favorite button click
  // Differentiates between video and image content
  Future<void> _handleFavorite(Map<String, dynamic> data) async {
    final bool isVideo = data['media_type'] == 'video';

    // VIDEO -> store metadata only
    if (isVideo) {
      await _addToFavorites({
        "title": data['title'],
        "thumbnail": data['url'],
        "imageUrl": null,
        "videoUrl": data['url'],
        "mediaType": "video",
        "description": "video",
        "date": data['date'],
        "author": data['copyright'] ?? "NASA",
      });
    }
    // IMAGE -> download and save locally before adding
    else {
      final localPath = await ImageStorageService.downloadAndSaveImage(
        data['url'],
      );

      // If download fails, show error
      if (localPath == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to download image")),
        );
        return;
      }

      await _addToFavorites({
        "title": data['title'],
        "thumbnail": data['url'],
        "imageUrl": data['url'],
        "videoUrl": null,
        "mediaType": "image",
        "description": data['explanation'],
        "date": data['date'],
        "author": data['copyright'] ?? "NASA",
        "localPath": localPath, // important for offline access
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Astronomy Picture of the Day",
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),

      // Uses FutureBuilder to handle async API data
      body: FutureBuilder(
        future: apodData,
        builder: (context, snapshot) {
          // Loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Error state
          if (snapshot.hasError) {
            return const Center(child: Text("Failed to load data"));
          }

          final data = snapshot.data!;
          final bool isVideo = data['media_type'] == 'video';

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // MEDIA SECTION (Image or Video)
                Stack(
                  children: [
                    isVideo
                        // Video placeholder UI
                        ? GestureDetector(
                            onTap: () => _openVideo(data['url']),
                            child: Container(
                              height: 220,
                              width: double.infinity,
                              color: Colors.black,
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.play_circle_fill,
                                    size: 80,
                                    color: Colors.white,
                                  ),
                                  SizedBox(height: 10),
                                  Text(
                                    "Tap to Play Video",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        // Image display
                        : Image.network(
                            data['url'],
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),

                    // Favorite button overlay
                    Positioned(
                      top: 10,
                      right: 10,
                      child: CircleAvatar(
                        backgroundColor: Colors.black54,
                        child: IconButton(
                          icon: const Icon(Icons.favorite, color: Colors.red),
                          onPressed: () => _handleFavorite(data),
                        ),
                      ),
                    ),
                  ],
                ),

                // DATE + AUTHOR SECTION
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            "Date: ${formatDate(data['date'] ?? "")}",
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Author: ${data['copyright'] ?? "NASA"}",
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // TITLE SECTION
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    data['title'],
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),

                // DESCRIPTION SECTION
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    data['explanation'],
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}
