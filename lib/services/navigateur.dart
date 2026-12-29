// Ce qui n'existe que dans un navigateur. Sur Android et dans les tests, ces fonctions ne font rien.
export 'navigateur_absent.dart' if (dart.library.js_interop) 'navigateur_web.dart';
