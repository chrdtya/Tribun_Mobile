import 'dart:math' as math;
import 'dart:ui';

import '../../data/models.dart';
import '../../data/stadium.dart';

/// Projects a block's seats as if you stand at the back of the block looking
/// toward the stage: far rows are smaller and higher, rows curve around the pitch.
class SeatProjection {
  SeatProjection({
    required this.region,
    required this.block,
    required this.zoom,
    required this.pan,
  }) {
    _build();
  }

  /// Screen area the seat layer occupies.
  final Rect region;
  final Block block;
  final double zoom;
  final Offset pan;

  late final List<Seat> seats;

  /// projected centres (same order as [seats])
  late final List<Offset> centers;

  /// seat width in px at each seat
  late final List<double> widths;

  static const _seatPitch = 0.55; // metres between seat centres
  static const _rowDepth = 0.75; // metres between rows
  static const _zBack = 6.0; // distance from the eye to the back row

  void _build() {
    seats = Stadium.seatLayout(block);
    final canvas = Stadium.seatCanvasSize(block);
    final cx = canvas.width / 2;
    final rows = block.rows;
    final maxSeats = (block.tier == 0 ? 14 : 16) + rows - 1;
    final halfBack = maxSeats * _seatPitch / 2;
    final zFront = _zBack + (rows - 1) * _rowDepth;

    // vertical: back row near the bottom, front row near the top (1/z spacing)
    final yBack = region.bottom - 24;
    final yFront = region.top + 34;
    final invB = 1 / _zBack;
    final invF = 1 / zFront;

    // horizontal: back row fits the region width (before zoom)
    final fx = region.width * 0.46 * _zBack / halfBack;
    final mid = region.center;

    final c = <Offset>[];
    final w = <double>[];
    for (final s in seats) {
      final xm = (s.position.dx - cx) / 26 * _seatPitch;
      final xn = xm / halfBack; // -1..1
      final z = _zBack + (rows - 1 - s.row) * _rowDepth + xn * xn * 1.2;
      final inv = 1 / z;
      final y = yBack + (yFront - yBack) * (invB - inv) / (invB - invF);
      final x = region.center.dx + fx * xm * inv;
      final pos = mid + (Offset(x, y) - mid) * zoom + pan;
      c.add(pos);
      w.add(fx * _seatPitch * inv * 0.8 * zoom);
    }
    centers = c;
    widths = w;
  }

  /// Nearest seat to [p] within a finger-sized radius.
  int? hit(Offset p) {
    int? best;
    var bestD = double.infinity;
    for (var i = 0; i < centers.length; i++) {
      final d = (centers[i] - p).distance;
      final r = math.max(widths[i] * 0.75, 14.0);
      if (d < r && d < bestD) {
        bestD = d;
        best = i;
      }
    }
    return best;
  }

  /// Initial zoom so back-row seats are comfortably tappable (~24 px).
  static double comfortableZoom(Rect region, Block block) {
    final maxSeats = (block.tier == 0 ? 14 : 16) + block.rows - 1;
    final fitPitchPx = region.width * 0.92 / maxSeats;
    return (24 / (fitPitchPx * 0.8)).clamp(1.0, 2.6).toDouble();
  }
}
