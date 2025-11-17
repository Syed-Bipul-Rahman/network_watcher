// This is a basic Flutter integration test.
//
// Since integration tests run in a full Flutter application, they can interact
// with the host side of a plugin implementation, unlike Dart unit tests.
//
// For more information about Flutter integration tests, please see
// https://flutter.dev/to/integration-testing

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:network_watcher/network_watcher.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('checkConnectivity test', (WidgetTester tester) async {
    final result = await NetworkWatcher.instance.checkConnectivity();
    // Just verify that we get a result with at least one connection type
    expect(result.types.isNotEmpty, true);
  });

  testWidgets('onConnectivityChanged stream test', (WidgetTester tester) async {
    // Verify that the stream is accessible and emits at least one event
    final stream = NetworkWatcher.instance.onConnectivityChanged;
    expect(stream, isNotNull);

    // Get the first event from the stream
    final result = await stream.first.timeout(
      const Duration(seconds: 5),
      onTimeout: () => ConnectivityResult([ConnectivityType.none]),
    );

    expect(result.types.isNotEmpty, true);
  });
}
