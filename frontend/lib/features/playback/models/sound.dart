/// The sounds of one instrument as the server has them.
class const Sound({
  /// The instrument, as `InstrumentSound` calls it.
  required final String name,

  /// What changes when the recordings do.
  required final String digest,

  /// In bytes.
  required final int size,
});

/// The sounds of one instrument that are on this device.
class const KeptSound({
  required final String name,
  required final String digest,
  required final int size,
});
