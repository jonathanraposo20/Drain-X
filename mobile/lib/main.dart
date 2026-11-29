
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/auth/auth_service.dart';
import 'core/localization/locale_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AuthService().initialize();
  await LocaleController().initialize();

  runApp(const DrainXMobileApp());
}
