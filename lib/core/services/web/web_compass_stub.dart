/// غير متاح خارج المتصفح.
Future<bool> requestWebCompass() async => false;

/// اتجاه الجهاز بالدرجات من الشمال (لا شيء خارج المتصفح).
Stream<double> webCompassHeading() => const Stream<double>.empty();
