import 'package:material_ui/material_ui.dart';

import '../theme.dart';

enum ColorizeAction { resolution, grayscale }

/// Bottom sheet opened by the "colorize" button: both actions run on Backend 2 (cloud).
Future<ColorizeAction?> showColorizeSheet(BuildContext context) {
  return showModalBottomSheet<ColorizeAction>(
    context: context,
    backgroundColor: Palette.cream,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'colorize · cloud backend',
                style: TextStyle(fontFamily: serif, fontSize: 20, fontWeight: FontWeight.w700, color: Palette.brown),
              ),
            ),
            ListTile(
              key: const Key('getResolution'),
              leading: const CircleAvatar(
                backgroundColor: Palette.night,
                child: Icon(Icons.aspect_ratio, color: Colors.white),
              ),
              title: const Text('Get resolution'),
              subtitle: const Text('POST /get/resolution'),
              onTap: () => Navigator.pop(context, ColorizeAction.resolution),
            ),
            ListTile(
              key: const Key('convertGrayscale'),
              leading: const CircleAvatar(
                backgroundColor: Colors.black87,
                child: Icon(Icons.filter_b_and_w, color: Colors.white),
              ),
              title: const Text('Convert to grayscale'),
              subtitle: const Text('POST /convert/grayscale'),
              onTap: () => Navigator.pop(context, ColorizeAction.grayscale),
            ),
          ],
        ),
      ),
    ),
  );
}
