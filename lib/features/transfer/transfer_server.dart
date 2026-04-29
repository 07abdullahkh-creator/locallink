// lib/features/transfer/transfer_server.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import '../../core/constants.dart';
import '../../core/models/device.dart';
import '../../core/models/transfer.dart';

typedef OnTransferProgress = void Function(TransferItem item);
typedef OnMessageReceived = void Function(String text, String peerId, String peerName);

class TransferServer {
  HttpServer? _server;
  final OnTransferProgress onProgress;
  final OnMessageReceived onMessage;
  final Device localDevice;

  TransferServer({
    required this.localDevice,
    required this.onProgress,
    required this.onMessage,
  });

  Future<void> start() async {
    final router = Router();

    // Health / info
    router.get(AppConstants.pingRoute, (Request req) {
      return Response.ok(
        jsonEncode(localDevice.toJson()),
        headers: {'Content-Type': 'application/json'},
      );
    });

    // File receive
    router.post(AppConstants.transferRoute, (Request req) async {
      return await _handleFileReceive(req);
    });

    // Message receive
    router.post(AppConstants.messageRoute, (Request req) async {
      return await _handleMessageReceive(req);
    });

    final handler = const Pipeline()
        .addMiddleware(_corsMiddleware())
        .addHandler(router.call);

    try {
      _server = await shelf_io.serve(
        handler,
        InternetAddress.anyIPv4,
        AppConstants.httpPort,
        shared: true,
      );
      debugPrint('LocalLink server running on port ${AppConstants.httpPort}');
    } catch (e) {
      debugPrint('Server start error: $e');
    }
  }

  Middleware _corsMiddleware() {
    return (Handler handler) {
      return (Request req) async {
        final res = await handler(req);
        return res.change(headers: {
          'Access-Control-Allow-Origin': '*',
          'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
          'Access-Control-Allow-Headers': '*',
        });
      };
    };
  }

  Future<Response> _handleFileReceive(Request req) async {
    try {
      final fileName = _decodeHeader(req.headers['x-file-name'] ?? 'file');
      final fileSize = int.tryParse(req.headers['x-file-size'] ?? '0') ?? 0;
      final senderId = req.headers['x-sender-id'] ?? '';
      final senderName = _decodeHeader(req.headers['x-sender-name'] ?? 'Unknown');

      final transferId = DateTime.now().millisecondsSinceEpoch.toString();

      // Notify: started
      var item = TransferItem(
        id: transferId,
        fileName: fileName,
        fileSize: fileSize,
        peerName: senderName,
        peerId: senderId,
        direction: TransferDirection.receiving,
        status: TransferStatus.inProgress,
        bytesTransferred: 0,
        timestamp: DateTime.now(),
      );
      onProgress(item);

      // Get save directory
      final dir = await _getDownloadDir();
      final savePath = p.join(dir, _sanitizeFilename(fileName));
      final file = File(savePath);
      final sink = file.openWrite();

      int received = 0;
      await for (final chunk in req.read()) {
        sink.add(chunk);
        received += chunk.length;
        // Update progress every ~1MB
        if (received % (1024 * 1024) < AppConstants.chunkSize) {
          item = item.copyWith(
            bytesTransferred: received,
            status: TransferStatus.inProgress,
          );
          onProgress(item);
        }
      }
      await sink.flush();
      await sink.close();

      item = item.copyWith(
        bytesTransferred: fileSize,
        status: TransferStatus.completed,
        savedPath: savePath,
      );
      onProgress(item);

      return Response.ok('{"status":"ok"}',
          headers: {'Content-Type': 'application/json'});
    } catch (e) {
      debugPrint('File receive error: $e');
      return Response.internalServerError(
          body: '{"error":"${e.toString()}"}',
          headers: {'Content-Type': 'application/json'});
    }
  }

  Future<Response> _handleMessageReceive(Request req) async {
    try {
      final body = await req.readAsString();
      final json = jsonDecode(body) as Map<String, dynamic>;
      final text = json['text'] ?? '';
      final senderId = json['senderId'] ?? '';
      final senderName = json['senderName'] ?? 'Unknown';
      onMessage(text, senderId, senderName);
      return Response.ok('{"status":"ok"}',
          headers: {'Content-Type': 'application/json'});
    } catch (e) {
      return Response.internalServerError(body: '{"error":"$e"}');
    }
  }

  Future<String> _getDownloadDir() async {
    try {
      if (Platform.isAndroid) {
        // Use external storage Downloads folder
        final ext = await getExternalStorageDirectory();
        if (ext != null) {
          final downloads = Directory(
              p.join(ext.parent.parent.parent.parent.path, 'Download', 'LocalLink'));
          if (!downloads.existsSync()) downloads.createSync(recursive: true);
          return downloads.path;
        }
      }
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, 'LocalLink Downloads'));
      if (!dir.existsSync()) dir.createSync(recursive: true);
      return dir.path;
    } catch (_) {
      final docs = await getApplicationDocumentsDirectory();
      return docs.path;
    }
  }

  String _sanitizeFilename(String name) {
    return name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  }

  String _decodeHeader(String value) {
    try {
      // Handle URI-encoded headers
      return Uri.decodeComponent(value);
    } catch (_) {
      return value;
    }
  }

  void stop() {
    _server?.close(force: true);
    _server = null;
  }
}
