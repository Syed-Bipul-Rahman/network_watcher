import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:network_watcher/network_watcher.dart';
import 'package:network_watcher/network_watcher_platform_interface.dart';
import 'package:network_watcher/network_watcher_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockNetworkWatcherPlatform
    with MockPlatformInterfaceMixin
    implements NetworkWatcherPlatform {
  final StreamController<List<String>> _connectivityController =
      StreamController<List<String>>.broadcast();

  List<String> _currentConnectivity = ['wifi'];

  @override
  Future<String?> getPlatformVersion() => Future.value('42');

  @override
  Stream<List<String>> get onConnectivityChanged =>
      _connectivityController.stream;

  @override
  Future<List<String>> checkConnectivity() async => _currentConnectivity;

  void setConnectivity(List<String> connectivity) {
    _currentConnectivity = connectivity;
    _connectivityController.add(connectivity);
  }

  void dispose() {
    _connectivityController.close();
  }
}

void main() {
  final NetworkWatcherPlatform initialPlatform =
      NetworkWatcherPlatform.instance;

  test('$MethodChannelNetworkWatcher is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelNetworkWatcher>());
  });

  group('NetworkWatcher', () {
    late MockNetworkWatcherPlatform mockPlatform;

    setUp(() {
      mockPlatform = MockNetworkWatcherPlatform();
      NetworkWatcherPlatform.instance = mockPlatform;
    });

    tearDown(() {
      mockPlatform.dispose();
    });

    test('checkConnectivity returns current connectivity', () async {
      final result = await NetworkWatcher.instance.checkConnectivity();
      expect(result.types, contains(ConnectivityType.wifi));
      expect(result.isConnected, true);
      expect(result.isWifi, true);
    });

    test('checkConnectivity handles none connectivity', () async {
      mockPlatform.setConnectivity(['none']);
      final result = await NetworkWatcher.instance.checkConnectivity();
      expect(result.types, contains(ConnectivityType.none));
      expect(result.isConnected, false);
    });

    test('checkConnectivity handles mobile connectivity', () async {
      mockPlatform.setConnectivity(['mobile']);
      final result = await NetworkWatcher.instance.checkConnectivity();
      expect(result.types, contains(ConnectivityType.mobile));
      expect(result.isConnected, true);
      expect(result.isMobile, true);
    });

    test('checkConnectivity handles multiple connection types', () async {
      mockPlatform.setConnectivity(['wifi', 'vpn']);
      final result = await NetworkWatcher.instance.checkConnectivity();
      expect(result.types.length, 2);
      expect(result.isWifi, true);
      expect(result.isVpn, true);
      expect(result.isConnected, true);
    });

    test('onConnectivityChanged stream emits updates', () async {
      final events = <ConnectivityResult>[];
      final subscription = NetworkWatcher.instance.onConnectivityChanged.listen(
        (result) => events.add(result),
      );

      await Future.delayed(const Duration(milliseconds: 100));

      mockPlatform.setConnectivity(['mobile']);
      await Future.delayed(const Duration(milliseconds: 100));

      mockPlatform.setConnectivity(['none']);
      await Future.delayed(const Duration(milliseconds: 100));

      expect(events.length, greaterThanOrEqualTo(2));
      expect(events.last.types, contains(ConnectivityType.none));

      await subscription.cancel();
    });

    test('ConnectivityResult equality works correctly', () {
      final result1 = ConnectivityResult([ConnectivityType.wifi]);
      final result2 = ConnectivityResult([ConnectivityType.wifi]);
      final result3 = ConnectivityResult([ConnectivityType.mobile]);

      expect(result1, equals(result2));
      expect(result1, isNot(equals(result3)));
    });

    test('ConnectivityResult toString is readable', () {
      final result = ConnectivityResult([
        ConnectivityType.wifi,
        ConnectivityType.vpn,
      ]);
      expect(result.toString(), 'ConnectivityResult(wifi, vpn)');
    });

    test('ConnectivityResult handles unknown types gracefully', () async {
      mockPlatform.setConnectivity(['unknown_type']);
      final result = await NetworkWatcher.instance.checkConnectivity();
      // Unknown types should be filtered out, resulting in none
      expect(result.types, contains(ConnectivityType.none));
    });

    test('ConnectivityResult convenience getters work', () {
      final wifiResult = ConnectivityResult([ConnectivityType.wifi]);
      expect(wifiResult.isWifi, true);
      expect(wifiResult.isMobile, false);
      expect(wifiResult.isEthernet, false);
      expect(wifiResult.isVpn, false);
      expect(wifiResult.isBluetooth, false);

      final mobileResult = ConnectivityResult([ConnectivityType.mobile]);
      expect(mobileResult.isMobile, true);
      expect(mobileResult.isWifi, false);

      final noneResult = ConnectivityResult([ConnectivityType.none]);
      expect(noneResult.isConnected, false);
    });

    test('deprecated getPlatformVersion still works', () async {
      // ignore: deprecated_member_use_from_same_package
      expect(await NetworkWatcher.instance.getPlatformVersion(), '42');
    });
  });

  group('ConnectivityType', () {
    test('all connectivity types are defined', () {
      expect(ConnectivityType.values, hasLength(7));
      expect(ConnectivityType.values, contains(ConnectivityType.none));
      expect(ConnectivityType.values, contains(ConnectivityType.wifi));
      expect(ConnectivityType.values, contains(ConnectivityType.mobile));
      expect(ConnectivityType.values, contains(ConnectivityType.ethernet));
      expect(ConnectivityType.values, contains(ConnectivityType.bluetooth));
      expect(ConnectivityType.values, contains(ConnectivityType.vpn));
      expect(ConnectivityType.values, contains(ConnectivityType.other));
    });
  });
}
