import 'dart:math' as math;
import 'dart:typed_data';

import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/behaviours/exception_or.dart';
import 'package:score/features/collections/behaviours/get_collection_cover.dart';
import 'package:score/features/collections/models/collection.dart';

/// The cover art of a collection, filling the box it is given, or a quiet
/// stand-in for a collection without one — or whose cover is not on this
/// device and cannot be fetched now.
///
/// The image is read again whenever the collection changed, since that is
/// when its cover may have; what is on screen stays there while it is read.
class const CollectionCoverImage({
  super.key,
  required final Collection collection,
  required final double width,
  required final double height,
}) extends StatefulWidget {
  @override
  State<CollectionCoverImage> createState() => _CollectionCoverImageState();
}

class _CollectionCoverImageState() extends State<CollectionCoverImage> {
  Future<Uint8List?>? _image;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(CollectionCoverImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collection.hasCover != widget.collection.hasCover ||
        oldWidget.collection.lastChangedAt != widget.collection.lastChangedAt) {
      _read();
    }
  }

  void _read() {
    _image = !widget.collection.hasCover
        ? null
        : Future(
            () async => (await GetIt.I<GetCollectionCover>()(
              widget.collection,
            )).valueOrNull,
          );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.collections_bookmark_outlined,
          color: colors.outline,
          size: widget.height / 3,
        ),
      ),
    );

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: FutureBuilder(
        future: _image,
        // A builder keeps what the last future came to while it waits for
        // the next, which is what keeps a replaced cover on screen until the
        // new one is read — but a cover that was taken off is gone now.
        builder: (context, snapshot) => switch (widget.collection.hasCover
            ? snapshot.data
            : null) {
          final image? => Image.memory(
            image,
            fit: BoxFit.cover,
            // Decoded at about the size it is drawn at rather than at the
            // size a phone took it at: a list of collections is a list of
            // thumbnails. Twice the longer side, since the image is cut to the
            // box and which of its sides ends up filling it is not known
            // before it is decoded.
            cacheWidth:
                (2 *
                        math.max(widget.width, widget.height) *
                        MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) => placeholder,
          ),
          null => placeholder,
        },
      ),
    );
  }
}
