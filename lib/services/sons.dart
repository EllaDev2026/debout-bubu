// Sons et voix de Bubu. Une panne de son ne doit jamais bloquer l'app.
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../modeles/modeles.dart';
import 'navigateur.dart';
import 'service_alarme.dart';

abstract class Sons {
  Future<void> alarme(String sonnerie, double volume);
  Future<void> volume(double v);
  Future<void> arreterAlarme();
  Future<void> effet(String nom);
  Future<void> ecouter(String sonnerie);
  Future<void> dire(String phrase, {String? voix});
  /// Les voix françaises du téléphone, la plus douce d'abord.
  Future<List<String>> voix();
  Future<void> silence();
}

/// Les voix féminines douces passent en premier, les voix graves ou robotiques sont écartées.
List<String> trieVoix(Iterable<(String nom, String langue)> toutes) {
  const douces = ['audrey', 'aurélie', 'aurelie', 'amélie', 'amelie', 'denise', 'vivienne', 'google français', 'marie', 'fr-fr-x-vlf', 'fr-fr-x-frc', 'fr-fr-x-fra', 'hortense', 'julie', 'virginie', 'flo', 'shelley', 'sandy'];
  const dures = ['thomas', 'jacques', 'eddy', 'reed', 'rocko', 'grandpa', 'grandma', 'nicolas', 'daniel', 'paul', 'claude', 'henri'];
  int rang(String n) { final i = douces.indexWhere(n.toLowerCase().contains); return i < 0 ? douces.length : i; }
  final l = {for (final v in toutes) if (v.$2.toLowerCase().startsWith('fr') && !dures.any(v.$1.toLowerCase().contains)) v.$1}.toList();
  return l..sort((a, b) => rang(a) != rang(b) ? rang(a) - rang(b) : a.compareTo(b));
}

class SonsReels implements Sons {
  final _alarme = AudioPlayer(), _effet = AudioPlayer(), _tts = FlutterTts();
  final _langues = <String, String>{};
  bool _pret = false, _sonne = false, _web = false;
  double _volume = .8;
  int _jeton = 0;
  String? _voix;
  Future<void> _essaie(Future<void> Function() f) async { try { await f(); } catch (e) { debugPrint('Son indisponible : $e'); } }
  @override
  Future<void> alarme(String s, double v) => _essaie(() async { _volume = v; _sonne = true; if (surAndroid) { await canalAlarme.invokeMethod('sonner', {'son': fichierSon(s), 'volume': v}); return; } _web = sonnerWeb(Sonnerie.de(s).fichier, v); if (_web) return; await _alarme.setReleaseMode(ReleaseMode.loop); await _alarme.play(AssetSource(Sonnerie.de(s).fichier), volume: v); });
  @override
  Future<void> volume(double v) => _essaie(() async { _volume = v; await _regle(v); });
  /// Sur Android, c'est le service du téléphone qui sonne : fermer l'app ne le coupe pas.
  Future<void> _regle(double v) async { if (surAndroid) { await canalAlarme.invokeMethod('volume', v); } else if (_web) { volumeWeb(v); } else { await _alarme.setVolume(v); } }
  @override
  Future<void> arreterAlarme() => _essaie(() async { _sonne = false; if (surAndroid) { await canalAlarme.invokeMethod('arreter'); return; } if (_web) { _web = false; arreterWeb(); } await _alarme.stop(); });
  @override
  Future<void> effet(String n) => _petit('sons/$n.wav', .6);
  @override
  Future<void> ecouter(String s) => _petit(Sonnerie.de(s).fichier, .7);
  /// Dans un navigateur, tout passe par web/bubu.js : sinon l'iPhone en mode silencieux coupe le son.
  Future<void> _petit(String f, double v) => _essaie(() async { if (kIsWeb) { effetWeb(f, v); } else { await _effet.play(AssetSource(f), volume: v); } });
  /// Le navigateur donne sa liste de voix en retard : on la redemande pendant 4 secondes.
  @override
  Future<List<String>> voix() async {
    var l = await _lire();
    for (var i = 0; l.isEmpty && i < 10; i++) { await Future.delayed(const Duration(milliseconds: 400)); l = await _lire(); }
    return l;
  }
  Future<List<String>> _lire() async {
    try {
      final l = ((await _tts.getVoices) as List?) ?? const [];
      _langues.addAll({for (final v in l) '${v['name']}': '${v['locale']}'});
    } catch (e) { debugPrint('Voix indisponibles : $e'); }
    return trieVoix(_langues.entries.map((e) => (e.key, e.value)));
  }
  @override
  Future<void> dire(String p, {String? voix}) => _essaie(() async {
    final j = ++_jeton;
    if (!_pret) { await _tts.setLanguage('fr-FR'); await _tts.setPitch(1.08); await _tts.setSpeechRate(kIsWeb ? .86 : .42); await _tts.awaitSpeakCompletion(true); if (kIsWeb) _tts.setStartHandler(() { if (_sonne) _regle(_volume * .4); }); _pret = true; }
    // Le navigateur donne parfois sa liste de voix en retard : on la redemande tant qu'on n'a rien.
    final l = _langues.isEmpty || _voix == null ? await _lire() : trieVoix(_langues.entries.map((e) => (e.key, e.value)));
    final v = l.contains(voix) ? voix : l.firstOrNull;
    if (v != null && v != _voix) { await _tts.setVoice({'name': v, 'locale': _langues[v]!}); _voix = v; }
    await _tts.stop();
    // On écrit Bubu, mais on dit « Boubou ».
    // La sonnerie baisse pendant que Bubu parle, pour qu'on l'entende bien.
    // Dans un navigateur, on attend que la voix parte vraiment : l'iPhone peut la bloquer.
    if (_sonne && !kIsWeb) await _regle(_volume * .25);
    try { await _tts.speak(p.replaceAll('Bubu', 'Boubou')).timeout(const Duration(seconds: 9), onTimeout: () => null); } finally { if (_sonne && j == _jeton) await _regle(_volume); }
  });
  @override
  Future<void> silence() => _essaie(() async { _jeton++; await _tts.stop(); if (_sonne) await _regle(_volume); });
}

class SonsMuets implements Sons {
  final journal = <String>[], paroles = <String>[];
  @override Future<void> alarme(String s, double v) async => journal.add('alarme');
  @override Future<void> volume(double v) async => journal.add('volume $v');
  @override Future<void> arreterAlarme() async => journal.add('arret');
  @override Future<void> effet(String n) async {}
  @override Future<void> ecouter(String s) async {}
  @override Future<void> dire(String p, {String? voix}) async => paroles.add(p);
  @override Future<List<String>> voix() async => const ['Amélie', 'Google français'];
  @override Future<void> silence() async {}
}
