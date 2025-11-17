import 'dart:async';

import 'package:flutter/foundation.dart';

import 'network_watcher_platform_interface.dart';

/// Represents the type of network connection.
enum ConnectivityType {
  /// No network connection
  none,

  /// WiFi connection
  wifi,

  /// Mobile/Cellular connection
  mobile,

  /// Ethernet connection
  ethernet,

  /// Bluetooth connection
  bluetooth,

  /// VPN connection
  vpn,

  /// Other type of connection
  other,
}

/// Result of a connectivity check containing one or more connection types.
class ConnectivityResult {
  /// List of active connection types
  final List<ConnectivityType> types;

  const ConnectivityResult(this.types);

  /// Whether there is any network connection
  bool get isConnected =>
      types.isNotEmpty && !types.contains(ConnectivityType.none);

  /// Whether connected to WiFi
  bool get isWifi => types.contains(ConnectivityType.wifi);

  /// Whether connected to mobile data
  bool get isMobile => types.contains(ConnectivityType.mobile);

  /// Whether connected to ethernet
  bool get isEthernet => types.contains(ConnectivityType.ethernet);

  /// Whether connected via VPN
  bool get isVpn => types.contains(ConnectivityType.vpn);

  /// Whether connected via bluetooth
  bool get isBluetooth => types.contains(ConnectivityType.bluetooth);

  @override
  String toString() =>
      'ConnectivityResult(${types.map((t) => t.name).join(', ')})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConnectivityResult &&
          runtimeType == other.runtimeType &&
          _listEquals(types, other.types);

  @override
  int get hashCode => types.fold(0, (prev, element) => prev ^ element.hashCode);

  bool _listEquals<T>(List<T>? a, List<T>? b) {
    if (a == null) return b == null;
    if (b == null || a.length != b.length) return false;
    for (int index = 0; index < a.length; index += 1) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }
}

/// Main class for monitoring network connectivity.
class NetworkWatcher {
  NetworkWatcher._();

  static final NetworkWatcher _instance = NetworkWatcher._();

  /// Singleton instance of NetworkWatcher
  static NetworkWatcher get instance => _instance;

  Stream<ConnectivityResult>? _onConnectivityChanged;

  /// Stream of connectivity changes.
  ///
  /// Emits [ConnectivityResult] whenever network connectivity changes.
  /// The stream will emit the current connectivity status immediately upon subscription.
  ///
  /// Example:
  /// ```dart
  /// NetworkWatcher.instance.onConnectivityChanged.listen((result) {
  ///   if (result.isConnected) {
  ///     print('Connected via: ${result.types}');
  ///   } else {
  ///     print('No connection');
  ///   }
  /// });
  /// ```
  Stream<ConnectivityResult> get onConnectivityChanged {
    _onConnectivityChanged ??= NetworkWatcherPlatform
        .instance
        .onConnectivityChanged
        .map(_parseConnectivityResult)
        .handleError((error) {
          // Log error but don't break the stream
          if (kDebugMode) {
            debugPrint('NetworkWatcher error: $error');
          }
          return ConnectivityResult([ConnectivityType.none]);
        })
        .asBroadcastStream();

    return _onConnectivityChanged!;
  }

  /// Check the current connectivity status.
  ///
  /// Returns a [ConnectivityResult] containing the current network connection types.
  ///
  /// Example:
  /// ```dart
  /// final result = await NetworkWatcher.instance.checkConnectivity();
  /// if (result.isWifi) {
  ///   print('Connected to WiFi');
  /// }
  /// ```
  Future<ConnectivityResult> checkConnectivity() async {
    try {
      final types = await NetworkWatcherPlatform.instance.checkConnectivity();
      return _parseConnectivityResult(types);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error checking connectivity: $e');
      }
      return ConnectivityResult([ConnectivityType.none]);
    }
  }

  /// Parse platform-specific connectivity result
  ConnectivityResult _parseConnectivityResult(List<String> types) {
    final connectivityTypes = types
        .map(_parseConnectivityType)
        .where((type) => type != null)
        .cast<ConnectivityType>()
        .toList();

    // If no valid types found, return none
    if (connectivityTypes.isEmpty) {
      return ConnectivityResult([ConnectivityType.none]);
    }

    return ConnectivityResult(connectivityTypes);
  }

  /// Parse string to ConnectivityType
  ConnectivityType? _parseConnectivityType(String type) {
    switch (type.toLowerCase()) {
      case 'none':
        return ConnectivityType.none;
      case 'wifi':
        return ConnectivityType.wifi;
      case 'mobile':
        return ConnectivityType.mobile;
      case 'ethernet':
        return ConnectivityType.ethernet;
      case 'bluetooth':
        return ConnectivityType.bluetooth;
      case 'vpn':
        return ConnectivityType.vpn;
      case 'other':
        return ConnectivityType.other;
      default:
        if (kDebugMode) {
          debugPrint('Unknown connectivity type: $type');
        }
        return null;
    }
  }

  /// Legacy method for backwards compatibility
  @Deprecated('Use NetworkWatcher.instance instead')
  Future<String?> getPlatformVersion() {
    return NetworkWatcherPlatform.instance.getPlatformVersion();
  }
}
