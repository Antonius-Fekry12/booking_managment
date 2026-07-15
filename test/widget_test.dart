import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomas_gallery/core/di/service_locator.dart';
import 'package:tomas_gallery/database/app_database.dart';
import 'package:tomas_gallery/app/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    // Provide in-memory shared_preferences so AuthService.loadSession works.
    SharedPreferences.setMockInitialValues({});

    if (!sl.isRegistered<AppDatabase>()) {
      setupLocator();
    }
  });

  testWidgets('App smoke test', (WidgetTester tester) async {
    // Use a desktop-sized surface to avoid overflow on the login screen layout.
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Build our app and trigger a frame.
    await tester.pumpWidget(const TomasGalleryApp());

    // Verify that a MaterialApp is present.
    expect(find.byType(MaterialApp), findsOneWidget);

    // Drain any pending timers (e.g. notification scheduler).
    await tester.pump(const Duration(seconds: 5));
  });
}
