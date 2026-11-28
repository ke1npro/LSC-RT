import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/di/app_providers.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_logger.dart';
import 'core/utils/temp_media_sweeper.dart';
import 'presentation/screens/main_scaffold.dart';
import 'presentation/viewmodels/settings_viewmodel.dart';

List<CameraDescription> _cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // H-10: eliminar videos temporales huerfanos de sesiones anteriores (datos faciales).
  await TempMediaSweeper.sweep();
  try {
    _cameras = await availableCameras();
  } catch (e) {
    AppLogger.e('Main: Error al inicializar cámaras', e);
  }

  runApp(const LscApp());
}

class LscApp extends StatelessWidget {
  const LscApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: AppProviders.buildProviders(_cameras),
      child: Consumer<SettingsViewModel>(
        builder: (context, settingsVm, _) {
          return MaterialApp(
            title: 'LSC RT',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildTheme(settingsVm.appThemeId),
            home: const MainScaffold(),
          );
        },
      ),
    );
  }
}
