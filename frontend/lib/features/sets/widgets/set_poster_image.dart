import 'dart:typed_data';

import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/behaviours/exception_or.dart';
import 'package:score/features/sets/behaviours/get_set_poster.dart';
import 'package:score/features/sets/models.dart';

/// The poster of a set, filling the space it is given.
///
/// It is drawn from the picture this device kept, which is asked after again
/// first only when the set changed since: a sync keeps every poster on the
/// device, so at a gig this is the picture that was already here. Until there
/// is a picture — or when there is none to be had, offline — it is a plain
/// sheet the shape of the space, so that nothing around it moves when the
/// picture comes in.
///
/// The picture is decoded no larger than it is drawn. A poster may be thousands
/// of pixels on a side, and a list of them on a phone would otherwise hold every
/// one of those pixels in memory to show a thumbnail.
class const SetPosterImage({
  super.key,
  required final ScoreSet set,
  final BoxFit fit = BoxFit.cover,
}) extends StatefulWidget {
  @override
  State<SetPosterImage> createState() => _SetPosterImageState();
}

class _SetPosterImageState() extends State<SetPosterImage> {
  Uint8List? _picture;

  /// The set as it was when the picture was last asked for: a set that
  /// changed may have another poster, or none.
  ({String id, bool hasPoster, DateTime lastChangedAt})? _readFor;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(SetPosterImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final set = widget.set;
    if (_readFor !=
        (
          id: set.id,
          hasPoster: set.hasPoster,
          lastChangedAt: set.lastChangedAt,
        )) {
      _read();
    }
  }

  Future<void> _read() async {
    final set = widget.set;
    final readFor = (
      id: set.id,
      hasPoster: set.hasPoster,
      lastChangedAt: set.lastChangedAt,
    );
    _readFor = readFor;
    if (!set.hasPoster) {
      if (_picture != null) setState(() => _picture = null);
      return;
    }

    final picture = (await GetIt.I<GetSetPoster>()(set)).valueOrNull;
    // The set may have changed while this was being read, and what it says
    // now is what to show.
    if (!mounted || _readFor != readFor) return;
    setState(() => _picture = picture);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final picture = _picture;
    final sheet = ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(Icons.image_outlined, color: theme.colorScheme.outline),
      ),
    );
    if (picture == null) {
      return sheet;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final pixelRatio = MediaQuery.devicePixelRatioOf(context);
        final width = constraints.hasBoundedWidth ? constraints.maxWidth : null;
        final height = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : null;
        // Decoded to one side of the space and left to keep its shape: to
        // the side it fills exactly. Covering the space, a picture that is
        // wider than the space is cut at the sides and fills its height;
        // fitting inside it, the same picture fills its width. The set does
        // not say the shape of its poster, and the picture is only measured
        // by decoding it, so it is taken to be the shape posters usually are.
        final wider =
            width != null &&
            height != null &&
            posterAspectRatio > width / height;
        final toHeight =
            height != null && wider == (widget.fit == BoxFit.cover);
        return Image.memory(
          picture,
          fit: widget.fit,
          width: width,
          height: height,
          cacheWidth: !toHeight && width != null
              ? (width * pixelRatio).ceil()
              : null,
          cacheHeight: toHeight ? (height * pixelRatio).ceil() : null,
          gaplessPlayback: true,
          semanticLabel: 'Poster of ${widget.set.displayTitle}',
          errorBuilder: (context, error, stackTrace) => sheet,
        );
      },
    );
  }
}

/// Shows the poster of [set] on the whole screen, to be looked at closely or
/// held up to somebody: zoomed with a pinch, and closed again from the corner.
Future<void> showSetPoster(BuildContext context, ScoreSet set) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 8,
              // The whole screen, rather than a frame the shape of a poster:
              // the picture keeps its own shape inside it, whatever that is.
              child: SetPosterImage(set: set, fit: BoxFit.contain),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: SafeArea(
              child: IconButton.filledTonal(
                tooltip: 'Close',
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
