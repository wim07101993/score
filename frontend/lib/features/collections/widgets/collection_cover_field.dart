import 'dart:async';

import 'package:behaviour/behaviour.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:score/behaviours/exception_or.dart';
import 'package:score/features/collections/behaviours/delete_collection_cover.dart';
import 'package:score/features/collections/behaviours/pick_cover_image.dart';
import 'package:score/features/collections/behaviours/save_collection_cover.dart';
import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/widgets/collection_cover_image.dart';
import 'package:score/widgets/error_snack_bar.dart';

/// Where whoever may change a collection gives it its cover art, replaces it,
/// or takes it off.
///
/// There is nothing to save afterwards: an image that is picked is uploaded
/// there and then, and taking the cover off takes it off. A cover is written to
/// the server first like everything else about a collection, so without a
/// network it says so and leaves the cover as it was.
class const CollectionCoverField({
  super.key,
  required final Collection collection,
}) extends StatefulWidget {
  @override
  State<CollectionCoverField> createState() => _CollectionCoverFieldState();
}

class _CollectionCoverFieldState() extends State<CollectionCoverField> {
  bool _writing = false;

  Future<void> _choose() async {
    final picking = await GetIt.I<PickCoverImage>()();
    if (picking case Failed(:final reason)) {
      _say('No image could be read: $reason');
      return;
    }
    final picked = picking.valueOrNull;
    if (picked == null || !mounted) return;

    await _write(
      () => GetIt.I<SaveCollectionCover>()(
        SaveCollectionCoverParams(
          collectionId: widget.collection.id,
          image: picked,
        ),
      ),
      failure: 'The cover could not be saved',
    );
  }

  Future<void> _remove() => _write(
    () => GetIt.I<DeleteCollectionCover>()(widget.collection.id),
    failure: 'The cover could not be taken off',
  );

  Future<void> _write(
    FutureOr<ExceptionOr<Collection>> Function() write, {
    required String failure,
  }) async {
    setState(() => _writing = true);
    try {
      (await write()).orThrow();
    } catch (error) {
      _say('$failure: $error');
    } finally {
      if (mounted) setState(() => _writing = false);
    }
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(errorSnackBar(message));
  }

  @override
  Widget build(BuildContext context) {
    final hasCover = widget.collection.hasCover;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: CollectionCoverImage(
            collection: widget.collection,
            width: 96,
            height: 128,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cover', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              const Text(
                'A PNG or JPEG image, shown with the collection to everyone'
                ' who can read it.',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.image_outlined),
                    label: Text(
                      hasCover ? 'Replace the cover' : 'Choose a cover',
                    ),
                    onPressed: _writing ? null : _choose,
                  ),
                  if (hasCover)
                    TextButton.icon(
                      icon: const Icon(Icons.hide_image_outlined),
                      label: const Text('Remove the cover'),
                      onPressed: _writing ? null : _remove,
                    ),
                  if (_writing)
                    const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
