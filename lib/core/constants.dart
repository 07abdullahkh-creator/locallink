// lib/core/constants.dart
class AppConstants {
  static const String appName = 'LocalLink';
  static const String appVersion = '1.0.0';

  // Network
  static const int httpPort = 53317;
  static const int discoveryPort = 53318;
  static const String discoveryMulticast = '224.0.0.167';
  static const int discoveryIntervalMs = 2000;
  static const int peerTimeoutMs = 6000;

  // Transfer
  static const int chunkSize = 1024 * 512; // 512 KB chunks
  static const String transferRoute = '/transfer';
  static const String infoRoute = '/info';
  static const String messageRoute = '/message';
  static const String pingRoute = '/ping';

  // Service
  static const String serviceType = '_locallink._tcp';
  static const String protocolVersion = '1';
}
