import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class ChatLine {
  const ChatLine(this.fromUser, this.text);
  final bool fromUser;
  final String text;
}

/// Chat output box: "YOU:" / "VINCENT:" lines, auto-scroll and a typing indicator.
class ChatBox extends StatefulWidget {
  const ChatBox({
    super.key,
    required this.messages,
    required this.typing,
    required this.onUseAsPrompt,
  });

  final List<ChatLine> messages;
  final bool typing;
  final void Function(String text) onUseAsPrompt;

  @override
  State<ChatBox> createState() => _ChatBoxState();
}

class _ChatBoxState extends State<ChatBox> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(covariant ChatBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Scroll to the newest line after every rebuild with new content.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.messages.length + (widget.typing ? 1 : 0);
    return Container(
      key: const Key('chatOutput'),
      height: 260,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
      ),
      child: count == 0
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Say hello to Vincent, or ask him for a painting prompt.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Palette.brown, fontStyle: FontStyle.italic),
                ),
              ),
            )
          : ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              itemCount: count,
              itemBuilder: (context, i) {
                if (i == widget.messages.length) return const _TypingIndicator();
                return _line(widget.messages[i]);
              },
            ),
    );
  }

  Widget _line(ChatLine m) {
    final label = m.fromUser ? 'YOU: ' : 'VINCENT: ';
    final color = m.fromUser ? Palette.night : Palette.brown;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: label,
                  style: TextStyle(fontWeight: FontWeight.w800, color: color, letterSpacing: 0.5),
                ),
                TextSpan(text: m.text, style: const TextStyle(color: Colors.black87, height: 1.35)),
              ],
            ),
            style: const TextStyle(fontSize: 15),
          ),
          if (!m.fromUser)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('useAsPrompt'),
                style: TextButton.styleFrom(
                  foregroundColor: Palette.orange,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => widget.onUseAsPrompt(m.text),
                icon: const Icon(Icons.brush, size: 16),
                label: const Text('Use as prompt'),
              ),
            ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final dots = '.' * (1 + (_c.value * 3).floor() % 3);
        return Text(
          'VINCENT is typing$dots',
          key: const Key('typingIndicator'),
          style: const TextStyle(color: Palette.brown, fontStyle: FontStyle.italic),
        );
      },
    );
  }
}
