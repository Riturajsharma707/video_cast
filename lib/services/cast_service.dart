import 'dart:io';
import 'package:dlna_dart/dlna.dart';
import 'package:dlna_dart/xmlParser.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf/shelf.dart';
import 'dart:async';

class CastService {
  HttpServer? _server;
  final DLNAManager _dlnaManager = DLNAManager();
  final StreamController<List<DLNADevice>> _devicesController = StreamController<List<DLNADevice>>.broadcast();

  Stream<List<DLNADevice>> get devicesStream => _devicesController.stream;

  void startDiscovery() async {
    final m = await _dlnaManager.start();
    m.devices.stream.listen((deviceMap) {
      _devicesController.add(deviceMap.values.toList());
    });
  }

  void stopDiscovery() {
    _dlnaManager.stop();
  }

  Future<String?> startLocalServer(String filePath) async {
    try {
      if (_server != null) {
        await _server!.close(force: true);
      }

      final file = File(filePath);
      if (!file.existsSync()) return null;

      final handler = const Pipeline()
          .addMiddleware(logRequests())
          .addHandler((Request request) {
            final responseFile = File(filePath);
            return Response.ok(
              responseFile.openRead(),
              headers: {
                'Content-Type': 'video/mp4',
                'Accept-Ranges': 'bytes',
                'Content-Length': responseFile.lengthSync().toString(),
              },
            );
          });

      final info = NetworkInfo();
      final ip = await info.getWifiIP();
      
      if (ip == null) return null;

      _server = await shelf_io.serve(handler, ip, 8080);
      print('Serving at http://${_server!.address.host}:${_server!.port}');

      return 'http://$ip:8080';
    } catch (e) {
      print('Error starting server: $e');
      return null;
    }
  }

  Future<void> stopServer() async {
    await _server?.close(force: true);
    _server = null;
  }

  Future<void> castToDevice(DLNADevice device, String url, String title) async {
    await device.setUrl(url, title: title, type: PlayType.Video);
    await device.play();
  }
}
