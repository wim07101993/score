// The images of the Play Store listing, and the app's icon on every platform.
//
//   flutter test tool/store_listing/images_test.dart
//
// writes the phone screenshots, the icon and the feature graphic into
// android/fastlane/metadata/android/en-US/images, where
// .github/workflows/release-google-play.yml picks them up, and the app's icon
// into android/app/src/main/res, web/, windows/runner/resources and
// linux/runner/resources: one mark, drawn once. It is a test only because a test can
// start the whole app signed in, with what it shows put straight into the
// stores, and draw it the way it looks on Android; it lives outside test/ so
// that `flutter test` does not rewrite them on every run.
//
// The screenshots come first: the feature graphic is cut from the first one.
// The scores are in scores/: public-domain music, engraved for this.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/app.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/collections/storage/collections_database.dart';
import 'package:score/features/observability/get_it.dart';
import 'package:score/features/scores/models/creators.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/features/scores/storage/score_documents.dart';
import 'package:score/features/scores/storage/scores_database.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sets/storage/sets_database.dart';
import 'package:score/features/settings/models.dart';
import 'package:score/features/settings/storage/settings_store.dart';
import 'package:score/router.dart';

import '../../test/test_get_it.dart';

const _images = 'android/fastlane/metadata/android/en-US/images';
const _out = '$_images/phoneScreenshots';
const _res = 'android/app/src/main/res';
const _web = 'web';

// 1080 × 1920, the size Google asks of a phone screenshot, at the density of
// a common phone: 411 × 731 logical pixels.
const _physical = Size(1080, 1920);
const _density = 2.625;

const _player = {
  'sub': 'player',
  'name': 'Alex',
  'roles': {
    'score_viewer': <String, dynamic>{},
    'score_editor': <String, dynamic>{},
  },
};

final _changed = DateTime.utc(2026, 11, 20);

Score _score(
  String id,
  String title, {
  List<String> composers = const [],
  List<String> lyricists = const [],
  List<String> instruments = const [],
  List<String> tags = const [],
  bool downloaded = false,
}) => Score(
  id: id,
  lastChangedAt: _changed,
  work: Work(title: title),
  creators: Creators(composers: composers, lyricists: lyricists),
  instruments: instruments,
  tags: tags,
  lastFetchedFileAt: downloaded ? _changed : null,
);

final _scores = [
  _score(
    'amazing-grace',
    'Amazing Grace',
    composers: ['Traditional'],
    lyricists: ['John Newton'],
    instruments: ['voice.vocals', 'keyboard.piano'],
    tags: ['hymn'],
    downloaded: true,
  ),
  _score(
    'ode-to-joy',
    'Ode to Joy',
    composers: ['Ludwig van Beethoven'],
    instruments: ['strings.violin', 'strings.cello'],
    tags: ['classical'],
    downloaded: true,
  ),
  _score(
    'greensleeves',
    'Greensleeves',
    composers: ['Traditional'],
    instruments: ['pluck.guitar.nylon-string'],
    tags: ['folk'],
  ),
  _score(
    'scarborough-fair',
    'Scarborough Fair',
    composers: ['Traditional'],
    instruments: ['voice.vocals', 'pluck.guitar.steel-string'],
    tags: ['folk'],
  ),
  _score(
    'saints',
    'When the Saints Go Marching In',
    composers: ['Traditional'],
    instruments: ['brass.trumpet', 'brass.trombone.tenor'],
    tags: ['jazz'],
  ),
  _score(
    'canon',
    'Canon in D',
    composers: ['Johann Pachelbel'],
    instruments: ['strings.violin', 'strings.cello'],
    tags: ['classical'],
  ),
  _score(
    'auld-lang-syne',
    'Auld Lang Syne',
    composers: ['Traditional'],
    lyricists: ['Robert Burns'],
    instruments: ['voice.vocals', 'keyboard.piano'],
    tags: ['folk'],
  ),
  _score(
    'entertainer',
    'The Entertainer',
    composers: ['Scott Joplin'],
    instruments: ['keyboard.piano'],
    tags: ['ragtime'],
  ),
  _score(
    'swing-low',
    'Swing Low, Sweet Chariot',
    composers: ['Wallace Willis'],
    instruments: ['voice.vocals'],
    tags: ['spiritual'],
  ),
  _score(
    'air',
    'Air on the G String',
    composers: ['Johann Sebastian Bach'],
    instruments: ['strings.violin', 'strings.cello'],
    tags: ['classical'],
  ),
];

final _set = ScoreSet(
  id: 'friday',
  title: 'Friday at The Anchor',
  description: 'Doors at eight, first set at nine.',
  entries: const [
    SetEntry(
      id: '1',
      scoreId: 'saints',
      description: 'Count in loud',
      transposition: 0,
    ),
    SetEntry(
      id: '2',
      scoreId: 'scarborough-fair',
      description: 'Capo 2',
      transposition: 2,
    ),
    SetEntry(
      id: '3',
      scoreId: 'amazing-grace',
      description: 'Slow, voice and piano only',
      transposition: 0,
    ),
    SetEntry(
      id: '4',
      scoreId: 'entertainer',
      description: '',
      transposition: 0,
    ),
    SetEntry(
      id: '5',
      scoreId: 'auld-lang-syne',
      description: 'Everybody joins in',
      transposition: -2,
    ),
  ],
  sharedWith: const [],
  isOwner: true,
  lastChangedAt: _changed,
);

final _collection = Collection(
  id: 'hymns',
  title: 'Hymns and spirituals',
  description: '',
  entries: const [
    CollectionEntry(id: '1', scoreId: 'amazing-grace'),
    CollectionEntry(id: '2', scoreId: 'swing-low'),
  ],
  sharedWith: const [],
  isOwner: true,
  lastChangedAt: _changed,
);

Future<void> _loadFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  // The engraver names no family for the words of a score — the title, the
  // part names, the lyrics — and leaves them to the platform, which on Android
  // is Roboto. A test's platform has a font of boxes for that, so Roboto is
  // put in its place.
  final fallback = FontLoader('FlutterTest');
  for (final weight in ['Regular', 'Italic', 'Medium', 'Bold']) {
    fallback.addFont(rootBundle.load('assets/fonts/roboto/Roboto-$weight.ttf'));
  }
  await fallback.load();
}

// Every request fails the way it does without a network, which the app takes
// quietly, rather than with the 400 a test answers by default, which it puts
// on screen.
class _Offline implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw const SocketException('drawing the store listing, offline');
}

class _OfflineOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _Offline();
}

Future<void> _seed({ThemeMode themeMode = ThemeMode.light}) async {
  await GetIt.I.registerForTesting(user: _player);
  GetIt.I.registerLazySingleton(() => AppRouter());
  for (final id in ['amazing-grace', 'ode-to-joy']) {
    await GetIt.I<ScoreDocuments>().write(
      id,
      File('tool/store_listing/scores/${id.replaceAll('-', '_')}.musicxml')
          .readAsStringSync(),
    );
  }
  for (final score in _scores) {
    await GetIt.I<ScoresDatabase>().put(score);
  }
  await GetIt.I<SetsDatabase>().put(_set);
  await GetIt.I<CollectionsDatabase>().put(_collection);
  final settings = GetIt.I<SettingsStore>();
  await settings.write(themeModeKey, themeModeToStore(themeMode));
  await settings.write(
    pageLookKey(Brightness.dark),
    pageLookToStore(Brightness.dark, (brightness: 0.4, warmth: 0.7)),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
  }
}

Future<void> _shoot(
  WidgetTester tester,
  String name,
  String route, {
  ThemeMode themeMode = ThemeMode.light,
  Future<void> Function(WidgetTester tester)? before,
}) async {
  tester.view
    ..physicalSize = _physical
    ..devicePixelRatio = _density;
  addTearDown(tester.view.reset);
  // Off in tests by default, which draws a raised button with a hard outline
  // in place of its shadow. Set back before the test ends, which checks.
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);

  final http = HttpOverrides.current;
  HttpOverrides.global = _OfflineOverrides();
  addTearDown(() => HttpOverrides.global = http);

  await tester.runAsync(_loadFonts);
  await tester.runAsync(() => _seed(themeMode: themeMode));
  addTearDown(GetIt.I.popScope);

  final boundary = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: boundary,
      child: ScoreApp(initialRoute: route),
    ),
  );
  await _settle(tester);
  if (before != null) {
    await before(tester);
    await _settle(tester);
  }
  // Long enough for the message about the server being out of reach to have
  // come and gone: zooming a song of a set out writes how it is read to the
  // set, which is done online, and says so when it cannot be.
  await tester.pump(const Duration(seconds: 10));
  await _settle(tester);

  await _write(tester, boundary, '$_out/$name.png', pixelRatio: _density);
}

Future<Uint8List> _png(
  WidgetTester tester,
  GlobalKey boundary, {
  double pixelRatio = 1,
}) async {
  final png = await tester.runAsync(() async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  return png!;
}

void _save(String path, List<int> bytes) =>
    (File(path)..parent.createSync(recursive: true)).writeAsBytesSync(bytes);

Future<void> _write(
  WidgetTester tester,
  GlobalKey boundary,
  String path, {
  double pixelRatio = 1,
}) async => _save(path, await _png(tester, boundary, pixelRatio: pixelRatio));

/// A Windows icon holding [pngs], square PNGs by their size, each stored as it
/// is: Windows has read PNG entries since Vista.
Uint8List _icoOf(Map<int, Uint8List> pngs) {
  const header = 6;
  const entry = 16;
  final out = BytesBuilder()..add(_uint16s([0, 1, pngs.length]));
  var offset = header + entry * pngs.length;
  for (final MapEntry(key: size, value: png) in pngs.entries) {
    // A size of 256 is written as 0, which is what a byte of it wraps to.
    out
      ..add([size % 256, size % 256, 0, 0])
      ..add(_uint16s([1, 32]))
      ..add(_uint32s([png.length, offset]));
    offset += png.length;
  }
  for (final png in pngs.values) {
    out.add(png);
  }
  return out.toBytes();
}

Uint8List _uint16s(List<int> values) {
  final data = ByteData(values.length * 2);
  for (var i = 0; i < values.length; i++) {
    data.setUint16(i * 2, values[i], Endian.little);
  }
  return data.buffer.asUint8List();
}

Uint8List _uint32s(List<int> values) {
  final data = ByteData(values.length * 4);
  for (var i = 0; i < values.length; i++) {
    data.setUint32(i * 4, values[i], Endian.little);
  }
  return data.buffer.asUint8List();
}

// The mark: a treble clef on a staff, in the colour of paper on the app's
// blue. The clef is Bravura's, the font the engraver draws every score in.
const _blue = Color(0xFF3B5BA5);
const _deepBlue = Color(0xFF2B4580);
const _paper = Color(0xFFF7F2E6);

class _Mark extends CustomPainter {
  const _Mark({
    required this.space,
    this.background,
    this.corner = 0,
  });

  /// A staff space, as a share of the shorter side.
  final double space;

  /// Left out for the foreground of an adaptive icon, which Android puts on a
  /// background of its own.
  final Color? background;

  /// The rounding of the corners, as a share of the shorter side.
  final double corner;

  // Bravura's gClef, in staff spaces from the G line it sits on: 2.632 below
  // it, 4.392 above, 2.684 wide.
  static const _below = 2.632;
  static const _above = 4.392;
  static const _width = 2.684;

  @override
  void paint(Canvas canvas, Size size) {
    final s = space * size.shortestSide;
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(corner * size.shortestSide),
    );
    canvas.save();
    canvas.clipRRect(shape);
    if (background != null) {
      canvas.drawRect(Offset.zero & size, Paint()..color = background!);
    }
    // The clef is centred, and the staff goes where the clef puts it: the G
    // line, the second from the bottom, is the clef's baseline.
    final gLine = size.height / 2 + s * (_above - _below) / 2;
    final line = Paint()
      ..color = _paper.withValues(alpha: 0.55)
      ..strokeWidth = 0.16 * s;
    for (var i = -1; i < 4; i++) {
      final y = gLine - i * s;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    final clef = TextPainter(
      text: TextSpan(
        text: '\uE050',
        style: TextStyle(
          fontFamily: 'Bravura',
          package: 'songbird_smufl',
          fontSize: 4 * s,
          color: _paper,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final baseline = clef.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    clef.paint(
      canvas,
      Offset(size.width / 2 - _width * s / 2, gLine - baseline),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Mark old) => false;
}

Future<void> _draw(
  WidgetTester tester,
  Size size,
  Widget picture,
  String path,
) async => _save(path, await _drawn(tester, size, picture));

Future<Uint8List> _drawn(
  WidgetTester tester,
  Size size,
  Widget picture,
) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final boundary = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: boundary,
          child: SizedBox.fromSize(size: size, child: picture),
        ),
      ),
    ),
  );
  await tester.pump();
  return _png(tester, boundary);
}

Future<ui.Image> _decode(WidgetTester tester, String path) async {
  final image = await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(
      File(path).readAsBytesSync(),
    );
    return (await codec.getNextFrame()).image;
  });
  return image!;
}

// A piece of a picture: the part of [image] inside [from], scaled to fill.
class _Crop extends CustomPainter {
  const _Crop(this.image, this.from);

  final ui.Image image;
  final Rect from;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawImageRect(
    image,
    from,
    Offset.zero & size,
    Paint()..filterQuality = FilterQuality.high,
  );

  @override
  bool shouldRepaint(_Crop old) => false;
}

Future<void> Function(WidgetTester) _smaller(int times) => (tester) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(find.byTooltip('Smaller'));
    await tester.pump();
  }
};

void main() {
  setUpAll(GetIt.I.registerLogging);

  testWidgets('screenshot 1: a song of a set, on the stand', (tester) async {
    await _shoot(
      tester,
      '1',
      '/sets/friday/3?isPerforming=true',
      before: _smaller(10),
    );
  });

  testWidgets('screenshot 2: the library', (tester) async {
    await _shoot(tester, '2', '/scores');
  });

  testWidgets('screenshot 3: a set', (tester) async {
    await _shoot(tester, '3', '/sets/friday');
  });

  testWidgets('screenshot 4: a score in the dark', (tester) async {
    await _shoot(
      tester,
      '4',
      '/scores/ode-to-joy?isPerforming=true',
      themeMode: ThemeMode.dark,
      before: _smaller(10),
    );
  });

  testWidgets('screenshot 5: the lamp on the page', (tester) async {
    await _shoot(
      tester,
      '5',
      '/settings',
      themeMode: ThemeMode.dark,
      before: (tester) => tester.ensureVisible(
        find.text('The page, in the dark'),
      ),
    );
  });

  testWidgets('the icon of the listing', (tester) async {
    await tester.runAsync(_loadFonts);
    // Square: Google rounds the corners itself.
    await _draw(
      tester,
      const Size.square(512),
      const CustomPaint(painter: _Mark(space: 0.1, background: _blue)),
      '$_images/icon.png',
    );
  });

  testWidgets('the android launcher icon', (tester) async {
    await tester.runAsync(_loadFonts);
    for (final (density, scale) in [
      ('mdpi', 1.0),
      ('hdpi', 1.5),
      ('xhdpi', 2.0),
      ('xxhdpi', 3.0),
      ('xxxhdpi', 4.0),
    ]) {
      // Android 8 and later: a foreground of 108dp, of which the middle 66dp
      // is sure to be seen whatever shape the launcher cuts it to. The
      // background is a colour (values/ic_launcher_background.xml).
      await _draw(
        tester,
        Size.square(108 * scale),
        const CustomPaint(painter: _Mark(space: 0.075)),
        '$_res/mipmap-$density/ic_launcher_foreground.png',
      );
      // Android 7 has no adaptive icons and shows this one as it is.
      await _draw(
        tester,
        Size.square(48 * scale),
        const CustomPaint(
          painter: _Mark(space: 0.1, background: _blue, corner: 0.2),
        ),
        '$_res/mipmap-$density/ic_launcher.png',
      );
    }
  });

  // The icon as most places show it: the mark on a rounded square, as Android
  // 7 shows it too.
  const shaped = CustomPaint(
    painter: _Mark(space: 0.1, background: _blue, corner: 0.2),
  );

  testWidgets('the web app icons', (tester) async {
    await tester.runAsync(_loadFonts);
    await _draw(tester, const Size.square(32), shaped, '$_web/favicon.png');
    for (final size in [192.0, 512.0]) {
      await _draw(
        tester,
        Size.square(size),
        shaped,
        '$_web/icons/Icon-${size.toInt()}.png',
      );
      // Cut to whatever shape the device uses, of which the middle 80% is
      // sure to be seen: so square, with the mark kept inside that.
      await _draw(
        tester,
        Size.square(size),
        const CustomPaint(painter: _Mark(space: 0.085, background: _blue)),
        '$_web/icons/Icon-maskable-${size.toInt()}.png',
      );
    }
  });

  testWidgets('the desktop icons', (tester) async {
    await tester.runAsync(_loadFonts);
    final pngs = <int, Uint8List>{};
    for (final size in [16, 24, 32, 48, 64, 128, 256]) {
      pngs[size] = await _drawn(tester, Size.square(size.toDouble()), shaped);
    }
    _save('windows/runner/resources/app_icon.ico', _icoOf(pngs));
    // Copied into the bundle by linux/CMakeLists.txt and put on the window by
    // linux/runner/my_application.cc.
    _save('linux/runner/resources/app_icon.png', pngs[256]!);
  });

  testWidgets('the feature graphic', (tester) async {
    await tester.runAsync(_loadFonts);
    final screenshot = await _decode(tester, '$_out/1.png');
    // The title and the first two systems of screenshot 1.
    const page = Rect.fromLTWH(0, 170, 1080, 1250);
    await _draw(
      tester,
      const Size(1024, 500),
      DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_deepBlue, _blue],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              left: 64,
              top: 0,
              bottom: 0,
              width: 460,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox.square(
                    dimension: 96,
                    child: CustomPaint(
                      painter: _Mark(
                        space: 0.1,
                        background: _deepBlue,
                        corner: 0.22,
                      ),
                    ),
                  ),
                  SizedBox(height: 28),
                  Text(
                    'Score',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 84,
                      fontWeight: FontWeight.w700,
                      color: _paper,
                      height: 1,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Sheet music for the stage',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 34,
                      color: _paper,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 72,
              top: 42,
              child: Transform.rotate(
                angle: -0.06,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 24,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 360,
                      height: 360 * page.height / page.width,
                      child: CustomPaint(
                        painter: _Crop(screenshot, page),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      '$_images/featureGraphic.png',
    );
  });
}
