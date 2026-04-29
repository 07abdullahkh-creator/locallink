// lib/core/models/transfer.dart
import 'package:flutter/foundation.dart';

enum TransferStatus { pending, inProgress, completed, failed, cancelled }
enum TransferDirection { sending, receiving }

@immutable
class TransferItem {
  final String id;
  final String fileName;
  final int fileSize;
  final String? filePath;
  final String peerName;
  final String peerId;
  final TransferDirection direction;
  final TransferStatus status;
  final int bytesTransferred;
  final DateTime timestamp;
  final String? error;
  final String? savedPath;

  const TransferItem({
    required this.id,
    required this.fileName,
    required this.fileSize,
    this.filePath,
    required this.peerName,
    required this.peerId,
    required this.direction,
    required this.status,
    required this.bytesTransferred,
    required this.timestamp,
    this.error,
    this.savedPath,
  });

  double get progress =>
      fileSize > 0 ? (bytesTransferred / fileSize).clamp(0.0, 1.0) : 0.0;

  double get speedMbps {
    final elapsed =
        DateTime.now().difference(timestamp).inMilliseconds / 1000.0;
    if (elapsed <= 0) return 0;
    return (bytesTransferred / elapsed) / (1024 * 1024);
  }

  String get fileSizeFormatted => _formatBytes(fileSize);
  String get transferredFormatted => _formatBytes(bytesTransferred);

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  TransferItem copyWith({
    TransferStatus? status,
    int? bytesTransferred,
    String? error,
    String? savedPath,
  }) {
    return TransferItem(
      id: id,
      fileName: fileName,
      fileSize: fileSize,
      filePath: filePath,
      peerName: peerName,
      peerId: peerId,
      direction: direction,
      status: status ?? this.status,
      bytesTransferred: bytesTransferred ?? this.bytesTransferred,
      timestamp: timestamp,
      error: error ?? this.error,
      savedPath: savedPath ?? this.savedPath,
    );
  }
}

// ---------- Chat Message ----------

enum MessageStatus { sending, sent, failed }

@immutable
class ChatMessage {
  final String id;
  final String text;
  final String peerName;
  final String peerId;
  final bool isOutgoing;
  final DateTime timestamp;
  final MessageStatus status;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.peerName,
    required this.peerId,
    required this.isOutgoing,
    required this.timestamp,
    required this.status,
  });
}
