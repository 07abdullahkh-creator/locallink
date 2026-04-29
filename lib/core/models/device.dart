// lib/core/models/device.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';

enum DevicePlatform { android, windows, linux, macos, ios, unknown }

@immutable
class Device {
  final String id;
  final String name;
  final String ip;
  final int port;
  final DevicePlatform platform;
  final DateTime lastSeen;

  const Device({
    required this.id,
    required this.name,
    required this.ip,
    required this.port,
    required this.platform,
    required this.lastSeen,
  });

  String get platformIcon {
    switch (platform) {
      case DevicePlatform.android:
        return '🤖';
      case DevicePlatform.windows:
        return '🪟';
      case DevicePlatform.linux:
        return '🐧';
      case DevicePlatform.macos:
        return '🍎';
      case DevicePlatform.ios:
        return '📱';
      case DevicePlatform.unknown:
        return '💻';
    }
  }

  String get platformLabel {
    return platform.name[0].toUpperCase() + platform.name.substring(1);
  }

  bool get isOnline =>
      DateTime.now().difference(lastSeen).inMilliseconds <
      6000;

  Device copyWith({DateTime? lastSeen}) {
    return Device(
      id: id,
      name: name,
      ip: ip,
      port: port,
      platform: platform,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'port': port,
        'platform': platform.name,
        'protocol': '1',
      };

  factory Device.fromJson(Map<String, dynamic> json, String ip) {
    DevicePlatform plat;
    try {
      plat = DevicePlatform.values.byName(json['platform'] ?? 'unknown');
    } catch (_) {
      plat = DevicePlatform.unknown;
    }
    return Device(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown',
      ip: ip,
      port: json['port'] ?? 53317,
      platform: plat,
      lastSeen: DateTime.now(),
    );
  }

  String toBeacon() => jsonEncode(toJson());

  @override
  bool operator ==(Object other) =>
      other is Device && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
