import 'dart:async';
import 'dart:js_interop';

@JS('durarCompass.request')
external JSPromise<JSBoolean> _request();

@JS('durarCompass.start')
external void _start(JSFunction onHeading);

@JS('durarCompass.stop')
external void _stop();

/// يطلب إذن الحسّاسات (مطلوب في سفاري الآيفون بعد ضغطة من المستخدم).
Future<bool> requestWebCompass() async {
  try {
    return (await _request().toDart).toDart;
  } catch (_) {
    return false;
  }
}

/// اتجاه الجهاز بالدرجات من الشمال (0..360).
Stream<double> webCompassHeading() {
  late final StreamController<double> c;
  c = StreamController<double>(
    onListen: () {
      try {
        _start(((JSNumber h) => c.add(h.toDartDouble)).toJS);
      } catch (e) {
        c.addError(e);
      }
    },
    onCancel: () {
      try {
        _stop();
      } catch (_) {}
    },
  );
  return c.stream;
}
