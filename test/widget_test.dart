import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mail_tracking_service/config/app_config.dart';

void main() {
  group('AppConfig tests', () {
    test('default configuration values are valid', () {
      expect(AppConfig.appEnv, isNotEmpty);
      expect(AppConfig.appName, isNotEmpty);
      expect(AppConfig.sentryTracesSampleRate, greaterThan(0));
      expect(AppConfig.isProd, AppConfig.appEnv == 'prod');
    });

    testWidgets('renders app title and environment badge', (
        WidgetTester tester,
        ) async {
      await tester.pumpWidget(
        MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: AppConfig.showDebugBanner,
          home: Scaffold(
            appBar: AppBar(title: const Text(AppConfig.appName)),
            body: Center(child: Text(AppConfig.appEnv.toUpperCase())),
          ),
        ),
      );

      expect(find.text(AppConfig.appName), findsOneWidget);
      expect(find.text(AppConfig.appEnv.toUpperCase()), findsOneWidget);
    });
  });
}