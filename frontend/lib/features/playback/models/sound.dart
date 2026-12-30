/// The sounds of one instrument as the server has them.
class const Sound({
  /// The instrument, as `InstrumentSound` calls it.
  required final String name,

  /// What changes when the recordings do.
  required final String digest,

  /// In bytes.
  required final int size,

  /// How the file is put together.
  required final int format,
}) {
  /// The only way a file can be put together that this version can play.
  static const playableFormat = 1;
}

/// The sounds of one instrument that are on this device.
class const KeptSound({
  required final String name,
  required final String digest,
  required final int size,
});

/// Whose recordings an instrument is made from.
class const SoundCredit({
  required final String title,
  required final List<String> makers,
  required final String source,
  required final String licence,
  required final String licenceText,
  required final String changes,
}) {
  factory fromJson(Map<String, Object?> json) => SoundCredit(
    title: json['title']! as String,
    makers: (json['makers']! as List).cast<String>(),
    source: json['source']! as String,
    licence: json['licence']! as String,
    licenceText: json['licenceText']! as String,
    changes: json['changes']! as String,
  );
}
