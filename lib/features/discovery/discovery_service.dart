// lib/features/discovery/discovery_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:network_info_plus/network_info_plus.dart';
import '../../core/constants.dart';
import '../../core/models/device.dart';

class DiscoveryService extends ChangeNotifier {
  final Map<String, Device> _peers = {};
  RawDatagramSocket? _socket;
  Timer? _broadcastTimer;
  Timer? _cleanupTimer;
  Device? _localDevice;

  Map<String, Device> get peers => Map.unmodifiable(_peers);
  List<Device> get peerList =>
      _peers.values.where((d) => d.id != _localDevice?.id).toList();

  Device? get localDevice => _localDevice;

  Future<void> start(Device local) async {
    _localDevice = local;
    try {
      _socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        AppConstants.discoveryPort,
        reuseAddress: true,
        reusePort: !Platform.isWindows,
      );

      _socket!.broadcastEnabled = true;
      _socket!.listen(_onDatagram);

      _broadcastTimer = Timer.periodic(
        Duration(milliseconds: AppConstants.discoveryIntervalMs),
        (_) => _broadcast(),
      );

      _cleanupTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => _cleanup(),
      );

      _broadcast(); // immediate first broadcast
    } catch (e) {
      debugPrint('Discovery start error: $e');
    }
  }

  void _broadcast() {
    if (_localDevice == null || _socket == null) return;
    final payload = utf8.encode(_localDevice!.toBeacon());
    try {
      // Broadcast to subnet
      _socket!.send(
        payload,
        InternetAddress('255.255.255.255'),
        AppConstants.discoveryPort,
      );
    } catch (e) {
      debugPrint('Broadcast error: $e');
    }
  }

  void _onDatagram(RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    final dg = _socket?.receive();
    if (dg == null) return;

    try {
      final raw = utf8.decode(dg.data);
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final senderIp = dg.address.address;

      // Ignore self
      if (json['id'] == _localDevice?.id) return;

      final device = Device.fromJson(json, senderIp);
      final existing = _peers[device.id];

      if (existing == null || !existing.isOnline) {
        _peers[device.id] = device;
        notifyListeners();
      } else {
        // Just refresh lastSeen without rebuilding UI
        _peers[device.id] = existing.copyWith(lastSeen: DateTime.now());
      }
    } catch (_) {}
  }

  void _cleanup() {
    final stale = _peers.entries
        .where((e) => !e.value.isOnline)
        .map((e) => e.key)
        .toList();
    if (stale.isNotEmpty) {
      stale.forEach(_peers.remove);
      notifyListeners();
    }
  }

  void stop() {
    _broadcastTimer?.cancel();
    _cleanupTimer?.cancel();
    _socket?.close();
    _socket = null;
    _peers.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
