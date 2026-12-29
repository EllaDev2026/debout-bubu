// Prévient quand une version plus récente est en ligne.
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../services/navigateur.dart';
import '../services/sauvegarde.dart';
import '../services/service_alarme.dart';
import '../version.dart';
import 'magasin.dart';

const lienAndroid = 'https://github.com/EllaDev2026/debout-bubu/releases/download/apk/debout-bubu.apk';

/// Le numéro de la dernière version en ligne. Sans Internet : null, et on n'affiche rien.
final derniereVersionProvider = Provider<Future<int?> Function()>((ref) => () async {
  try {
    final u = (kIsWeb ? Uri.base : Uri.parse(adresseSite)).resolve('/derniere-version.json');
    final r = await http.get(u).timeout(const Duration(seconds: 10));
    return r.statusCode == 200 ? (jsonDecode(r.body) as Map)[kIsWeb ? 'site' : 'version'] as int : null;
  } catch (_) { return null; }
});

class MiseAJour extends Notifier<bool> {
  DateTime? _vu;
  @override
  bool build() { Future(verifie); return false; }
  /// Au démarrage puis à chaque retour dans l'app, au plus une fois toutes les 5 minutes.
  Future<void> verifie() async {
    if (!ref.mounted || state) return;
    final m = ref.read(horlogeProvider)();
    if (_vu != null && m.difference(_vu!).inMinutes.abs() < 5) return;
    _vu = m;
    final v = await ref.read(derniereVersionProvider)();
    if (ref.mounted && v != null && v > versionApp) state = true;
  }
  void plusTard() => state = false;
  void installer() => surAndroid ? canalAlarme.invokeMethod('ouvrir', lienAndroid) : recharger();
}
final miseAJourProvider = NotifierProvider<MiseAJour, bool>(MiseAJour.new);
