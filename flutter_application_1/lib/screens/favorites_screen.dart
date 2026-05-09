import 'dart:convert';
import 'dart:io'; // Used for local file access (offline images)
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'image_detail_screen.dart';
import 'video_detail_screen.dart';
import 'search_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Map<String, dynamic>> favorites = [];

  @override
  void initState() {
    super.initState();
    // Load saved favorites when screen starts
    _loadFavorites();
  }

  // Load favorites from SharedPreferences and decode JSON
  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList('favorites') ?? [];

    setState(() {
      favorites = data
          .map((e) => Map<String, dynamic>.from(jsonDecode(e)))
          .toList();
    });
  }

  // Remove item from favorites list and update storage
  Future<void> _removeFavorite(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList('favorites') ?? [];

    data.removeAt(index);
    await prefs.setStringList('favorites', data);
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Removed from favorites")));

    _loadFavorites();
  }

  // Opens video externally (browser or YouTube app)
  Future<void> _openInBrowser(String url) async {
    final uri = Uri.parse(url);

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Could not open video")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text("Favorites", style: textTheme.titleLarge),
        actions: [
          // Navigate to search screen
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

      body: favorites.isEmpty
          ? Center(child: Text("No favorites yet", style: textTheme.bodyMedium))
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.75,
              ),
              itemCount: favorites.length,

              itemBuilder: (context, index) {
                final item = favorites[index];
                final bool isVideo = item['mediaType'] == 'video';

                final title = item['title'] ?? "No title";
                final thumbnail = item['thumbnail'] ?? "";
                final imageUrl = item['imageUrl'] ?? thumbnail;
                final videoUrl = item['videoUrl'] ?? "";

                final localPath = item['localPath']; // local stored image path

                final description = (item['description'] ?? "").toLowerCase();

                final date = item['date'] ?? "Unknown";
                final author = item['author'] ?? "NASA";

                // Decide whether to load image from local storage or network
                Widget imageWidget;

                if (!isVideo &&
                    localPath != null &&
                    File(localPath).existsSync()) {
                  // Load offline image if available
                  imageWidget = Image.file(
                    File(localPath),
                    fit: BoxFit.cover,
                    width: double.infinity,
                  );
                } else {
                  // Fallback to online image
                  imageWidget = Image.network(
                    thumbnail,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.broken_image),
                  );
                }

                return Stack(
                  children: [
                    GestureDetector(
                      onTap: () {
                        // Handle video tap
                        if (isVideo) {
                          // Special case: APOD video opens in browser
                          if (description.contains("video")) {
                            final urlToOpen = videoUrl.isNotEmpty
                                ? videoUrl
                                : thumbnail;

                            if (urlToOpen.isNotEmpty) {
                              _openInBrowser(urlToOpen);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Video not available"),
                                ),
                              );
                            }
                          }
                          // Normal video screen
                          else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => VideoDetailScreen(
                                  videoUrl: videoUrl,
                                  title: title,
                                  description: description,
                                  date: date,
                                  author: author,
                                ),
                              ),
                            );
                          }
                        }
                        // Handle image tap
                        else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ImageDetailScreen(
                                imageUrl:
                                    localPath ??
                                    imageUrl, // use offline if available
                                title: title,
                                description: description,
                                date: date,
                                author: author,
                              ),
                            ),
                          );
                        }
                      },

                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),

                        child: Column(
                          children: [
                            Expanded(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  imageWidget, // displays image (offline/online)

                                  if (isVideo)
                                    const Icon(
                                      Icons.play_circle_fill,
                                      color: Colors.white,
                                      size: 45,
                                    ),
                                ],
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Delete button overlay
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.black54,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.delete, size: 16),
                          color: Colors.white,
                          onPressed: () => _removeFavorite(index),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
