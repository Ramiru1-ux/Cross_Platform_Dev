import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';
import '../services/nasa_media_service.dart';

class VideoDetailScreen extends StatefulWidget {
  final String videoUrl;
  final String title;
  final String description;
  final String date;
  final String author;

  const VideoDetailScreen({
    super.key,
    required this.videoUrl,
    required this.title,
    required this.description,
    required this.date,
    required this.author,
  });

  @override
  State<VideoDetailScreen> createState() => _VideoDetailScreenState();
}

class _VideoDetailScreenState extends State<VideoDetailScreen> {
  VideoPlayerController? _controller;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    // initialize video loading process
    _initVideo();
  }

  // fetches MP4 URL, handles web/mobile differently, and initializes player
  Future<void> _initVideo() async {
    try {
      final mp4 = await NasaMediaService.fetchVideoMp4(widget.videoUrl);

      if (mp4 == null) {
        setState(() {
          _error = true;
          _loading = false;
        });
        return;
      }

      // web cannot use video_player → open externally
      if (kIsWeb) {
        final uri = Uri.parse(mp4);
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (mounted) Navigator.pop(context);
        return;
      }

      // initialize video player for mobile platforms
      _controller = VideoPlayerController.networkUrl(Uri.parse(mp4));
      await _controller!.initialize();
      await _controller!.play();

      setState(() {
        _loading = false;
      });
    } catch (_) {
      // handle errors during fetch or initialization
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    // dispose controller to free resources
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(widget.title)),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // video player / loading / error states
            Container(
              color: Colors.black,
              child: Center(
                child: _loading
                    ? const Padding(
                        padding: EdgeInsets.all(40),
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : _error
                    ? const Padding(
                        padding: EdgeInsets.all(40),
                        child: Text(
                          "❌ Video not available",
                          style: TextStyle(color: Colors.white),
                        ),
                      )
                    : AspectRatio(
                        aspectRatio: _controller!.value.aspectRatio,
                        child: VideoPlayer(_controller!),
                      ),
              ),
            ),

            // details section below video
            Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // date and author aligned to right
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              "Date: ${widget.date}",
                              style: textTheme.bodySmall,
                            ),
                            Text(
                              "Author: ${widget.author}",
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // title section
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(widget.title, style: textTheme.titleLarge),
                  ),

                  // description section
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      widget.description,
                      style: textTheme.bodyMedium,
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
