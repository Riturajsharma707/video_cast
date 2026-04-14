import 'dart:io';
import 'package:photo_manager/photo_manager.dart';
import '../models/video_model.dart';

class MediaService {
  static Future<List<VideoModel>> fetchLocalVideos() async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    
    if (!ps.isAuth && ps != PermissionState.limited) {
      return [];
    }

    // Load only the "All" album for speed
    List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.video,
      onlyAll: true,
    );

    if (albums.isEmpty) return [];

    final AssetPathEntity allVideoAlbum = albums.first;
    final int count = await allVideoAlbum.assetCountAsync;
    
    // Fetch asset metadata only (FAST)
    final List<AssetEntity> assets = await allVideoAlbum.getAssetListRange(
      start: 0,
      end: count > 3000 ? 3000 : count, 
    );

    List<VideoModel> videos = [];

    for (var asset in assets) {
      // Avoid awaiting expensive operations here
      // We'll get the path later if needed (player)
      // For now we use title and duration which are already in AssetEntity
      
      videos.add(VideoModel(
        id: asset.id,
        path: '', // Will fetch this on demand in the player
        title: asset.title ?? 'Video_${asset.id}',
        duration: Duration(seconds: asset.duration),
        dateAdded: asset.createDateTime,
        size: 0, // Will fetch on demand
        asset: asset,
      ));
    }

    // Sorting is fast
    videos.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    
    return videos;
  }
}
