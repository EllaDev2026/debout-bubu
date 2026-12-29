// Le contrat de l'alarme (diagramme de composants n° 6), et ses deux versions.
// Partout : l'app sonne quand elle est ouverte. Sur Android : le téléphone la réveille même si elle est fermée.
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../modeles/modeles.dart';

/// Une chose à faire plus tard : sonner, ou montrer un rappel.
class Prevu {
  final DateTime quand; final int id; final bool rappel; final String son, titre, texte;
  const Prevu({required this.quand, required this.id, this.rappel = false, this.son = '', required this.titre, required this.texte});
  Map<String, dynamic> toJson() => {'quand': quand.millisecondsSinceEpoch, 'id': id, 'rappel': rappel, 'son': son, 'titre': titre, 'texte': texte};
}

abstract class ServiceAlarme {
  void programmer(DateTime? quand, void Function() sonner);
  void annuler();
  /// Tout ce qui est prévu dans les prochains jours. Utile seulement si le système peut réveiller l'app.
  void prevoir(List<Prevu> liste) {}
  /// L'identifiant du réveil qui sonne déjà, si le système a réveillé l'app.
  Future<int?> enCours() async => null;
  /// Demande au téléphone le droit de s'afficher à l'heure du réveil.
  void autorisations() {}
}

class ServiceAlarmeDansApp extends ServiceAlarme {
  final DateTime Function() horloge;
  ServiceAlarmeDansApp(this.horloge);
  Timer? _t;
  @override
  void programmer(DateTime? quand, void Function() sonner) {
    annuler();
    if (quand == null) return;
    // On compare à l'horloge chaque seconde : une longue attente serait fausse après une mise en veille.
    _t = Timer.periodic(const Duration(seconds: 1), (_) { if (!horloge().isBefore(quand)) { annuler(); sonner(); } });
  }
  @override
  void annuler() { _t?.cancel(); _t = null; }
}

/// Le pont vers le code Kotlin (android/app/src/main/kotlin/.../Alarme.kt).
const canalAlarme = MethodChannel('debout_bubu/alarme');
bool get surAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

class ServiceAlarmeAndroid extends ServiceAlarmeDansApp {
  ServiceAlarmeAndroid(super.horloge);
  static const secours = Duration(seconds: 5);
  /// C'est le téléphone qui sonne, jamais l'app en premier : en arrière-plan, Android interdit à l'app
  /// de lancer le son, et reprogrammer trop tôt annulerait l'alarme du téléphone. L'app attend donc
  /// qu'il sonne pour montrer l'écran, et ne prend le relais qu'après 5 secondes de silence.
  @override
  void programmer(DateTime? quand, void Function() sonner) {
    annuler();
    if (quand == null) return;
    var demande = false;
    late final Timer t;
    t = _t = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (demande || horloge().isBefore(quand)) return;
      demande = true;
      final id = await enCours();
      demande = false;
      if (!t.isActive || (id == null && horloge().isBefore(quand.add(secours)))) return;
      annuler(); sonner();
    });
  }
  @override
  void prevoir(List<Prevu> l) => canalAlarme.invokeMethod('prevoir', [for (final p in l) p.toJson()]).catchError((Object e) { debugPrint('Alarme Android : $e'); });
  @override
  void autorisations() => canalAlarme.invokeMethod('autorisations').catchError((Object e) { debugPrint('Autorisations : $e'); });
  @override
  Future<int?> enCours() async { try { return await canalAlarme.invokeMethod<int>('enCours'); } catch (_) { return null; } }
}
String fichierSon(String sonnerie) => 'flutter_assets/assets/${Sonnerie.de(sonnerie).fichier}';
