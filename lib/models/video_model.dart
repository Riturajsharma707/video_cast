import 'package:photo_manager/photo_manager.dart';

class VideoModel {
  final String id;
  final String path;
  final String title;
  final Duration duration;
  final DateTime dateAdded;
  final int size;
  final AssetEntity asset; // Store asset for lazy loading

  VideoModel({
    required this.id,
    required this.path,
    required this.title,
    required this.duration,
    required this.dateAdded,
    required this.size,
    required this.asset,
  });
}
