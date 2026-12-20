import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Round mic button; red with a pulsing ring while listening.
class MicButton extends StatefulWidget {
  const MicButton({super.key, required this.listening, required this.onPressed});
  final bool listening;
  final VoidCallback onPressed;

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void didUpdateWidget(covariant MicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.listening && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!widget.listening && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.reset();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.listening ? Palette.recording : Palette.sunflower;
    return SizedBox(
      width: 52,
      height: 52,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final t = _pulse.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              if (widget.listening)
                Container(
                  width: 44 + 16 * t,
                  height: 44 + 16 * t,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Palette.recording.withValues(alpha: 0.45 * (1 - t)),
                  ),
                ),
              child!,
            ],
          );
        },
        child: Material(
          color: color,
          shape: const CircleBorder(),
          elevation: 3,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: widget.onPressed,
            child: Padding(
              padding: const EdgeInsets.all(11),
              child: Icon(
                widget.listening ? Icons.stop : Icons.mic,
                color: widget.listening ? Colors.white : Palette.darkBrown,
                semanticLabel: widget.listening ? 'Stop listening' : 'Voice input',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
