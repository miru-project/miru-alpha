import 'package:flutter/widgets.dart';

/// Shade behind the header and the dock, eased so no edge shows on a bright
/// picture; the middle stays clear. The bars take more of the short portrait
/// canvas.
class PlayerChromeScrim extends StatelessWidget {
  const PlayerChromeScrim({super.key, required this.landscape});

  final bool landscape;

  static const _top = [0xCC, 0xB3, 0x80, 0x40, 0x14, 0x00];
  static const _bottom = [0x00, 0x14, 0x40, 0x8C, 0xCC, 0xE0];

  @override
  Widget build(BuildContext context) {
    final (top, bottom) = landscape ? (.36, .48) : (.46, .54);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [
            for (var i = 0; i < 6; i++) top * i / 5,
            for (var i = 0; i < 6; i++) 1 - bottom + bottom * i / 5,
          ],
          colors: [
            for (final a in [..._top, ..._bottom]) Color.fromARGB(a, 0, 0, 0),
          ],
        ),
      ),
    );
  }
}
