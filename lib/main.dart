import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/backend1_client.dart';
import 'services/backend2_client.dart';
import 'services/settings_store.dart';
import 'services/speech_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = SettingsStore();
  final (url1, url2) = await settings.load();
  runApp(
    DigiVincentApp(
      services: AppServices(
        backend1: Backend1Client(url1),
        backend2: Backend2Client(url2),
        speech: DeviceSpeechInput(),
        settings: settings,
      ),
    ),
  );
}

class DigiVincentApp extends StatelessWidget {
  const DigiVincentApp({super.key, required this.services});
  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Digi Vincent',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: HomeScreen(services: services),
    );
  }
}
