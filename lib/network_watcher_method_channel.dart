import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'network_watcher_platform_interface.dart';

/// An implementation of [NetworkWatcherPlatform] that uses method channels.
class MethodChannelNetworkWatcher extends NetworkWatcherPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('network_watcher');

  /// The event channel for connectivity changes
  @visibleForTesting
  final eventChannel = const EventChannel('network_watcher/connectivity');

  Stream<List<String>>? _onConnectivityChanged;

  @override
  Stream<List<String>> get onConnectivityChanged {
    _onConnectivityChanged ??= eventChannel
        .receiveBroadcastStream()
        .map<List<String>>((dynamic event) {
          if (event == null) {
            return ['none'];
          }

          // Handle both List and single String
          if (event is List) {
            return event.map((e) => e.toString()).toList();
          } else if (event is String) {
            return [event];
          } else {
            return ['none'];
          }
        })
        .handleError((error) {
          if (kDebugMode) {
            print('NetworkWatcher stream error: $error');
          }
          return ['none'];
        })
        .distinct() // Prevent duplicate consecutive events
        .asBroadcastStream();

    return _onConnectivityChanged!;
  }

  @override
  Future<List<String>> checkConnectivity() async {
    try {
      final result = await methodChannel.invokeMethod<dynamic>('check');

      if (result == null) {
        return ['none'];
      }

      // Handle both List and single String
      if (result is List) {
        return result.map((e) => e.toString()).toList();
      } else if (result is String) {
        return [result];
      } else {
        return ['none'];
      }
    } on PlatformException catch (e) {
      if (kDebugMode) {
        print('Error checking connectivity: ${e.message}');
      }
      return ['none'];
    } catch (e) {
      if (kDebugMode) {
        print('Unexpected error checking connectivity: $e');
      }
      return ['none'];
    }
  }

  @override
  Future<String?> getPlatformVersion() async {
    try {
      final version = await methodChannel.invokeMethod<String>(
        'getPlatformVersion',
      );
      return version;
    } on PlatformException catch (e) {
      if (kDebugMode) {
        print('Error getting platform version: ${e.message}');
      }
      return null;
    }
  }
}
