import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Square image output box with an animated "painting" state.
class ImageBox extends StatelessWidget {
  const ImageBox({
    super.key,
    required this.image,
    required this.painting,
    this.meta,
    this.busyOverlay = false,
  });

  final Uint8List? image;
  final bool painting;
  final String? meta;
  final bool busyOverlay;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: Palette.night.withValues(alpha: 0.12)),
            if (image != null)
              Image.memory(image!, key: const Key('outputImage'), fit: BoxFit.cover, gaplessPlayback: true)
            else if (!painting)
              const _Placeholder(),
            if (painting) const _PaintingIndicator(),
            if (busyOverlay)
              Container(
                color: Colors.black38,
                alignment: Alignment.center,
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 10),
                    Text('Asking the cloud backend…', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
            if (meta != null && image != null && !painting)
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(meta!, style: const TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.image_outlined, size: 56, color: Palette.brown),
        SizedBox(height: 8),
        Text(
          'Your painting will appear here',
          style: TextStyle(fontFamily: serif, color: Palette.brown, fontSize: 16),
        ),
      ],
    );
  }
}

/// Pulsing brush with a shimmering progress bar while Stable Diffusion runs.
class _PaintingIndicator extends StatefulWidget {
  const _PaintingIndicator();

  @override
  State<_PaintingIndicator> createState() => _PaintingIndicatorState();
}

class _PaintingIndicatorState extends State<_PaintingIndicator> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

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
        final t = Curves.easeInOut.transform(_c.value);
        return Container(
          key: const Key('paintingIndicator'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1 + 2 * t, -1),
              end: Alignment(1 + 2 * t, 1),
              colors: const [Palette.night, Color(0xFF3D6FB6), Palette.sunflower, Palette.night],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform.rotate(
                angle: -0.4 + 0.8 * t,
                child: Icon(Icons.brush, size: 54 + 10 * t, color: Colors.white),
              ),
              const SizedBox(height: 12),
              const Text(
                'Vincent is painting…',
                style: TextStyle(fontFamily: serif, color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 12),
              const SizedBox(
                width: 160,
                child: LinearProgressIndicator(color: Palette.sunflower, backgroundColor: Colors.white24),
              ),
            ],
          ),
        );
      },
    );
  }
}
