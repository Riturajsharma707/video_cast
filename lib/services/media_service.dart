import 'dart:io';
import 'dart:typed_data';
import 'package:photo_manager/photo_manager.dart';
import '../models/video_model.dart';

class MediaService {
  static Future<List<VideoModel>> fetchLocalVideos() async {
    // 1. Check and request permissions properly
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    
    if (ps == PermissionState.denied || ps == PermissionState.restricted) {
      print('Permission denied');
      return [];
    }

    // Handle limited permission on iOS/Android 14
    // We proceed if it's authorized or limited (authorized is for all, limited is for some)
    if (!ps.isAuth && ps != PermissionState.limited) {
      return [];
    }

    // 2. Get all videos from the 'Recent' or 'All' album (Most reliable way)
    List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.video,
      onlyAll: true, // This gets the "Recent" or "All" album which contains everything
    );

    if (albums.isEmpty) {
      print('No albums found');
      return [];
    }

    final AssetPathEntity allVideoAlbum = albums.first;
    
    // 3. Fetch assets from this album
    final int count = await allVideoAlbum.assetCountAsync;
    final List<AssetEntity> assets = await allVideoAlbum.getAssetListRange(
      start: 0,
      end: count > 2000 ? 2000 : count, // Limit to 2000 for performance
    );

    List<VideoModel> videos = [];

    for (var asset in assets) {
      try {
        final File? file = await asset.file;
        if (file == null) {
          print('File is null for asset: ${asset.title}');
          continue;
        }

        // Only add if file actually exists and is readable
        if (!file.existsSync()) continue;

        final Uint8List? thumb = await asset.thumbnailDataWithSize(
          const ThumbnailSize(400, 400),
          quality: 80,
        );

        videos.add(VideoModel(
          id: asset.id,
          path: file.path,
          title: asset.title ?? 'Video_${asset.id}',
          duration: Duration(seconds: asset.duration),
          dateAdded: asset.createDateTime,
          size: file.lengthSync(),
          thumbnail: thumb,
        ));
      } catch (e) {
        print('Error processing asset ${asset.id}: $e');
      }
    }

    // Sort by date added (newest first)
    videos.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    
    print('Found ${videos.length} videos');
    return videos;
  }
}
