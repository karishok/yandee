import '../../domain/shapes/shape_kind.dart';
import '../../domain/shapes/shape_picture.dart';
import 'shape_geometry.dart';

/// The pictures of the "Фигурки" game. The pieces, backgrounds, extras and
/// shape icons are gouache paintings in the style of the scenes (originals in
/// `tool/shapes_art/`, made into WebP by `tool/prepare_shapes_art.py`). Only
/// the dashed empty places, the kite's string and the small moving effects
/// are drawn here, as SVG or paint in card units (300 × 300).

const shapesInk = '#2b211a';
const _hint = '#ffb21a';

String _n(double value) => svgNumber(value);

/// Blends two `#rrggbb` colours: t = 0 gives [a], t = 1 gives [b].
String mixHex(String a, String b, double t) {
  final pa = int.parse(a.substring(1), radix: 16), pb = int.parse(b.substring(1), radix: 16);
  String channel(int shift) {
    final value = (((pa >> shift) & 255) * (1 - t) + ((pb >> shift) & 255) * t).round();
    return value.toRadixString(16).padLeft(2, '0');
  }

  return '#${channel(16)}${channel(8)}${channel(0)}';
}

/// The tones a painted wooden piece is drawn with.
class Shades {
  const Shades(this.fill, this.light, this.side, this.line);
  final String fill;
  final String light;
  final String side;
  final String line;
}

Shades shadesOf(String fill) => Shades(
      fill,
      mixHex(fill, '#fff8ec', .38),
      mixHex(fill, '#3b2410', .32),
      mixHex(fill, '#3b2410', .62),
    );

/// Toy paint, warm like the scenes: the shape icons not yet met and the
/// confetti.
abstract final class ToyColors {
  static const red = '#e2553f';
  static const blue = '#3f8fd8';
  static const yellow = '#f6c447';
  static const green = '#5daa4f';
  static const darkGreen = '#3f8a45';
  static const orange = '#f08a3a';
  static const purple = '#9a6cc9';
  static const pink = '#ef8fb0';
  static const brown = '#a8703f';
  static const lightBlue = '#7cc6e8';
  static const white = '#f7f1e6';
  static const black = '#4a4038';
  static const cone = '#e0b06a';
  static const skin = '#f8d9b8';
  static const silver = '#ebe5da';
}

/// Small moving things that appear when a picture comes alive.
enum EffectKind { puff, bubble, twinkle, glow, flame, risingHeart, zz, sparkle, speedLines }

class PictureEffect {
  const PictureEffect(this.kind, this.x, this.y, {this.color = '#fff7b0', this.delay = 0, this.size = 1});
  final EffectKind kind;
  final double x;
  final double y;
  final String color;

  /// Seconds after the picture comes alive before this one starts.
  final double delay;
  final double size;
}

/// A painted thing that belongs to a picture without being one of its
/// pieces (the bear's ears, the chimney): `assets/shapes/extras/<image>.webp`
/// stretched over [box], mirrored when [flip].
class PictureExtra {
  const PictureExtra(this.image, this.box, {this.flip = false});
  final String image;
  final CardBox box;
  final bool flip;

  String get asset => 'assets/shapes/extras/$image.webp';
}

class PictureArt {
  const PictureArt({
    required this.pieces,
    this.dark = false,
    this.extras = const [],
    this.string = '',
    this.drop,
    this.effects = const [],
  });

  /// The painting of each slot, `assets/shapes/pieces/<name>.webp`: the
  /// piece as it stands in the picture, filling its box.
  final List<String> pieces;

  /// Dashed outlines are drawn light on this (night) background.
  final bool dark;

  /// Behind the pieces, moving with the picture.
  final List<PictureExtra> extras;

  /// SVG path data of a string behind the pieces (the kite's).
  final String string;

  /// Falls onto the finished picture when it comes alive (the cherry).
  final PictureExtra? drop;

  final List<PictureEffect> effects;
}

// ------------------------------------------------------------- pictures

const Map<String, PictureArt> _art = {
  'ice_cream': PictureArt(
    pieces: ['ice_cream_cone', 'ice_cream_scoop'],
    drop: PictureExtra('cherry', CardBox(133, 16, 34, 44)),
  ),
  'house': PictureArt(
    pieces: ['house_wall', 'house_roof', 'house_window'],
    extras: [PictureExtra('chimney', CardBox(182, 50, 40, 50))],
    effects: [
      PictureEffect(EffectKind.puff, 202, 46),
      PictureEffect(EffectKind.puff, 202, 46, delay: .5),
      PictureEffect(EffectKind.puff, 202, 46, delay: 1.05),
      PictureEffect(EffectKind.glow, 126, 194),
    ],
  ),
  'car': PictureArt(
    pieces: ['car_body', 'wheel', 'wheel'],
    effects: [PictureEffect(EffectKind.speedLines, 50, 140)],
  ),
  'tree': PictureArt(
    pieces: ['tree_trunk', 'tree_bottom', 'tree_top'],
    effects: [
      PictureEffect(EffectKind.twinkle, 118, 182, color: '#ffc929'),
      PictureEffect(EffectKind.twinkle, 178, 168, color: '#ec4a3a', delay: .15),
      PictureEffect(EffectKind.twinkle, 150, 210, color: '#6fd0f6', delay: .3),
      PictureEffect(EffectKind.twinkle, 206, 214, color: '#ff7eb6', delay: .45),
      PictureEffect(EffectKind.twinkle, 96, 220, color: '#ffc929'),
      PictureEffect(EffectKind.twinkle, 150, 74, color: '#ec4a3a', delay: .15),
      PictureEffect(EffectKind.twinkle, 128, 104, color: '#6fd0f6', delay: .3),
      PictureEffect(EffectKind.twinkle, 174, 104, color: '#ffc929', delay: .45),
    ],
  ),
  'train': PictureArt(
    pieces: ['train_boiler', 'train_cab', 'wheel', 'wheel'],
    extras: [PictureExtra('train_funnel', CardBox(34, 88, 46, 54))],
    effects: [
      PictureEffect(EffectKind.puff, 57, 84),
      PictureEffect(EffectKind.puff, 57, 84, delay: .5),
      PictureEffect(EffectKind.puff, 57, 84, delay: 1.05),
    ],
  ),
  'fish': PictureArt(
    pieces: ['fish_tail', 'fish_body', 'fish_eye'],
    effects: [
      PictureEffect(EffectKind.bubble, 244, 140),
      PictureEffect(EffectKind.bubble, 244, 140, delay: .6, size: .8),
      PictureEffect(EffectKind.bubble, 244, 140, delay: 1.2, size: .65),
    ],
  ),
  'rocket': PictureArt(
    dark: true,
    pieces: ['rocket_body', 'rocket_nose', 'rocket_window', 'star'],
    extras: [
      PictureExtra('rocket_fin', CardBox(56, 206, 54, 45)),
      PictureExtra('rocket_fin', CardBox(190, 206, 54, 45), flip: true),
    ],
    effects: [
      PictureEffect(EffectKind.flame, 150, 258),
      PictureEffect(EffectKind.sparkle, 198, 30),
      PictureEffect(EffectKind.sparkle, 286, 104, delay: .25),
    ],
  ),
  'bear': PictureArt(
    pieces: ['bear_body', 'bear_head', 'bear_heart'],
    extras: [
      PictureExtra('bear_ear', CardBox(80, 38, 52, 46)),
      PictureExtra('bear_ear', CardBox(168, 38, 52, 46), flip: true),
      PictureExtra('bear_foot', CardBox(100, 248, 36, 45)),
      PictureExtra('bear_foot', CardBox(164, 248, 36, 45), flip: true),
    ],
    effects: [
      PictureEffect(EffectKind.risingHeart, 226, 96, color: '#ef8fb0'),
      PictureEffect(EffectKind.risingHeart, 72, 120, color: '#ef8fb0', delay: .7),
      PictureEffect(EffectKind.risingHeart, 238, 170, color: '#ef8fb0', delay: 1.4),
    ],
  ),
  'boat': PictureArt(
    pieces: ['boat_sail_big', 'boat_sail_small', 'boat_hull'],
    extras: [PictureExtra('mast', CardBox(143, 26, 58, 154))],
  ),
  'kite': PictureArt(
    pieces: ['kite', 'kite_bow_yellow', 'kite_bow_green'],
    string: 'M150 203 C150 230 110 250 40 275',
  ),
  'night_sky': PictureArt(
    dark: true,
    pieces: ['moon', 'star', 'star'],
    effects: [
      PictureEffect(EffectKind.zz, 104, 64),
      PictureEffect(EffectKind.zz, 118, 44, delay: .8, size: .7),
      PictureEffect(EffectKind.sparkle, 60, 230, delay: .1),
      PictureEffect(EffectKind.sparkle, 130, 180, delay: .35),
    ],
  ),
  'clown': PictureArt(
    pieces: ['clown_face', 'clown_hat', 'clown_nose', 'clown_cheek', 'clown_cheek'],
    extras: [
      PictureExtra('clown_hair', CardBox(34, 112, 64, 64)),
      PictureExtra('clown_hair', CardBox(202, 112, 64, 64), flip: true),
      PictureExtra('clown_collar', CardBox(85, 226, 130, 76)),
    ],
  ),
};

PictureArt artOf(ShapePicture picture) => _art[picture.id]!;

/// The painting of slot [index] of [picture].
String pieceAssetOf(ShapePicture picture, int index) => 'assets/shapes/pieces/${artOf(picture).pieces[index]}.webp';

/// The painted background of [picture].
String backgroundAssetOf(ShapePicture picture) => 'assets/shapes/backgrounds/${picture.id}.webp';

/// The painted icon of [kind] in the top bar.
String kindIconAssetOf(ShapeKind kind) => 'assets/shapes/icons/${kind.name}.webp';

// ------------------------------------------------------------- layers

const _svgOpen = '<svg xmlns="http://www.w3.org/2000/svg"';

// An empty place: a dashed outline over a soft halo of the opposite tone, so
// it reads on any ground — the sky of a night picture as well as a light
// piece already standing under it (the porthole on the rocket's body).
String _outlineArt(ShapeSlot slot, {required bool dark, required bool highlighted}) {
  final up = slot.upright;
  final d = shapePathData(slot.kind, up.width, up.height);
  final String body;
  if (highlighted) {
    body = '<path d="$d" fill="#fff8ec" fill-opacity=".7" stroke="$_hint" stroke-width="6" stroke-linejoin="round"/>';
  } else if (dark) {
    body =
        '<path d="$d" fill="#fff8ec" fill-opacity=".18" stroke="$shapesInk" stroke-opacity=".45" stroke-width="7" stroke-linejoin="round"/>'
        '<path d="$d" fill="none" stroke="#fff3d6" stroke-width="3.5" stroke-dasharray="9 7" stroke-linejoin="round"/>';
  } else {
    body =
        '<path d="$d" fill="#fff8f0" fill-opacity=".62" stroke="#fff8f0" stroke-opacity=".8" stroke-width="7" stroke-linejoin="round"/>'
        '<path d="$d" fill="none" stroke="#8a6f55" stroke-width="3.5" stroke-dasharray="9 7" stroke-linejoin="round"/>';
  }
  return '<g transform="${slotTransform(slot)}">$body</g>';
}

/// The box a piece is drawn in on its own: its slot (the painting fills it).
CardBox pieceFrame(ShapeSlot slot) => slot.box;

/// The empty place of slot [index] of [picture], as a full-card layer: a
/// dashed outline, lit up when [highlighted].
String slotOutlineSvg(ShapePicture picture, int index, {bool highlighted = false}) => '$_svgOpen viewBox="0 0 300 300">'
    '${_outlineArt(picture.slots[index], dark: artOf(picture).dark, highlighted: highlighted)}</svg>';

/// The kite's string, or an empty string.
String stringSvg(ShapePicture picture) {
  final d = artOf(picture).string;
  return d.isEmpty
      ? ''
      : '$_svgOpen viewBox="0 0 300 300"><path d="$d" stroke="#76675a" stroke-width="3" fill="none" stroke-linecap="round"/></svg>';
}

const Map<ShapeKind, (double, double, String)> _icons = {
  ShapeKind.circle: (22, 22, ToyColors.red),
  ShapeKind.triangle: (24, 21, ToyColors.yellow),
  ShapeKind.square: (20, 20, ToyColors.blue),
  ShapeKind.rectangle: (26, 15, ToyColors.green),
  ShapeKind.oval: (26, 18, ToyColors.orange),
  ShapeKind.star: (25, 24, ToyColors.yellow),
  ShapeKind.heart: (24, 22, ToyColors.pink),
  ShapeKind.semicircle: (26, 13, ToyColors.purple),
  ShapeKind.rhombus: (18, 26, ToyColors.lightBlue),
  ShapeKind.crescent: (24, 24, ToyColors.yellow),
};

/// The little icon of [kind] in the top bar: painted once [met], a dashed
/// outline before.
String kindIconSvg(ShapeKind kind, {required bool met}) {
  final (w, h, color) = _icons[kind]!;
  final k = shadesOf(color);
  final paint = met
      ? 'fill="${k.fill}" stroke="${k.line}" stroke-width="2"'
      : 'fill="none" stroke="#dcc2a2" stroke-width="2" stroke-dasharray="3 3"';
  return '$_svgOpen viewBox="-3 -3 34 34"><g transform="translate(${_n((28 - w) / 2)} ${_n((28 - h) / 2)})">'
      '<path d="${shapePathData(kind, w, h)}" $paint stroke-linejoin="round"/></g></svg>';
}
