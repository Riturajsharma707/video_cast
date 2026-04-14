import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';
import 'package:dlna_dart/dlna.dart';
import 'package:dlna_dart/xmlParser.dart';
import '../services/cast_service.dart';

class CastProvider with ChangeNotifier {
  final CastService _castService = CastService();
  List<DLNADevice> _devices = [];
  bool _isSearching = false;
  DLNADevice? _selectedDevice;

  List<DLNADevice> get devices => _devices;
  bool get isSearching => _isSearching;
  DLNADevice? get selectedDevice => _selectedDevice;

  CastProvider() {
    _castService.devicesStream.listen((deviceList) {
      _devices = deviceList;
      Future.microtask(() => notifyListeners());
    });
  }

  void startDiscovery() async {
    // Request network-related permissions for Android 13+
    await [
      Permission.location,
      Permission.nearbyWifiDevices,
    ].request();

    _isSearching = true;
    _castService.startDiscovery();
    Future.microtask(() => notifyListeners());
  }

  void stopDiscovery() {
    _isSearching = false;
    _castService.stopDiscovery();
    Future.microtask(() => notifyListeners());
  }

  void selectDevice(DLNADevice device) {
    _selectedDevice = device;
    Future.microtask(() => notifyListeners());
  }

  Future<void> castVideo(String filePath, String title) async {
    if (_selectedDevice == null) return;

    final url = await _castService.startLocalServer(filePath);
    if (url != null) {
      print('Casting $url to ${_selectedDevice!.info.friendlyName}');
      await _castService.castToDevice(_selectedDevice!, url, title);
    }
  }

  Future<void> stopCasting() async {
    await _castService.stopServer();
    notifyListeners();
  }
}
