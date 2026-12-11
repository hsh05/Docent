import 'package:flutter/material.dart';

import '../models/player.dart';

/// Light and dark colour of each tier.
const Map<String, (Color, Color)> rankColors = {
  'bronze': (Color(0xFFD58A4A), Color(0xFF8C5523)),
  'silver': (Color(0xFFD7DEE8), Color(0xFF8D97A8)),
  'gold': (Color(0xFFFFC94D), Color(0xFFC48A1C)),
  'platinum': (Color(0xFF8FF0E0), Color(0xFF34A897)),
  'diamond': (Color(0xFF8FD3FF), Color(0xFF3F7BEA)),
  'master': (Color(0xFFD3A4FF), Color(0xFF7C3AED)),
};

Color rankColor(String tier) => (rankColors[tier] ?? rankColors['bronze']!).$1;

// 12x12 shield: L light, D dark, W shine.
const _shield = [
  '.DDDDDDDDDD.',
  'DLLLLLLLLLLD',
  'DLWLLLLLLLLD',
  'DLWLLLLLLLLD',
  'DLLLLLLLLLLD',
  'DLLLLLLLLLLD',
  'DLLLLLLLLLLD',
  '.DLLLLLLLLD.',
  '.DLLLLLLLLD.',
  '..DLLLLLLD..',
  '...DLLLLD...',
  '....DDDD....',
];

// Marks in the middle: 1-3 pips for divisions III-I, a star for master.
const _star = [
  (5, 3),
  (6, 3),
  (3, 4),
  (4, 4),
  (5, 4),
  (6, 4),
  (7, 4),
  (8, 4),
  (4, 5),
  (5, 5),
  (6, 5),
  (7, 5),
  (4, 6),
  (7, 6),
];

/// A pixel shield in the tier's colours with its division marked.
class RankBadge extends StatelessWidget {
  final RankInfo rank;
  final double size;

  const RankBadge({super.key, required this.rank, this.size = 28});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Rank ${rank.name}',
    child: CustomPaint(size: Size.square(size), painter: _RankBadgePainter(rank)),
  );
}

class _RankBadgePainter extends CustomPainter {
  final RankInfo rank;

  _RankBadgePainter(this.rank);

  @override
  void paint(Canvas canvas, Size size) {
    final (light, dark) = rankColors[rank.tier] ?? rankColors['bronze']!;
    final cell = size.width / 12;
    final paint = Paint()..isAntiAlias = false;

    void dot(int x, int y, Color color) {
      paint.color = color;
      canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5), paint);
    }

    for (var y = 0; y < 12; y++) {
      for (var x = 0; x < 12; x++) {
        final key = _shield[y][x];
        if (key == '.') continue;
        dot(
          x,
          y,
          key == 'D'
              ? dark
              : key == 'W'
              ? Colors.white
              : light,
        );
      }
    }

    if (rank.tier == 'master') {
      for (final (x, y) in _star) {
        dot(x, y, dark);
      }
      return;
    }
    // Pips: 2x2 squares side by side, one for division III up to three for I.
    final pips = (4 - rank.division).clamp(1, 3);
    final starts = const {
      1: [5],
      2: [3, 7],
      3: [2, 5, 8],
    }[pips]!;
    for (final x in starts) {
      for (final (dx, dy) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
        dot(x + dx, 4 + dy, dark);
      }
    }
  }

  @override
  bool shouldRepaint(_RankBadgePainter old) => old.rank.name != rank.name;
}

/// Badge, rank name and progress to the next division.
class RankProgress extends StatelessWidget {
  final RankInfo rank;
  final int rating;

  const RankProgress({super.key, required this.rank, required this.rating});

  @override
  Widget build(BuildContext context) {
    final color = rankColor(rank.tier);
    return Row(
      children: [
        RankBadge(rank: rank, size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    rank.name,
                    style: TextStyle(color: color, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Text(
                    rank.nextAt == null ? '$rating rating' : '$rating / ${rank.nextAt}',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: rank.progress(rating),
                  minHeight: 6,
                  color: color,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
