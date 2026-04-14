import 'dart:io';
import 'dart:typed_data';

class VideoModel {
  final String id;
  final String path;
  final String title;
  final Duration duration;
  final Uint8List? thumbnail;
  final DateTime dateAdded;
  final int size;

  VideoModel({
    required this.id,
    required this.path,
    required this.title,
    required this.duration,
    required this.dateAdded,
    required this.size,
    this.thumbnail,
  });

  File get file => File(path);
}
