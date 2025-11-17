import 'dart:async';

import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'network_watcher_method_channel.dart';

abstract class NetworkWatcherPlatform extends PlatformInterface {
  /// Constructs a NetworkWatcherPlatform.
  NetworkWatcherPlatform() : super(token: _token);

  static final Object _token = Object();

  static NetworkWatcherPlatform _instance = MethodChannelNetworkWatcher();

  /// The default instance of [NetworkWatcherPlatform] to use.
  ///
  /// Defaults to [MethodChannelNetworkWatcher].
  static NetworkWatcherPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [NetworkWatcherPlatform] when
  /// they register themselves.
  static set instance(NetworkWatcherPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Stream of connectivity status changes
  Stream<List<String>> get onConnectivityChanged {
    throw UnimplementedError('onConnectivityChanged has not been implemented.');
  }

  /// Check current connectivity status
  Future<List<String>> checkConnectivity() {
    throw UnimplementedError('checkConnectivity() has not been implemented.');
  }

  /// Legacy method for backwards compatibility
  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
