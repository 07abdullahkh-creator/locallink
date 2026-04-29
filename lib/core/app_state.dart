// lib/core/app_state.dart
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../core/constants.dart';
import '../core/models/device.dart';
import '../core/models/transfer.dart';
import '../features/discovery/discovery_service.dart';
import '../features/transfer/transfer_client.dart';
import '../features/transfer/transfer_server.dart';

class AppState extends ChangeNotifier {
  // Services
  final DiscoveryService discoveryService = DiscoveryService();
  TransferServer? _server;
  TransferClient? _client;

  // Local device info
  Device? _localDevice;
  Device? get localDevice => _localDevice;

  // Transfers
  final List<TransferItem> _transfers = [];
  List<TransferItem> get transfers => List.unmodifiable(_transfers);

  // Messages
  final List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  // UI state
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;
  String? _error;
  String? get error => _error;

  // Active send state
  bool _isSending = false;
  bool get isSending => _isSending;

  Future<void> initialize() async {
    try {
      final id = const Uuid().v4();
      final name = await _getDeviceName();
      final platform = _getCurrentPlatform();

      _localDevice = Device(
        id: id,
        name: name,
        ip: '0.0.0.0',
        port: AppConstants.httpPort,
        platform: platform,
        lastSeen: DateTime.now(),
      );

      // Start HTTP server
      _server = TransferServer(
        localDevice: _localDevice!,
        onProgress: _onIncomingProgress,
        onMessage: _onMessageReceived,
      );
      await _server!.start();

      // Start client
      _client = TransferClient(localDevice: _localDevice!);

      // Start discovery
      await discoveryService.start(_localDevice!);

      _isInitialized = true;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  void _onIncomingProgress(TransferItem item) {
    final idx = _transfers.indexWhere((t) => t.id == item.id);
    if (idx == -1) {
      _transfers.insert(0, item);
    } else {
      _transfers[idx] = item;
    }
    notifyListeners();
  }

  void _onMessageReceived(String text, String peerId, String peerName) {
    _messages.insert(
      0,
      ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: text,
        peerName: peerName,
        peerId: peerId,
        isOutgoing: false,
        timestamp: DateTime.now(),
        status: MessageStatus.sent,
      ),
    );
    notifyListeners();
  }

  Future<void> sendFile(Device target, String filePath) async {
    if (_client == null) return;
    _isSending = true;
    notifyListeners();

    await _client!.sendFile(
      target: target,
      filePath: filePath,
      onProgress: (item) {
        final idx = _transfers.indexWhere((t) => t.id == item.id);
        if (idx == -1) {
          _transfers.insert(0, item);
        } else {
          _transfers[idx] = item;
        }
        if (item.status == TransferStatus.completed ||
            item.status == TransferStatus.failed) {
          _isSending = false;
        }
        notifyListeners();
      },
    );

    _isSending = false;
    notifyListeners();
  }

  Future<bool> sendMessage(Device target, String text) async {
    if (_client == null) return false;

    final success = await _client!.sendMessage(target: target, text: text);
    final msg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      peerName: target.name,
      peerId: target.id,
      isOutgoing: true,
      timestamp: DateTime.now(),
      status: success ? MessageStatus.sent : MessageStatus.failed,
    );
    _messages.insert(0, msg);
    notifyListeners();
    return success;
  }

  Future<String> _getDeviceName() async {
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final d = await info.androidInfo;
        return '${d.brand} ${d.model}';
      } else if (Platform.isWindows) {
        final d = await info.windowsInfo;
        return d.computerName;
      } else if (Platform.isLinux) {
        final d = await info.linuxInfo;
        return d.prettyName;
      } else if (Platform.isMacOS) {
        final d = await info.macOsInfo;
        return d.computerName;
      }
    } catch (_) {}
    return 'LocalLink Device';
  }

  DevicePlatform _getCurrentPlatform() {
    if (Platform.isAndroid) return DevicePlatform.android;
    if (Platform.isWindows) return DevicePlatform.windows;
    if (Platform.isLinux) return DevicePlatform.linux;
    if (Platform.isMacOS) return DevicePlatform.macos;
    if (Platform.isIOS) return DevicePlatform.ios;
    return DevicePlatform.unknown;
  }

  @override
  void dispose() {
    discoveryService.dispose();
    _server?.stop();
    super.dispose();
  }
}
