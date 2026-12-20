import 'package:material_ui/material_ui.dart';

import '../services/backend1_client.dart';
import '../services/backend2_client.dart';
import '../services/settings_store.dart';
import '../theme.dart';

/// Settings: edit both backend URLs (saved with shared_preferences) and test them.
Future<void> showSettingsSheet(
  BuildContext context,
  Backend1Client b1,
  Backend2Client b2,
  SettingsStore store,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Palette.cream,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: _SettingsBody(b1: b1, b2: b2, store: store),
    ),
  );
}

class _SettingsBody extends StatefulWidget {
  const _SettingsBody({required this.b1, required this.b2, required this.store});
  final Backend1Client b1;
  final Backend2Client b2;
  final SettingsStore store;

  @override
  State<_SettingsBody> createState() => _SettingsBodyState();
}

class _SettingsBodyState extends State<_SettingsBody> {
  late final _url1 = TextEditingController(text: widget.b1.baseUrl);
  late final _url2 = TextEditingController(text: widget.b2.baseUrl);
  String? _status1;
  String? _status2;
  bool _testing = false;

  @override
  void dispose() {
    _url1.dispose();
    _url2.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    widget.b1.baseUrl = _url1.text.trim();
    widget.b2.baseUrl = _url2.text.trim();
    await widget.store.save(widget.b1.baseUrl, widget.b2.baseUrl);
  }

  Future<String> _check(Future<bool> Function() health) async {
    final sw = Stopwatch()..start();
    try {
      final ok = await health();
      return ok ? '✅ Connected (${sw.elapsedMilliseconds} ms)' : '❌ Unexpected answer';
    } catch (e) {
      return '❌ Not reachable';
    }
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _status1 = _status2 = 'Testing…';
    });
    await _apply();
    final results = await Future.wait([_check(widget.b1.health), _check(widget.b2.health)]);
    if (!mounted) return;
    setState(() {
      _status1 = results[0];
      _status2 = results[1];
      _testing = false;
    });
  }

  Widget _field(String label, TextEditingController c, String? status, Key key) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: key,
          controller: c,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(labelText: label),
        ),
        if (status != null)
          Padding(padding: const EdgeInsets.only(top: 4, left: 6), child: Text(status)),
        const SizedBox(height: 14),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Settings',
              style: TextStyle(fontFamily: serif, fontSize: 22, fontWeight: FontWeight.w700, color: Palette.brown),
            ),
            const SizedBox(height: 14),
            _field('Backend 1 URL (laptop, chat + paint)', _url1, _status1, const Key('backend1Url')),
            _field('Backend 2 URL (cloud VM, colorize)', _url2, _status2, const Key('backend2Url')),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('testConnection'),
                    onPressed: _testing ? null : _test,
                    icon: const Icon(Icons.wifi_tethering),
                    label: const Text('Test connection'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('saveSettings'),
                    onPressed: () async {
                      await _apply();
                      if (context.mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.save),
                    label: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
