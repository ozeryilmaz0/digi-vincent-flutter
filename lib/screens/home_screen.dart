import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../services/backend1_client.dart';
import '../services/backend2_client.dart';
import '../services/settings_store.dart';
import '../services/speech_service.dart';
import '../theme.dart';
import '../widgets/chat_box.dart';
import '../widgets/colorize_sheet.dart';
import '../widgets/image_box.dart';
import '../widgets/mic_button.dart';
import '../widgets/settings_sheet.dart';

/// Everything the screen talks to; injected so widget tests can use fakes.
class AppServices {
  AppServices({
    required this.backend1,
    required this.backend2,
    required this.speech,
    required this.settings,
  });
  final Backend1Client backend1;
  final Backend2Client backend2;
  final SpeechInput speech;
  final SettingsStore settings;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.services});
  final AppServices services;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _prompt = TextEditingController();
  final _chatInput = TextEditingController();
  final _messages = <ChatLine>[];

  bool _typing = false;
  bool _painting = false;
  bool _listening = false;
  bool _cloudBusy = false;

  Uint8List? _original; // image from Backend 1
  Uint8List? _gray; // grayscale version from Backend 2
  bool _showGray = false;
  String? _imageMeta;
  ImageInfoResult? _resolution;

  AppServices get s => widget.services;

  @override
  void dispose() {
    _prompt.dispose();
    _chatInput.dispose();
    super.dispose();
  }

  void _snack(String text, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: error ? Colors.red.shade800 : Palette.darkBrown,
          duration: Duration(seconds: error ? 6 : 3),
        ),
      );
  }

  // ---------------------------------------------------------------- Chat (Backend 1)
  Future<void> _send() async {
    final text = _chatInput.text.trim();
    if (text.isEmpty || _typing) {
      if (text.isEmpty) _snack('Type or say a message first.');
      return;
    }
    if (_listening) await _stopListening();
    final history = _messages.map((m) => ChatTurn(m.fromUser ? 'user' : 'assistant', m.text)).toList();
    setState(() {
      _messages.add(ChatLine(true, text));
      _chatInput.clear();
      _typing = true;
    });
    try {
      final reply = await s.backend1.chat(text, history);
      if (!mounted) return;
      setState(() => _messages.add(ChatLine(false, reply)));
    } catch (e) {
      if (mounted) _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _typing = false);
    }
  }

  void _useAsPrompt(String text) {
    _prompt.text = text;
    _snack('Copied to the prompt. Press the brush to paint it!');
  }

  // ---------------------------------------------------------------- Paint (Backend 1)
  Future<void> _paint() async {
    final prompt = _prompt.text.trim();
    if (prompt.isEmpty) {
      _snack('Write a prompt first (or use one of Vincent\'s replies).');
      return;
    }
    if (_painting) return;
    FocusScope.of(context).unfocus();
    setState(() => _painting = true);
    try {
      final img = await s.backend1.generateImage(prompt);
      if (!mounted) return;
      setState(() {
        _original = img.bytes;
        _gray = null;
        _showGray = false;
        _resolution = null;
        _imageMeta = '${img.width}×${img.height} · ${img.seconds.toStringAsFixed(1)} s';
      });
    } catch (e) {
      if (mounted) _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _painting = false);
    }
  }

  // ---------------------------------------------------------------- Colorize (Backend 2)
  Future<void> _colorize() async {
    final image = _showGray ? _gray : _original;
    if (image == null) {
      _snack('Paint an image first, then colorize it.');
      return;
    }
    final action = await showColorizeSheet(context);
    if (action == null || !mounted) return;
    setState(() => _cloudBusy = true);
    try {
      switch (action) {
        case ColorizeAction.resolution:
          final info = await s.backend2.getResolution(image);
          if (!mounted) return;
          setState(() => _resolution = info);
          _snack('Resolution: ${info.width} × ${info.height} (${info.format})');
        case ColorizeAction.grayscale:
          final gray = await s.backend2.convertGrayscale(_original!);
          if (!mounted) return;
          setState(() {
            _gray = gray;
            _showGray = true;
          });
          _snack('Converted to grayscale on the cloud backend.');
      }
    } catch (e) {
      if (mounted) _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _cloudBusy = false);
    }
  }

  // ---------------------------------------------------------------- Voice input
  Future<void> _toggleMic() async {
    if (_listening) {
      await _stopListening();
      return;
    }
    final ok = await s.speech.start(
      onText: (text) {
        if (!mounted) return;
        _chatInput.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      },
      onDone: () {
        if (mounted) setState(() => _listening = false);
      },
      onError: (msg) {
        if (mounted) _snack('Voice input: $msg', error: true);
      },
    );
    if (!mounted) return;
    if (ok) {
      setState(() => _listening = true);
    } else {
      _snack('Speech recognition is not available (check the microphone permission).', error: true);
    }
  }

  Future<void> _stopListening() async {
    await s.speech.stop();
    if (mounted) setState(() => _listening = false);
  }

  // ---------------------------------------------------------------- Settings
  Future<void> _openSettings() async {
    await showSettingsSheet(context, s.backend1, s.backend2, s.settings);
  }

  // ---------------------------------------------------------------- UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: Palette.background),
        child: SafeArea(
          child: Column(
            children: [
              _header(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  children: [
                    _studioCard(
                      title: 'Art Studio',
                      icon: Icons.palette_outlined,
                      children: [
                        ImageBox(
                          image: _showGray ? _gray : _original,
                          painting: _painting,
                          meta: _imageMeta,
                          busyOverlay: _cloudBusy,
                        ),
                        if (_gray != null) ...[
                          const SizedBox(height: 8),
                          _originalToggle(),
                        ],
                        if (_resolution != null) ...[
                          const SizedBox(height: 8),
                          _resolutionCard(_resolution!),
                        ],
                        const SizedBox(height: 12),
                        _promptField(),
                        const SizedBox(height: 10),
                        _colorizeButton(),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _studioCard(
                      title: 'Chat Studio',
                      icon: Icons.chat_bubble_outline,
                      children: [
                        ChatBox(
                          messages: _messages,
                          typing: _typing,
                          onUseAsPrompt: _useAsPrompt,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _inputBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Palette.cream, width: 2),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
            ),
            child: ClipOval(child: Image.asset('assets/logo.png', fit: BoxFit.cover)),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Digi Vincent',
              style: TextStyle(
                fontFamily: serif,
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: Palette.darkBrown,
                letterSpacing: 0.5,
              ),
            ),
          ),
          IconButton(
            key: const Key('settingsButton'),
            tooltip: 'Settings',
            icon: const Icon(Icons.settings, color: Palette.darkBrown, size: 28),
            onPressed: _openSettings,
          ),
        ],
      ),
    );
  }

  Widget _studioCard({required String title, required IconData icon, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Palette.cream.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: Palette.brown, size: 22),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: serif,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Palette.brown,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _promptField() {
    return Stack(
      children: [
        TextField(
          key: const Key('promptInput'),
          controller: _prompt,
          minLines: 3,
          maxLines: 5,
          textInputAction: TextInputAction.newline,
          decoration: const InputDecoration(
            hintText: 'Describe a painting… e.g. sunflowers under a swirling night sky',
            contentPadding: EdgeInsets.fromLTRB(14, 12, 64, 12),
          ),
        ),
        Positioned(
          right: 8,
          bottom: 8,
          child: Material(
            color: Palette.orange,
            shape: const CircleBorder(),
            elevation: 3,
            child: Semantics(
              label: 'Paint',
              button: true,
              child: InkWell(
                key: const Key('paintButton'),
                customBorder: const CircleBorder(),
                onTap: _painting ? null : _paint,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _painting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        )
                      : const Icon(Icons.brush, color: Colors.white, size: 22),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _colorizeButton() {
    return FilledButton.icon(
      key: const Key('colorizeButton'),
      style: FilledButton.styleFrom(
        backgroundColor: Palette.night,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: _cloudBusy ? null : _colorize,
      icon: _cloudBusy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : const Icon(Icons.auto_fix_high),
      label: const Text('colorize', style: TextStyle(fontSize: 16, letterSpacing: 1)),
    );
  }

  Widget _originalToggle() {
    return Center(
      child: SegmentedButton<bool>(
        key: const Key('originalToggle'),
        segments: const [
          ButtonSegment(value: false, label: Text('Original'), icon: Icon(Icons.color_lens)),
          ButtonSegment(value: true, label: Text('Grayscale'), icon: Icon(Icons.filter_b_and_w)),
        ],
        selected: {_showGray},
        onSelectionChanged: (v) => setState(() => _showGray = v.first),
      ),
    );
  }

  Widget _resolutionCard(ImageInfoResult info) {
    return Container(
      key: const Key('resolutionCard'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.night.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.aspect_ratio, color: Palette.sunflower),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Resolution (cloud): ${info.summary}',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: Palette.darkBrown.withValues(alpha: 0.85),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Row(
        children: [
          MicButton(key: const Key('micButton'), listening: _listening, onPressed: _toggleMic),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: const Key('chatInput'),
              controller: _chatInput,
              minLines: 1,
              maxLines: 3,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: _listening ? 'Listening… speak now' : 'Talk to Vincent…',
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            key: const Key('sendButton'),
            style: IconButton.styleFrom(backgroundColor: Palette.orange, padding: const EdgeInsets.all(12)),
            tooltip: 'Send',
            onPressed: _typing ? null : _send,
            icon: const Icon(Icons.send, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
