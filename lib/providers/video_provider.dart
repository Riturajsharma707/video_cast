import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import '../models/video_model.dart';
import '../services/media_service.dart';

class VideoProvider with ChangeNotifier {
  List<VideoModel> _videos = [];
  bool _isLoading = false;
  bool _hasPermission = true;

  List<VideoModel> get videos => _videos;
  bool get isLoading => _isLoading;
  bool get hasPermission => _hasPermission;

  Future<void> loadVideos() async {
    _isLoading = true;
    notifyListeners();

    try {
      final PermissionState ps = await PhotoManager.requestPermissionExtend();
      _hasPermission = ps.isAuth || ps == PermissionState.limited;
      
      if (_hasPermission) {
        _videos = await MediaService.fetchLocalVideos();
      } else {
        _videos = [];
      }
    } catch (e) {
      print('Error loading videos: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> requestPermission() async {
    await PhotoManager.openSetting();
    await loadVideos();
  }

  void refresh() => loadVideos();
}
