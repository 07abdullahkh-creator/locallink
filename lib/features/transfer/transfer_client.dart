// lib/features/transfer/transfer_client.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import '../../core/constants.dart';
import '../../core/models/device.dart';
import '../../core/models/transfer.dart';

class TransferClient {
  final Device localDevice;

  TransferClient({required this.localDevice});

  /// Sends a file to [target], calling [onProgress] as bytes are sent.
  Future<TransferItem> sendFile({
    required Device target,
    required String filePath,
    required void Function(TransferItem) onProgress,
  }) async {
    final file = File(filePath);
    final fileName = p.basename(filePath);
    final fileSize = await file.length();
    final transferId = '${DateTime.now().millisecondsSinceEpoch}';

    var item = TransferItem(
      id: transferId,
      fileName: fileName,
      fileSize: fileSize,
      filePath: filePath,
      peerName: target.name,
      peerId: target.id,
      direction: TransferDirection.sending,
      status: TransferStatus.inProgress,
      bytesTransferred: 0,
      timestamp: DateTime.now(),
    );
    onProgress(item);

    try {
      final uri = Uri.http('${target.ip}:${target.port}',
          AppConstants.transferRoute);

      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 10);

      final request = await client.postUrl(uri);

      // Headers
      request.headers.set('Content-Type', 'application/octet-stream');
      request.headers.set('Content-Length', fileSize.toString());
      request.headers.set('x-file-name', Uri.encodeComponent(fileName));
      request.headers.set('x-file-size', fileSize.toString());
      request.headers.set('x-sender-id', localDevice.id);
      request.headers.set('x-sender-name', Uri.encodeComponent(localDevice.name));
      request.headers.set('Transfer-Encoding', 'identity');

      // Stream file in chunks for progress tracking
      final fileStream = file.openRead();
      int sent = 0;
      await for (final chunk in fileStream) {
        request.add(chunk);
        sent += chunk.length;
        if (sent % (1024 * 1024) < AppConstants.chunkSize) {
          item = item.copyWith(bytesTransferred: sent);
          onProgress(item);
        }
      }

      final response = await request.close();
      await response.drain<void>();
      client.close();

      if (response.statusCode == 200) {
        item = item.copyWith(
          status: TransferStatus.completed,
          bytesTransferred: fileSize,
        );
      } else {
        item = item.copyWith(
          status: TransferStatus.failed,
          error: 'Server returned ${response.statusCode}',
        );
      }
    } catch (e) {
      debugPrint('Send file error: $e');
      item = item.copyWith(
        status: TransferStatus.failed,
        error: e.toString(),
      );
    }

    onProgress(item);
    return item;
  }

  /// Sends a text message to [target].
  Future<bool> sendMessage({
    required Device target,
    required String text,
  }) async {
    try {
      final uri = Uri.http(
          '${target.ip}:${target.port}', AppConstants.messageRoute);
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 5);
      final request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;
      final body = jsonEncode({
        'text': text,
        'senderId': localDevice.id,
        'senderName': localDevice.name,
      });
      request.contentLength = utf8.encode(body).length;
      request.write(body);
      final response = await request.close();
      await response.drain<void>();
      client.close();
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Send message error: $e');
      return false;
    }
  }

  /// Pings [target] to verify it's alive.
  Future<bool> ping(Device target) async {
    try {
      final uri = Uri.http('${target.ip}:${target.port}', AppConstants.pingRoute);
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 3);
      final req = await client.getUrl(uri);
      final res = await req.close();
      await res.drain<void>();
      client.close();
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
