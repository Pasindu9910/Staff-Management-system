import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

// ---------------- MAIN MENU PAGE ----------------

class StudyPortalPage extends StatelessWidget {
  const StudyPortalPage({super.key});

  @override
  Widget build(BuildContext context) {
    final departments = [
      {"title": "Admin", "color": Colors.blue},
      {"title": "IT", "color": Colors.green},
      {"title": "Motor Underwriting Department", "color": Colors.orange},
      {"title": "Non Motor Underwriting Department", "color": Colors.purple},
      {"title": "Claim Department", "color": Colors.teal},
      {"title": "Finance", "color": Colors.red},
      {"title": "Legal", "color": Colors.brown},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text("Departments")),
      body: ListView.builder(
        itemCount: departments.length,
        itemBuilder: (context, index) {
          final dept = departments[index];
          return Padding(
            padding: const EdgeInsets.all(8.0),
            child: _buildDepartmentCard(
              context,
              dept["title"] as String,
              dept["color"] as Color,
            ),
          );
        },
      ),
    );
  }

  Widget _buildDepartmentCard(BuildContext context, String title, Color color) {
    return GestureDetector(
      onTap: () {
        // Navigate to a page depending on the department
        if (title == "IT") {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ITDepartmentPage()),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DepartmentDetailPage(title: title),
            ),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 6,
              offset: const Offset(2, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const Icon(Icons.business, size: 40, color: Colors.black54),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color.withOpacity(0.9),
                  fontSize: 16,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 18, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

// ---------------- GENERIC DEPARTMENT PAGE ----------------

class DepartmentDetailPage extends StatelessWidget {
  final String title;

  const DepartmentDetailPage({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          "$title Page Content",
          style: const TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}

// ---------------- IT DEPARTMENT PAGE (MULTIPLE VIDEOS) ----------------

class ITDepartmentPage extends StatelessWidget {
  const ITDepartmentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final videos = [
      {
        "title": "IT Training Session 1",
        "url":
            "https://drive.google.com/uc?export=download&id=1RzI3aUcB2zqAA3yHLrLf5NbdSShMVfHG",
      },
      {
        "title": "IT Training Session 2",
        "url":
            "https://drive.google.com/uc?export=download&id=1RzI3aUcB2zqAA3yHLrLf5NbdSShMVfHG",
      },
      {
        "title": "IT Training Session 3",
        "url":
            "https://drive.google.com/uc?export=download&id=1RzI3aUcB2zqAA3yHLrLf5NbdSShMVfHG",
      },
    ];

    return Scaffold(
      appBar: AppBar(title: const Text("IT Department")),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: videos.length,
        itemBuilder: (context, index) {
          final video = videos[index];
          return _buildVideoCard(context, video["title"]!, video["url"]!);
        },
      ),
    );
  }

  Widget _buildVideoCard(BuildContext context, String title, String url) {
    return FutureBuilder<Uint8List?>(
      future: VideoThumbnail.thumbnailData(
        video: url,
        imageFormat: ImageFormat.JPEG,
        maxWidth: 300, // thumbnail width
        quality: 75,
      ),
      builder: (context, snapshot) {
        final thumbnail = snapshot.data;

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => VideoPlayerPage(title: title, videoUrl: url),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 6,
                  offset: const Offset(2, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                      child: thumbnail != null
                          ? Image.memory(
                              thumbnail,
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            )
                          : Container(height: 180, color: Colors.black12),
                    ),
                    const Icon(
                      Icons.play_circle_fill,
                      size: 60,
                      color: Colors.green,
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ---------------- VIDEO PLAYER PAGE ----------------

class VideoPlayerPage extends StatefulWidget {
  final String title;
  final String videoUrl;

  const VideoPlayerPage({
    super.key,
    required this.title,
    required this.videoUrl,
  });

  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  late VideoPlayerController _controller;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) {
        setState(() {});
        _controller.play();
        _isPlaying = true;
      });

    _controller.addListener(() {
      setState(() {}); // updates progress bar
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _controller.value.isInitialized
          ? Column(
              children: [
                SizedBox(
                  height: 600, // fixed height
                  width: double.infinity,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      VideoPlayer(_controller),
                      if (!_controller.value.isPlaying)
                        const Icon(
                          Icons.play_circle_fill,
                          size: 80,
                          color: Colors.white70,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Text(_formatDuration(_controller.value.position)),
                    ),
                    Expanded(
                      child: VideoProgressIndicator(
                        _controller,
                        allowScrubbing: true,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        colors: VideoProgressColors(
                          playedColor: Colors.green,
                          bufferedColor: Colors.grey,
                          backgroundColor: Colors.grey.shade300,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Text(_formatDuration(_controller.value.duration)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FloatingActionButton(
                  onPressed: () {
                    setState(() {
                      _controller.value.isPlaying
                          ? _controller.pause()
                          : _controller.play();
                      _isPlaying = _controller.value.isPlaying;
                    });
                  },
                  child: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                ),
              ],
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }
}
