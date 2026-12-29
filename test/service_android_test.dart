// Sur Android, l'app ne doit jamais sonner avant le téléphone : voir ServiceAlarmeAndroid.
import 'package:debout_bubu/services/service_alarme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('l\'app laisse le téléphone sonner, et prend le relais après 5 secondes de silence', (t) async {
    int? sonne; var n = 0, m = DateTime(2027, 1, 5, 6, 59, 58);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(canalAlarme, (a) async => a.method == 'enCours' ? sonne : null);
    Future<void> seconde() async { m = m.add(const Duration(seconds: 1)); await t.pump(const Duration(seconds: 1)); }
    final s = ServiceAlarmeAndroid(() => m), sept = DateTime(2027, 1, 5, 7);
    s.programmer(sept, () => n++);
    for (var i = 0; i < 5; i++) { await seconde(); }
    expect(n, 0); // il est 7 h 00 min 03, le téléphone n'a pas encore sonné
    sonne = 1; await seconde(); expect(n, 1);
    await seconde(); expect(n, 1);
    sonne = null; m = DateTime(2027, 1, 5, 6, 59, 59); s.programmer(sept, () => n++);
    for (var i = 0; i < 7; i++) { await seconde(); }
    expect(n, 2);
  });
}
