import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

/// Turns Ogg Vorbis into samples, the same in every browser.
class VorbisDecoder._(final _StbVorbis _stbVorbis) {
  static Future<VorbisDecoder> load() async {
    final asset = ui_web.assetManager.getAssetUrl(
      'packages/stb_vorbis/assets/stb-vorbis.js',
    );
    // Not next to the page, whose address is a place in the app.
    final url = web.URL(asset, web.document.baseURI).href;
    final module = _Module(await importModule(url.toJS).toDart);
    await module.stbVorbis.ready.toDart;
    return VorbisDecoder._(module.stbVorbis);
  }

  /// The first channel of [ogg], at the rate it was recorded at.
  Float32List decode(Uint8List ogg) =>
      _stbVorbis.decode(ogg.toJS).channels.toDart.first.toDart;
}

extension type _Module(JSObject _) implements JSObject {
  @JS('StbVorbis')
  external _StbVorbis get stbVorbis;
}

extension type _StbVorbis(JSObject _) implements JSObject {
  external JSPromise<JSAny?> get ready;

  external _DecodedAudio decode(JSUint8Array ogg);
}

extension type _DecodedAudio(JSObject _) implements JSObject {
  external JSArray<JSFloat32Array> get channels;
}
