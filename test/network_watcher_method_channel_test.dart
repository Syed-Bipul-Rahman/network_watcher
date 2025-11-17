import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_watcher/network_watcher_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MethodChannelNetworkWatcher platform = MethodChannelNetworkWatcher();
  const MethodChannel methodChannel = MethodChannel('network_watcher');

  setUp(() {
    // Setup method channel handler
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, (MethodCall methodCall) async {
          switch (methodCall.method) {
            case 'getPlatformVersion':
              return '42';
            case 'check':
              return ['wifi'];
            default:
              return null;
          }
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, null);
  });

  group('MethodChannelNetworkWatcher', () {
    test('getPlatformVersion returns correct value', () async {
      expect(await platform.getPlatformVersion(), '42');
    });

    test('checkConnectivity returns wifi', () async {
      final result = await platform.checkConnectivity();
      expect(result, ['wifi']);
    });

    test('checkConnectivity handles mobile', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (
            MethodCall methodCall,
          ) async {
            if (methodCall.method == 'check') {
              return ['mobile'];
            }
            return null;
          });

      final result = await platform.checkConnectivity();
      expect(result, ['mobile']);
    });

    test('checkConnectivity handles multiple types', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (
            MethodCall methodCall,
          ) async {
            if (methodCall.method == 'check') {
              return ['wifi', 'vpn'];
            }
            return null;
          });

      final result = await platform.checkConnectivity();
      expect(result, ['wifi', 'vpn']);
    });

    test('checkConnectivity handles none', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (
            MethodCall methodCall,
          ) async {
            if (methodCall.method == 'check') {
              return ['none'];
            }
            return null;
          });

      final result = await platform.checkConnectivity();
      expect(result, ['none']);
    });

    test('checkConnectivity handles null response', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (
            MethodCall methodCall,
          ) async {
            if (methodCall.method == 'check') {
              return null;
            }
            return null;
          });

      final result = await platform.checkConnectivity();
      expect(result, ['none']);
    });

    test('checkConnectivity handles error', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (
            MethodCall methodCall,
          ) async {
            if (methodCall.method == 'check') {
              throw PlatformException(code: 'ERROR');
            }
            return null;
          });

      final result = await platform.checkConnectivity();
      expect(result, ['none']);
    });

    test('checkConnectivity handles single string response', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (
            MethodCall methodCall,
          ) async {
            if (methodCall.method == 'check') {
              return 'wifi';
            }
            return null;
          });

      final result = await platform.checkConnectivity();
      expect(result, ['wifi']);
    });

    test('onConnectivityChanged stream can be accessed', () {
      // Just verify that the stream can be accessed and is not null
      final stream = platform.onConnectivityChanged;
      expect(stream, isNotNull);
      expect(stream, isA<Stream<List<String>>>());
    });
  });
}
