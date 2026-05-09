import 'dart:io'; // used to load local image files
import 'package:flutter/material.dart';

class ImageDetailScreen extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String description;
  final String date;
  final String author;

  const ImageDetailScreen({
    super.key,
    required this.imageUrl,
    required this.title,
    required this.description,
    required this.date,
    required this.author,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    // determines if the image path is local (offline) or from network
    final bool isLocal = imageUrl.startsWith('/');

    return Scaffold(
      appBar: AppBar(title: Text(title)),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // shows image from local storage or network based on path
            isLocal
                ? Image.file(
                    File(imageUrl),
                    width: double.infinity,
                    fit: BoxFit.cover,
                  )
                : Image.network(
                    imageUrl,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.broken_image, size: 100),
                  ),

            // displays date and author aligned to right
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text("Date: $date", style: textTheme.bodySmall),
                      Text("Author: $author", style: textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),

            // title section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(title, style: textTheme.titleLarge),
            ),

            // description section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(description, style: textTheme.bodyMedium),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
