import 'dart:math' as math;
import 'dart:ui';

import '../../data/models.dart';
import '../../data/stadium.dart';
import 'camera.dart';

/// Isometric projection + cached screen-space paths for a given canvas size.
/// Shared by the painter (drawing) and the gesture handler (hit-testing),
/// so what you see is exactly what you can tap.
class StadiumLayout {
  StadiumLayout(this.size, [this.camera = VenueCamera.overview]) {
    // base scale fits the whole bowl at the overview camera
    final kw = size.width * 0.94 / 236;
    final kh = size.height * 0.86 / (236 * VenueCamera.overview.squash + 40);
    baseK = math.min(kw, kh);
    k = baseK * camera.zoom;
    center = Offset(size.width / 2, size.height * camera.anchorY + 14 * baseK);
    _cos = math.cos(camera.theta);
    _sin = math.sin(camera.theta);
    _squash = camera.squash;
    // walls look taller as the camera tilts down toward the horizon
    _zf = math.sqrt(math.max(0.0, 1 - _squash * _squash)) / 0.6258;
    _build();
  }

  final Size size;
  final VenueCamera camera;
  late final double baseK;
  late final double k;
  late final Offset center;
  late final double _cos;
  late final double _sin;
  late final double _squash;
  late final double _zf;

  /// plan (x, y, z) → screen
  Offset p(double x, double y, [double z = 0]) {
    final x0 = x - camera.focus.dx;
    final y0 = y - camera.focus.dy;
    final rx = x0 * _cos - y0 * _sin;
    final ry = x0 * _sin + y0 * _cos;
    return Offset(center.dx + rx * k, center.dy + ry * k * _squash - z * k * _zf);
  }

  /// Screen-space drag → plan-space delta (for panning the camera).
  Offset screenDeltaToPlan(Offset d) {
    final rx = d.dx / k;
    final ry = d.dy / (k * _squash);
    return Offset(rx * _cos + ry * _sin, -rx * _sin + ry * _cos);
  }

  Offset pv(Offset v, [double z = 0]) => p(v.dx, v.dy, z);

  // ── cached geometry ───────────────────────────────────────────────────
  final Map<String, Path> blockTop = {}; // block id → sloped top surface
  final Map<String, Path> blockFacade = {}; // outer wall (front half only)
  final Map<String, Path> blockRiser = {}; // inner riser (back half, upper tier)
  final Map<String, List<List<Offset>>> blockRows = {}; // seat-row polylines
  final Map<String, double> blockDepth = {}; // painter's sort key
  final Map<String, Offset> blockCentroid = {};
  final Map<String, Path> standPath = {};
  final Map<String, Path> floorPath = {};
  final Map<String, Rect> standBounds = {};
  final Map<String, Rect> floorBounds = {};
  final List<int> blockedSectors = [];

  late final Path ground;
  late final Path plaza;
  late final Path pitch;
  late final List<Path> pitchStripes;
  late final Path pitchLines;
  late final Path stageTop;
  late final Path stageFront;
  late final Path stageSide;
  late final Rect bounds;

  List<Offset> _arc(Size e, double t0, double t1, double z, {int steps = 8}) {
    return [for (var i = 0; i <= steps; i++) p(e.width * math.cos(t0 + (t1 - t0) * i / steps), e.height * math.sin(t0 + (t1 - t0) * i / steps), z)];
  }

  Path _poly(List<Offset> pts) => Path()..addPolygon(pts, true);

  Path _rectPath(Rect r, double z) => _poly([p(r.left, r.top, z), p(r.right, r.top, z), p(r.right, r.bottom, z), p(r.left, r.bottom, z)]);

  void _build() {
    ground = _poly(_arc(const Size(150, 124), 0, 2 * math.pi, 0, steps: 64));
    plaza = _poly(_arc(const Size(124, 100), 0, 2 * math.pi, 0, steps: 64));
    pitch = _rectPath(Stadium.pitch, 0.2);

    // mowing stripes
    final stripes = <Path>[];
    const n = 12;
    final w = Stadium.pitch.width / n;
    for (var i = 0; i < n; i += 2) {
      stripes.add(_rectPath(Rect.fromLTWH(Stadium.pitch.left + i * w, Stadium.pitch.top, w, Stadium.pitch.height), 0.21));
    }
    pitchStripes = stripes;
    pitchLines = Path()
      ..addPath(_rectPath(Stadium.pitch.deflate(1.5), 0.22), Offset.zero)
      ..moveTo(p(0, Stadium.pitch.top + 1.5, 0.22).dx, p(0, Stadium.pitch.top + 1.5, 0.22).dy)
      ..lineTo(p(0, Stadium.pitch.bottom - 1.5, 0.22).dx, p(0, Stadium.pitch.bottom - 1.5, 0.22).dy)
      ..addPolygon(_arc(const Size(9.15, 9.15), 0, 2 * math.pi, 0.22, steps: 32), true);

    // stage box
    final s = Stadium.stage;
    const h = Stadium.stageHeight;
    stageTop = _rectPath(s, h);
    stageFront = _poly([p(s.right, s.top, h), p(s.right, s.bottom, h), p(s.right, s.bottom, 0), p(s.right, s.top, 0)]);
    stageSide = _poly([p(s.left, s.bottom, h), p(s.right, s.bottom, h), p(s.right, s.bottom, 0), p(s.left, s.bottom, 0)]);

    // floor zones
    for (final f in Stadium.floorZones) {
      final path = _rectPath(f.rect, 0.4);
      floorPath[f.id] = path;
      floorBounds[f.id] = path.getBounds();
    }

    // seating blocks
    for (final b in Stadium.blocks) {
      final t = Stadium.sectorAngle(b.sector);
      final t0 = t - Stadium.sectorSweep / 2 + 0.012;
      final t1 = t + Stadium.sectorSweep / 2 - 0.012;
      final eIn = b.tier == 0 ? Stadium.inner : Stadium.mid;
      final eOut = b.tier == 0 ? Stadium.mid : Stadium.outer;
      final z = b.tier == 0 ? Stadium.lowerZ : Stadium.upperZ;

      final innerEdge = _arc(eIn, t0, t1, z[0]);
      final outerEdge = _arc(eOut, t0, t1, z[1]);
      blockTop[b.id] = _poly([...innerEdge, ...outerEdge.reversed]);

      // seat rows: interpolated arcs between inner & outer edge
      final rows = <List<Offset>>[];
      const rowCount = 6;
      for (var r = 1; r < rowCount; r++) {
        final f = r / rowCount;
        final e = Size(eIn.width + (eOut.width - eIn.width) * f, eIn.height + (eOut.height - eIn.height) * f);
        rows.add(_arc(e, t0 + 0.01, t1 - 0.01, z[0] + (z[1] - z[0]) * f, steps: 6));
      }
      blockRows[b.id] = rows;

      final mid = Stadium.onEllipse(Size((eIn.width + eOut.width) / 2, (eIn.height + eOut.height) / 2), t);
      final front = math.sin(t + camera.theta) > -0.15; // faces the viewer (south-ish after rotation)
      if (b.tier == 1 && front) {
        final top = _arc(eOut, t0, t1, z[1]);
        final bottom = _arc(eOut, t0, t1, 0);
        blockFacade[b.id] = _poly([...top, ...bottom.reversed]);
      }
      if (b.tier == 1 && !front) {
        final low = _arc(eIn, t0, t1, Stadium.lowerZ[1]);
        final high = _arc(eIn, t0, t1, z[0]);
        blockRiser[b.id] = _poly([...low, ...high.reversed]);
      }
      blockCentroid[b.id] = pv(mid, (z[0] + z[1]) / 2);
      // far (top of screen) first; upper tier after lower at same depth
      blockDepth[b.id] = pv(mid).dy + b.tier * 0.01 + (front ? 1000 : 0) * b.tier;
    }

    for (final sector in Stadium.blockedSectors) {
      blockedSectors.add(sector);
    }

    for (final s in Stadium.stands) {
      final path = Path();
      for (final b in Stadium.blocksOf(s.id)) {
        path.addPath(blockTop[b.id]!, Offset.zero);
      }
      standPath[s.id] = path;
      standBounds[s.id] = path.getBounds();
    }

    // blocked (behind stage) sectors for drawing only
    for (final sector in blockedSectors) {
      for (final tier in [0, 1]) {
        final t = Stadium.sectorAngle(sector);
        final t0 = t - Stadium.sectorSweep / 2 + 0.012;
        final t1 = t + Stadium.sectorSweep / 2 - 0.012;
        final eIn = tier == 0 ? Stadium.inner : Stadium.mid;
        final eOut = tier == 0 ? Stadium.mid : Stadium.outer;
        final z = tier == 0 ? Stadium.lowerZ : Stadium.upperZ;
        blockedPaths.add(_poly([..._arc(eIn, t0, t1, z[0]), ..._arc(eOut, t0, t1, z[1]).reversed]));
      }
    }

    bounds = _poly(_arc(Stadium.outer, 0, 2 * math.pi, 0, steps: 48)).getBounds().expandToInclude(
          _poly(_arc(Stadium.outer, 0, 2 * math.pi, Stadium.upperZ[1], steps: 48)).getBounds(),
        );
  }

  final List<Path> blockedPaths = [];

  /// Floodlight masts at the four corners.
  late final List<Mast> masts = [
        for (final a in [0.62, 2.52, 3.76, 5.66])
          Mast(pv(Stadium.onEllipse(const Size(118, 94), a)), pv(Stadium.onEllipse(const Size(118, 94), a), 46)),
      ];

  /// Blocks sorted back-to-front for painting.
  late final List<Block> paintOrder = [...Stadium.blocks]..sort((a, b) => blockDepth[a.id]!.compareTo(blockDepth[b.id]!));

  // ── hit testing ───────────────────────────────────────────────────────
  /// Returns a stand id, a floor zone id (prefixed `floor:`), or null.
  String? hitStandOrFloor(Offset local) {
    // front-most first
    final order = paintOrder.reversed;
    for (final b in order) {
      if (blockTop[b.id]!.contains(local)) return b.standId;
    }
    for (final f in Stadium.floorZones) {
      if (floorPath[f.id]!.contains(local)) return 'floor:${f.id}';
    }
    return null;
  }

  String? hitBlock(Offset local, String standId) {
    for (final b in paintOrder.reversed) {
      if (b.standId == standId && blockTop[b.id]!.contains(local)) return b.id;
    }
    return null;
  }
}

class Mast {
  const Mast(this.base, this.top);

  final Offset base;
  final Offset top;
}
