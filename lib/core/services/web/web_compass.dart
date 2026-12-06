// بوصلة المتصفح (نسخة الويب للآيفون): تستعمل حدث deviceorientation عبر دوال JS في web/index.html.
// على أندرويد و iOS الأصليين تُستعمل النسخة الفارغة ولا يُستدعى شيء من هنا.
export 'web_compass_stub.dart' if (dart.library.js_interop) 'web_compass_web.dart';
