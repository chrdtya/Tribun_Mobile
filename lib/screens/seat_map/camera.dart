import 'dart:math' as math;
import 'dart:ui';

import '../../data/models.dart';
import '../../data/stadium.dart';

/// Virtual camera over the plan. Every frame the stadium is re-projected
/// through the current camera, so moving it feels like flying.
class VenueCamera {
  const VenueCamera({
    required this.focus,
    required this.zoom,
    required this.theta,
    required this.squash,
    required this.anchorY,
  });

  /// plan point shown at the screen anchor
  final Offset focus;
  final double zoom;

  /// rotation of the plan around the focus
  final double theta;

  /// vertical foreshortening (1 = top-down, lower = more tilted)
  final double squash;

  /// where [focus] lands vertically (0 top → 1 bottom)
  final double anchorY;

  static const overview = VenueCamera(focus: Offset.zero, zoom: 1, theta: -0.42, squash: 0.78, anchorY: 0.5);

  VenueCamera copyWith({Offset? focus, double? zoom, double? theta, double? squash, double? anchorY}) => VenueCamera(
        focus: focus ?? this.focus,
        zoom: zoom ?? this.zoom,
        theta: theta ?? this.theta,
        squash: squash ?? this.squash,
        anchorY: anchorY ?? this.anchorY,
      );

  static VenueCamera lerp(VenueCamera a, VenueCamera b, double t) => VenueCamera(
        focus: Offset.lerp(a.focus, b.focus, t)!,
        zoom: lerpDouble(a.zoom, b.zoom, t)!,
        theta: lerpDouble(a.theta, b.theta, t)!,
        squash: lerpDouble(a.squash, b.squash, t)!,
        anchorY: lerpDouble(a.anchorY, b.anchorY, t)!,
      );

  /// Rotation that puts plan direction [angle] at the bottom of the screen,
  /// choosing the turn closest to [from] (no full spins).
  static double facing(double angle, double from) {
    var th = math.pi / 2 - angle;
    while (th - from > math.pi) {
      th -= 2 * math.pi;
    }
    while (th - from < -math.pi) {
      th += 2 * math.pi;
    }
    return th;
  }

  /// Look at the stand from the pitch: its rows face you, stage below.
  static VenueCamera forStand(Stand stand, VenueCamera from) {
    final c = Stadium.standCenter(stand);
    return VenueCamera(
      focus: Offset.lerp(c, Offset.zero, 0.3)!,
      zoom: 1.75,
      theta: facing(Stadium.standAngle(stand) + math.pi, from.theta),
      squash: 0.7,
      anchorY: 0.44,
    );
  }

  /// Swing behind the block and dive in: low, tilted, stage ahead —
  /// as if you are walking to your seat.
  static VenueCamera forBlock(Block block, VenueCamera from) {
    final c = Stadium.blockCenter(block);
    return VenueCamera(
      focus: Offset.lerp(c, Offset.zero, 0.5)!,
      zoom: 2.7,
      theta: facing(Stadium.sectorAngle(block.sector), from.theta),
      squash: 0.5,
      anchorY: 0.3,
    );
  }

  static VenueCamera forFloor(FloorZone zone, VenueCamera from) => VenueCamera(
        focus: zone.rect.center,
        zoom: 2.0,
        theta: from.theta,
        squash: 0.72,
        anchorY: 0.42,
      );
}
