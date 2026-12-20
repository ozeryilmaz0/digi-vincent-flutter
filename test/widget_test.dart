import 'dart:convert';

import 'package:digi_vincent/main.dart';
import 'package:digi_vincent/screens/home_screen.dart';
import 'package:digi_vincent/services/backend1_client.dart';
import 'package:digi_vincent/services/backend2_client.dart';
import 'package:digi_vincent/services/settings_store.dart';
import 'package:digi_vincent/services/speech_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 1x1 PNG
final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYGD4DwABBAEAwS2OUAAAAABJRU5ErkJggg==',
);

class FakeSpeech implements SpeechInput {
  void Function(String)? onText;
  void Function()? onDone;
  bool stopped = false;

  @override
  Future<bool> start({
    required void Function(String text) onText,
    required void Function() onDone,
    required void Function(String message) onError,
  }) async {
    this.onText = onText;
    this.onDone = onDone;
    return true;
  }

  @override
  Future<void> stop() async => stopped = true;
}

final requests = <String>[];

http.Client backend1Mock() => MockClient((req) async {
  requests.add('B1 ${req.method} ${req.url.path}');
  if (req.url.path == '/api/chat') {
    final body = jsonDecode(req.body) as Map;
    expect(body['message'], isNotEmpty);
    return http.Response(
      jsonEncode({'reply': 'Starry swirling sky over sunflowers, thick brushstrokes', 'seconds': 1.0}),
      200,
    );
  }
  if (req.url.path == '/api/generate-image') {
    return http.Response(
      jsonEncode({'image_base64': base64Encode(png), 'width': 512, 'height': 512, 'seconds': 0.9}),
      200,
    );
  }
  return http.Response(jsonEncode({'status': 'ok'}), 200);
});

http.Client backend2Mock() => MockClient((req) async {
  requests.add('B2 ${req.method} ${req.url.path}');
  if (req.url.path == '/get/resolution') {
    return http.Response(
      jsonEncode({'width': 512, 'height': 512, 'format': 'PNG', 'mode': 'RGB', 'size_bytes': 420000}),
      200,
    );
  }
  if (req.url.path == '/convert/grayscale') {
    return http.Response.bytes(png, 200, headers: {'content-type': 'image/png'});
  }
  return http.Response('{}', 404);
});

Future<FakeSpeech> pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  final speech = FakeSpeech();
  await tester.pumpWidget(
    DigiVincentApp(
      services: AppServices(
        backend1: Backend1Client('http://lan:5000', client: backend1Mock()),
        backend2: Backend2Client('http://vm:8000', client: backend2Mock()),
        speech: speech,
        settings: SettingsStore(),
      ),
    ),
  );
  return speech;
}

void main() {
  setUp(requests.clear);

  testWidgets('shows title, both studios and the input bar', (tester) async {
    await pumpApp(tester);
    expect(find.text('Digi Vincent'), findsOneWidget);
    expect(find.text('Art Studio'), findsOneWidget);
    expect(find.text('Chat Studio'), findsOneWidget);
    expect(find.byKey(const Key('micButton')), findsOneWidget);
    expect(find.byKey(const Key('sendButton')), findsOneWidget);
    expect(find.text('colorize'), findsOneWidget);
  });

  testWidgets('paint button has an accessibility label', (tester) async {
    await pumpApp(tester);
    expect(find.bySemanticsLabel('Paint'), findsOneWidget);
  });

  testWidgets('voice text goes into the chat input, Send shows YOU and VINCENT lines', (tester) async {
    final speech = await pumpApp(tester);
    await tester.tap(find.byKey(const Key('micButton')));
    await tester.pump();
    speech.onText!('Hello Vincent give me a prompt');
    await tester.pump();
    expect(find.widgetWithText(TextField, 'Hello Vincent give me a prompt'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sendButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('YOU:', findRichText: true), findsOneWidget);
    expect(find.textContaining('VINCENT:', findRichText: true), findsOneWidget);
    expect(requests, contains('B1 POST /api/chat'));
  });

  testWidgets('Use as prompt + Paint shows the image, colorize calls Backend 2', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('chatInput')), 'Give me a prompt');
    await tester.tap(find.byKey(const Key('sendButton')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('useAsPrompt')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('useAsPrompt')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('promptInput')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Starry swirling sky over sunflowers, thick brushstrokes'), findsOneWidget);

    await tester.tap(find.byKey(const Key('paintButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('outputImage')), findsOneWidget);
    expect(requests, contains('B1 POST /api/generate-image'));

    // colorize -> Get resolution
    await tester.ensureVisible(find.byKey(const Key('colorizeButton')));
    await tester.tap(find.byKey(const Key('colorizeButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('getResolution')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('resolutionCard')), findsOneWidget);
    expect(requests, contains('B2 POST /get/resolution'));

    // colorize -> Convert to grayscale, then the Original toggle appears
    await tester.ensureVisible(find.byKey(const Key('colorizeButton')));
    await tester.tap(find.byKey(const Key('colorizeButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('convertGrayscale')));
    await tester.pumpAndSettle();
    expect(requests, contains('B2 POST /convert/grayscale'));
    expect(find.byKey(const Key('originalToggle')), findsOneWidget);
  });

  testWidgets('colorize without an image asks to paint first', (tester) async {
    await pumpApp(tester);
    await tester.ensureVisible(find.byKey(const Key('colorizeButton')));
    await tester.tap(find.byKey(const Key('colorizeButton')));
    await tester.pump();
    expect(find.text('Paint an image first, then colorize it.'), findsOneWidget);
  });

  testWidgets('settings sheet shows both backend URLs', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('settingsButton')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'http://lan:5000'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'http://vm:8000'), findsOneWidget);
    expect(find.byKey(const Key('testConnection')), findsOneWidget);
  });
}
