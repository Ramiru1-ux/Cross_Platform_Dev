import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'image_detail_screen.dart';
import 'video_detail_screen.dart';
import '../services/image_storage_service.dart'; // used for saving images offline

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<String> recentSearches = [];
  List<Map<String, dynamic>> results = [];
  bool loading = false;

  static const String _storageKey = 'recent_searches';

  @override
  void initState() {
    super.initState();
    // load saved search history on start
    _loadSearches();
  }

  // Load recent searches from local storage
  Future<void> _loadSearches() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      recentSearches = prefs.getStringList(_storageKey) ?? [];
    });
  }

  // Save updated search history
  Future<void> _saveSearches() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, recentSearches);
  }

  // Adds item to favorites with duplicate check and offline image support
  Future<void> _addToFavorites(Map<String, dynamic> item) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> favorites = prefs.getStringList('favorites') ?? [];

    final bool isVideo = item['mediaType'] == 'video';

    Map<String, dynamic> newItem = Map.from(item);

    // check duplicates using unique URL
    bool alreadyExists = favorites.any((e) {
      final decoded = jsonDecode(e);

      if (isVideo) {
        return decoded['videoUrl'] == item['videoUrl'];
      } else {
        return decoded['imageUrl'] == item['imageUrl'];
      }
    });

    if (alreadyExists) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Already in favorites")));
      return;
    }

    // download image before saving (for offline use)
    if (!isVideo) {
      final localPath = await ImageStorageService.downloadAndSaveImage(
        item['imageUrl'],
      );

      if (localPath == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to download image")),
        );
        return;
      }

      newItem['localPath'] = localPath;
    }

    // save to SharedPreferences
    favorites.add(jsonEncode(newItem));
    await prefs.setStringList('favorites', favorites);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Added to favorites")));
  }

  // Adds new search term and triggers API search
  void _addSearch(String value) {
    final search = value.trim();
    if (search.isEmpty) return;

    setState(() {
      recentSearches.remove(search);
      recentSearches.insert(0, search);

      if (recentSearches.length > 10) {
        recentSearches.removeLast();
      }
    });

    _saveSearches();
    _searchController.clear();
    _searchMedia(search);
  }

  // Removes a search from history
  void _removeSearch(int index) {
    setState(() {
      recentSearches.removeAt(index);
    });

    _saveSearches();
  }

  // Calls NASA API and maps results into usable format
  Future<void> _searchMedia(String query) async {
    setState(() {
      loading = true;
      results.clear();
    });

    final url = Uri.parse(
      "https://images-api.nasa.gov/search?q=$query&media_type=image,video",
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      final List items = decoded['collection']['items'];

      List<Map<String, dynamic>> temp = [];

      for (final item in items) {
        if (item['data'] == null || item['links'] == null) continue;

        final dataItem = item['data'][0];
        final mediaType = dataItem['media_type'];

        // extract only needed fields for UI
        temp.add({
          "title": dataItem['title'] ?? "No title",
          "description": dataItem['description'] ?? "No description available",
          "date": dataItem['date_created'] ?? "Unknown",
          "author": dataItem['center'] ?? "NASA",

          "mediaType": mediaType,
          "thumbnail": item['links'][0]['href'],
          "imageUrl": mediaType == "image" ? item['links'][0]['href'] : null,
          "videoUrl": mediaType == "video" ? dataItem['nasa_id'] : null,
        });
      }

      setState(() {
        results = temp;
        loading = false;
      });
    } else {
      setState(() {
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text("Search NASA Media", style: textTheme.titleLarge),
      ),

      body: Column(
        children: [
          // search input field
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: "Search images or videos",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: _addSearch,
            ),
          ),

          const Divider(),

          // shows loading, results, or search history
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : results.isNotEmpty
                ? ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final item = results[index];
                      final bool isVideo = item['mediaType'] == 'video';

                      final title = item['title'] ?? "No title";
                      final description = item['description'] ?? "";
                      final date = item['date'] ?? "Unknown";
                      final author = item['author'] ?? "NASA";

                      return ListTile(
                        leading: Image.network(
                          item['thumbnail'],
                          width: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.broken_image),
                        ),

                        title: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium,
                        ),

                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isVideo ? Icons.play_circle_fill : Icons.image,
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              icon: const Icon(
                                Icons.favorite,
                                color: Colors.red,
                              ),
                              onPressed: () => _addToFavorites(item),
                            ),
                          ],
                        ),

                        // navigate to detail screen based on media type
                        onTap: () {
                          if (isVideo) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => VideoDetailScreen(
                                  videoUrl: item['videoUrl'] ?? "",
                                  title: title,
                                  description: description,
                                  date: date,
                                  author: author,
                                ),
                              ),
                            );
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ImageDetailScreen(
                                  imageUrl:
                                      item['imageUrl'] ?? item['thumbnail'],
                                  title: title,
                                  description: description,
                                  date: date,
                                  author: author,
                                ),
                              ),
                            );
                          }
                        },
                      );
                    },
                  )
                : recentSearches.isEmpty
                ? Center(
                    child: Text(
                      "No recent searches",
                      style: textTheme.bodyMedium,
                    ),
                  )
                : ListView.builder(
                    itemCount: recentSearches.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        leading: const Icon(Icons.history),
                        title: Text(
                          recentSearches[index],
                          style: textTheme.bodyMedium,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => _removeSearch(index),
                        ),
                        onTap: () => _searchMedia(recentSearches[index]),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
