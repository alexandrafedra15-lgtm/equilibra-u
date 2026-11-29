import 'package:flutter/material.dart';
import 'app.dart';
import 'core/services/notification_service.dart';
import 'core/services/app_sound.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  await AppSound().init();
  runApp(const UPadApp());
}
