import 'dart:ui';
import 'dart:typed_data';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:dlna_dart/dlna.dart';
import 'package:dlna_dart/xmlParser.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:photo_manager/photo_manager.dart';
import '../providers/video_provider.dart';
import '../providers/cast_provider.dart';
import 'player_screen.dart';
import '../models/video_model.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0F0F1E), Color(0xFF1A1A2E), Color(0xFF0F0F1E)],
                ),
              ),
            ),
          ),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                _buildAppBar(context),
                _buildVideoGrid(context),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCastDialog(context),
        icon: const Icon(Icons.cast),
        label: const Text('Connect TV'),
        backgroundColor: Theme.of(context).primaryColor,
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      floating: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Text(
        'My Gallery',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: Colors.white.withOpacity(0.9),
          letterSpacing: 1.2,
        ),
      ),
      actions: [
        IconButton(
          onPressed: () => Provider.of<VideoProvider>(context, listen: false).refresh(),
          icon: const Icon(Icons.refresh, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _buildVideoGrid(BuildContext context) {
    return Consumer<VideoProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.85,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => _buildShimmerCard(),
                childCount: 6,
              ),
            ),
          );
        }

        if (!provider.hasPermission) {
          return SliverFillRemaining(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_outline, size: 64, color: Colors.white24),
                  const SizedBox(height: 16),
                  const Text('Storage permission is required'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => provider.requestPermission(),
                    child: const Text('Grant Permission'),
                  ),
                ],
              ),
            ),
          );
        }

        if (provider.videos.isEmpty) {
          return const SliverFillRemaining(
            child: Center(child: Text('No videos found')),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.85,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => VideoCard(video: provider.videos[index]),
              childCount: provider.videos.length,
            ),
          ),
        );
      },
    );
  }

  Widget _buildShimmerCard() {
    return Shimmer.fromColors(
      baseColor: Colors.white.withOpacity(0.05),
      highlightColor: Colors.white.withOpacity(0.1),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  void _showCastDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _CastSheet(),
    );
  }
}

class VideoCard extends StatelessWidget {
  final VideoModel video;
  const VideoCard({super.key, required this.video});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        // Resolve path just before navigation
        final file = await video.asset.file;
        if (file != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PlayerScreen(
                video: video,
                resolvedPath: file.path, // Pass resolved path
              ),
            ),
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Lazy load thumbnail
            FutureBuilder<Uint8List?>(
              future: video.asset.thumbnailDataWithSize(const ThumbnailSize(300, 300)),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done && snapshot.hasData) {
                  return Image.memory(snapshot.data!, fit: BoxFit.cover);
                }
                return Container(color: Colors.black26);
              },
            ),
            
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                  ),
                ),
              ),
            ),
            const Center(
              child: CircleAvatar(
                backgroundColor: Colors.black38,
                child: Icon(Icons.play_arrow, color: Colors.white),
              ),
            ),
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDuration(video.duration),
                    style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitsMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitsSeconds = twoDigits(duration.inSeconds.remainder(60));
    if (duration.inHours > 0) return "${twoDigits(duration.inHours)}:$twoDigitsMinutes:$twoDigitsSeconds";
    return "$twoDigitsMinutes:$twoDigitsSeconds";
  }
}

class _CastSheet extends StatefulWidget {
  @override
  _CastSheetState createState() => _CastSheetState();
}

class _CastSheetState extends State<_CastSheet> {
  @override
  void initState() {
    super.initState();
    Provider.of<CastProvider>(context, listen: false).startDiscovery();
  }

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
      child: Container(
        height: 400,
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E30).withOpacity(0.8),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Connect TV', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Consumer<CastProvider>(
                  builder: (context, cast, _) => cast.isSearching
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : IconButton(onPressed: () => cast.startDiscovery(), icon: const Icon(Icons.refresh)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Make sure your TV is on the same Wi-Fi/Hotspot',
              style: TextStyle(fontSize: 12, color: Colors.white54),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Consumer<CastProvider>(
                builder: (context, cast, _) {
                  if (cast.devices.isEmpty) return const Center(child: Text('Searching...'));
                  return ListView.builder(
                    itemCount: cast.devices.length,
                    itemBuilder: (context, index) {
                      final device = cast.devices[index];
                      return ListTile(
                        leading: const Icon(Icons.tv, color: Colors.blue),
                        title: Text(device.info.friendlyName),
                        subtitle: Text(device.info.deviceType),
                        onTap: () {
                          cast.selectDevice(device);
                          Navigator.pop(context);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
