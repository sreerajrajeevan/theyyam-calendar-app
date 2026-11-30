import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'data/repository.dart';
import 'photos.dart';
import 'screens/splash.dart';
import 'services/notifications.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF180A0B),
  ));
  final state = AppState(Repository());
  await Future.wait([state.init(), PhotoLibrary.instance.load()]);
  // Notifications set up lazily too; this just warms the plugin.
  Notifications.instance.init().ignore();
  runApp(TheyyamApp(state: state));
}

class TheyyamApp extends StatelessWidget {
  final AppState state;
  const TheyyamApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: Builder(builder: (context) {
        final app = AppScope.of(context);
        return MaterialApp(
          title: app.s.appName,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(app.lang),
          home: const SplashScreen(),
        );
      }),
    );
  }
}
