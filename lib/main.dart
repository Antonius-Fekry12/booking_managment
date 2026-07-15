import 'package:flutter/material.dart';
import 'app/app.dart';
import 'core/di/service_locator.dart';
import 'core/utils/restart_widget.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupLocator();
  runApp(
    const RestartWidget(
      child: TomasGalleryApp(),
    ),
  );
}
