import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'search_screen.dart';
import 'image_detail_screen.dart';
import 'video_detail_screen.dart';
import '../services/nasa_media_service.dart';
import '../services/image_storage_service.dart'; 

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  // Handles adding items to favorites with duplicate prevention
  // Also downloads image locally for offline access (images only)
  Future<void> _addToFavorites(
    BuildContext context,
    Map<String, dynamic> item,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> favorites = prefs.getStringList('favorites') ?? [];

    final bool isVideo = item['mediaType'] == 'video';

    Map<String, dynamic> newItem = Map.from(item);

    // Check duplicates based on unique URL (image or video)
    bool alreadyExists = favorites.any((e) {
      final decoded = jsonDecode(e);

      if (isVideo) {
        return decoded['videoUrl'] == item['videoUrl'];
      } else {
        return decoded['imageUrl'] == item['imageUrl'];
      }
    });

    if (alreadyExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Already in favorites"),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    // Download image before saving (required for offline usage)
    if (!isVideo) {
      final localPath = await ImageStorageService.downloadAndSaveImage(
        item['imageUrl'],
      );

      if (localPath == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to download image")),
        );
        return;
      }

      newItem['localPath'] = localPath;
    }

    // Save updated favorites list
    favorites.add(jsonEncode(newItem));
    await prefs.setStringList('favorites', favorites);

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Added to favorites"),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Explore NASA Media",
          style: Theme.of(context).textTheme.titleLarge,
        ),
        actions: [
          // Navigates to search screen
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              );
            },
          ),
        ],
      ),

      // Fetch and display media in grid layout
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: NasaMediaService.fetchExploreMedia(),
        builder: (context, snapshot) {
          // Loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Error or empty state
          if (!snapshot.hasData || snapshot.hasError) {
            return const Center(child: Text("No NASA media found"));
          }

          final mediaList = snapshot.data!;

          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.75,
            ),
            itemCount: mediaList.length,

            itemBuilder: (context, index) {
              final item = mediaList[index];
              final bool isVideo = item['mediaType'] == 'video';

              return Stack(
                children: [
                  // Card tap navigates to respective detail screen
                  GestureDetector(
                    onTap: () {
                      if (isVideo) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VideoDetailScreen(
                              videoUrl: item['videoUrl'] ?? "",
                              title: item['title'],
                              description:
                                  item['description'] ??
                                  "No description available",
                              date: item['date'] ?? "Unknown",
                              author: item['author'] ?? "NASA",
                            ),
                          ),
                        );
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ImageDetailScreen(
                              imageUrl: item['imageUrl'] ?? item['thumbnail'],
                              title: item['title'],
                              description:
                                  item['description'] ??
                                  "No description available",
                              date: item['date'] ?? "Unknown",
                              author: item['author'] ?? "NASA",
                            ),
                          ),
                        );
                      }
                    },

                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          // Thumbnail with optional play icon for videos
                          Expanded(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Image.network(
                                  item['thumbnail'],
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.broken_image),
                                ),

                                if (isVideo)
                                  const Icon(
                                    Icons.play_circle_fill,
                                    size: 48,
                                    color: Colors.white,
                                  ),
                              ],
                            ),
                          ),

                          // Title text
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              item['title'],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Favorite button overlay
                  Positioned(
                    top: 8,
                    right: 8,
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.black54,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.favorite,
                          color: Colors.red,
                          size: 16,
                        ),
                        onPressed: () => _addToFavorites(context, item),
                      ),
                    ),
                  ),

                  // Media type label (VIDEO / IMAGE)
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isVideo ? "VIDEO" : "IMAGE",
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
