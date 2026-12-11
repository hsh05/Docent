import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Pixel-art sprites built from small text grids.
///
/// Every sprite is drawn on a [kSpriteSize] x [kSpriteSize] grid. Art is a set
/// of [Patch]es: rows of characters placed at a grid position, where each
/// character is a palette key (see `sprite_catalog.dart`), '.' leaves the
/// pixel as it is, and '_' clears it. Patches are layered in order, so later
/// ones draw over earlier ones. To add a pose or an outfit, add data in
/// `student_art.dart` / `sprite_catalog.dart`; this file never needs to change.
const int kSpriteSize = 24;

class Patch {
  final int x;
  final int y;
  final List<String> rows;

  const Patch(this.x, this.y, this.rows);

  int get width => rows.fold(0, (w, r) => max(w, r.length));

  /// The same patch flipped left-to-right across the sprite's centre line.
  Patch mirrored() =>
      Patch(kSpriteSize - x - width, y, [for (final r in rows) r.padRight(width, '.').split('').reversed.join()]);
}

/// A patch and its mirror image, for symmetric parts (arms, ears, eyes).
List<Patch> both(Patch left) => [left, left.mirrored()];

/// One animation frame. Layers are drawn as: body, face, outfit, arms, effects.
/// [dx]/[dy] shift the character (not the effects), for hops and shakes.
class SpriteFrame {
  final List<Patch> face;
  final List<Patch> arms;
  final List<Patch> fx;
  final int ms;
  final int dx;
  final int dy;

  const SpriteFrame({
    this.face = const [],
    this.arms = const [],
    this.fx = const [],
    this.ms = 400,
    this.dx = 0,
    this.dy = 0,
  });
}

/// Everything that varies by outfit or character.
class SpriteLook {
  /// Base body grid ([kSpriteSize] rows).
  final List<String> base;

  /// Drawn over the body, before the face (erasing ears, a ghost's hem, a tie).
  final List<Patch> under;

  /// Drawn over the face, before the arms (hats, headphones, whiskers).
  final List<Patch> over;

  final Map<String, Color> palette;

  const SpriteLook({required this.base, required this.under, required this.over, required this.palette});
}

/// Builds the grid of palette keys for one frame. Null means transparent.
List<List<String?>> composeFrame(SpriteLook look, SpriteFrame frame) {
  final grid = List.generate(kSpriteSize, (_) => List<String?>.filled(kSpriteSize, null));

  void stamp(Patch p, int dx, int dy) {
    for (var r = 0; r < p.rows.length; r++) {
      final row = p.rows[r];
      for (var c = 0; c < row.length; c++) {
        final key = row[c];
        if (key == '.') continue;
        final x = p.x + c + dx;
        final y = p.y + r + dy;
        if (x < 0 || y < 0 || x >= kSpriteSize || y >= kSpriteSize) continue;
        grid[y][x] = key == '_' ? null : key;
      }
    }
  }

  stamp(Patch(0, 0, look.base), frame.dx, frame.dy);
  for (final p in look.under) {
    stamp(p, frame.dx, frame.dy);
  }
  for (final p in frame.face) {
    stamp(p, frame.dx, frame.dy);
  }
  for (final p in look.over) {
    stamp(p, frame.dx, frame.dy);
  }
  for (final p in frame.arms) {
    stamp(p, frame.dx, frame.dy);
  }
  for (final p in frame.fx) {
    stamp(p, 0, 0);
  }
  return grid;
}

class PixelSpritePainter extends CustomPainter {
  final List<List<String?>> grid;
  final Map<String, Color> palette;

  PixelSpritePainter(this.grid, this.palette);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = min(size.width, size.height) / kSpriteSize;
    final left = (size.width - cell * kSpriteSize) / 2;
    final top = (size.height - cell * kSpriteSize) / 2;
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < kSpriteSize; y++) {
      for (var x = 0; x < kSpriteSize; x++) {
        final key = grid[y][x];
        if (key == null) continue;
        paint.color = palette[key] ?? const Color(0xFFFF00FF); // magenta = missing key
        // Slight overlap hides hairline seams between cells.
        canvas.drawRect(Rect.fromLTWH(left + x * cell, top + y * cell, cell + 0.5, cell + 0.5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(PixelSpritePainter old) => old.grid != grid || old.palette != palette;
}

/// Plays a looping list of frames.
class PixelSprite extends StatefulWidget {
  final SpriteLook look;
  final List<SpriteFrame> frames;
  final double size;

  /// Draw only the first frame (for thumbnails and screenshots).
  final bool still;

  const PixelSprite({super.key, required this.look, required this.frames, this.size = 96, this.still = false});

  @override
  State<PixelSprite> createState() => _PixelSpriteState();
}

class _PixelSpriteState extends State<PixelSprite> with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  int _frame = 0;

  int get _loopMs => widget.frames.fold(0, (sum, f) => sum + f.ms);

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(PixelSprite old) {
    super.didUpdateWidget(old);
    if (old.frames != widget.frames || old.still != widget.still) {
      _frame = 0;
      _syncTicker();
    }
  }

  void _syncTicker() {
    final animate = !widget.still && widget.frames.length > 1;
    if (animate && _ticker == null) {
      _ticker = createTicker(_onTick)..start();
    } else if (animate) {
      _ticker!
        ..stop()
        ..start();
    } else {
      _ticker?.dispose();
      _ticker = null;
    }
  }

  void _onTick(Duration elapsed) {
    var t = elapsed.inMilliseconds % max(1, _loopMs);
    var index = 0;
    while (index < widget.frames.length - 1 && t >= widget.frames[index].ms) {
      t -= widget.frames[index].ms;
      index++;
    }
    if (index != _frame) setState(() => _frame = index);
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frame = widget.frames[_frame.clamp(0, widget.frames.length - 1)];
    return SizedBox.square(
      dimension: widget.size,
      child: CustomPaint(painter: PixelSpritePainter(composeFrame(widget.look, frame), widget.look.palette)),
    );
  }
}
