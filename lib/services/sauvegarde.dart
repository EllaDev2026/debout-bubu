// La sauvegarde en ligne. L'app marche sans elle : elle sert seulement à retrouver ses données ailleurs.
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../logique/magasin.dart';

/// L'adresse du site, utilisée par l'app Android. Sur le web, l'app parle à son propre site.
const adresseSite = String.fromEnvironment('SITE', defaultValue: 'https://debout-bubu.vercel.app');

/// Un code comme BUBU-7KQM-X2RT-9HFD-LW4P : 80 bits de hasard, sans lettres qui se confondent.
String nouveauCode([Random? h]) {
  const a = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; final r = h ?? Random.secure();
  return ['BUBU', for (var i = 0; i < 4; i++) [for (var j = 0; j < 4; j++) a[r.nextInt(a.length)]].join()].join('-');
}
/// Accepte un code tapé en minuscules, avec des espaces ou sans tirets. null s'il n'est pas bon.
String? codePropre(String t) {
  final s = t.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
  if (!RegExp(r'^BUBU[A-HJ-NP-Z2-9]{16}$').hasMatch(s)) return null;
  return [for (var i = 0; i < 20; i += 4) s.substring(i, i + 4)].join('-');
}

class ErreurSauvegarde implements Exception { final String message; const ErreurSauvegarde(this.message); }

abstract class Coffre {
  Future<void> ranger(String code, Map<String, dynamic> donnees);
  Future<Map<String, dynamic>?> relire(String code); // null : aucune sauvegarde pour ce code
  Future<void> effacer(String code);
}
class CoffreEnLigne implements Coffre {
  final _url = kIsWeb ? Uri.base.resolve('/api/sauvegarde') : Uri.parse('$adresseSite/api/sauvegarde');
  Future<http.Response> _appelle(String methode, String code, [String? corps]) async {
    final q = http.Request(methode, _url)..headers['Authorization'] = 'Bearer $code';
    if (corps != null) q..headers['Content-Type'] = 'application/json'..body = corps;
    try {
      final r = await http.Response.fromStream(await q.send().timeout(const Duration(seconds: 20)));
      if (r.statusCode >= 500) throw const ErreurSauvegarde('Le serveur ne répond pas bien. Réessaie plus tard.');
      return r;
    } on ErreurSauvegarde { rethrow; } catch (_) { throw const ErreurSauvegarde('Pas de connexion Internet. Tes données restent sur ce téléphone.'); }
  }
  @override
  Future<void> ranger(String code, Map<String, dynamic> d) async { final r = await _appelle('PUT', code, jsonEncode(d)); if (r.statusCode != 200) throw const ErreurSauvegarde('La sauvegarde a été refusée.'); }
  @override
  Future<Map<String, dynamic>?> relire(String code) async {
    final r = await _appelle('GET', code);
    if (r.statusCode == 404) return null;
    try { if (r.statusCode == 200) return (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['donnees'] as Map<String, dynamic>; } catch (_) {}
    throw const ErreurSauvegarde('Cette sauvegarde est illisible.');
  }
  @override
  Future<void> effacer(String code) async { final r = await _appelle('DELETE', code); if (r.statusCode != 204) throw const ErreurSauvegarde('Impossible d\'effacer la sauvegarde.'); }
}
final coffreProvider = Provider<Coffre>((ref) => CoffreEnLigne());

enum Envoi { rien, enCours, fait, rate }

/// Envoie les données quelques secondes après chaque changement, si la personne a activé la sauvegarde.
class Sauvegarde extends Notifier<Envoi> {
  Timer? _t; int _tour = 0;
  @override
  Envoi build() {
    ref.onDispose(() => _t?.cancel());
    ref.listen(magasinProvider, (_, e) { if (e.reglages.code != null) _bientot(const Duration(seconds: 4)); });
    if (ref.read(magasinProvider).reglages.code != null) _bientot(const Duration(seconds: 4));
    return Envoi.rien;
  }
  void _bientot(Duration d) { _t?.cancel(); _t = Timer(d, envoie); }
  Future<void> envoie() async {
    final e = ref.read(magasinProvider), code = e.reglages.code, n = ++_tour;
    if (code == null) return;
    _t?.cancel(); state = Envoi.enCours;
    Envoi fin;
    try { await ref.read(coffreProvider).ranger(code, e.pourSauvegarde()); fin = Envoi.fait; } catch (_) { fin = Envoi.rate; }
    if (!ref.mounted || n != _tour) return;
    state = fin;
    if (fin == Envoi.rate) _bientot(const Duration(minutes: 2)); // on réessaie quand Internet revient
  }
  void activer() { final m = ref.read(magasinProvider.notifier), r = ref.read(magasinProvider).reglages; if (r.code == null) m.regler(r.copie(code: nouveauCode())); envoie(); }
  /// Remplace les données de ce téléphone par celles du code.
  Future<void> retrouver(String code) async {
    final d = await ref.read(coffreProvider).relire(code);
    if (d == null) throw const ErreurSauvegarde('Aucune sauvegarde pour ce code. Vérifie les lettres.');
    if (!ref.read(magasinProvider.notifier).remplacer(d, code)) throw const ErreurSauvegarde('Cette sauvegarde est illisible.');
  }
  /// Efface la copie en ligne et oublie le code. Rien ne change sur le téléphone.
  Future<void> arreter() async {
    final r = ref.read(magasinProvider).reglages; if (r.code == null) return;
    _t?.cancel(); _tour++;
    await ref.read(coffreProvider).effacer(r.code!);
    ref.read(magasinProvider.notifier).regler(ref.read(magasinProvider).reglages.copie(sansCode: true)); state = Envoi.rien;
  }
}
final sauvegardeProvider = NotifierProvider<Sauvegarde, Envoi>(Sauvegarde.new);
