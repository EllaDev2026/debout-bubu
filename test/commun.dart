import 'dart:convert';
import 'dart:io';
import 'package:debout_bubu/donnees/depot.dart';
import 'package:debout_bubu/logique/alarme.dart';
import 'package:debout_bubu/logique/magasin.dart';
import 'package:debout_bubu/logique/mise_a_jour.dart';
import 'package:debout_bubu/main.dart';
import 'package:debout_bubu/services/service_alarme.dart';
import 'package:debout_bubu/services/sauvegarde.dart';
import 'package:debout_bubu/services/sons.dart';
import 'package:debout_bubu/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Un faux service : le test décide quand ça sonne.
class FauxService extends ServiceAlarme {
  DateTime? quand; void Function()? sonner; List<Prevu> liste = []; int? sonneDeja;
  @override void prevoir(List<Prevu> l) => liste = l;
  @override Future<int?> enCours() async => sonneDeja;
  @override void programmer(DateTime? q, void Function() s) { quand = q; sonner = s; }
  @override void annuler() {}
}
class FauxCoffre implements Coffre {
  final contenu = <String, Map<String, dynamic>>{}; bool panne = false; int envois = 0;
  void _verifie() { if (panne) throw const ErreurSauvegarde('panne'); }
  @override Future<void> ranger(String c, Map<String, dynamic> d) async { _verifie(); envois++; contenu[c] = jsonDecode(jsonEncode(d)); }
  @override Future<Map<String, dynamic>?> relire(String c) async { _verifie(); return contenu[c]; }
  @override Future<void> effacer(String c) async { _verifie(); contenu.remove(c); }
}
class Banc {
  DateTime heure; final sons = SonsMuets(); final service = FauxService(); final depot = DepotMemoire(); final coffre = FauxCoffre(); int? enLigne;
  Banc(this.heure);
  late final conteneur = ProviderContainer(overrides: [depotProvider.overrideWithValue(depot), horlogeProvider.overrideWithValue(() => heure), sonsProvider.overrideWithValue(sons), coffreProvider.overrideWithValue(coffre), derniereVersionProvider.overrideWithValue(() async => enLigne), serviceAlarmeProvider.overrideWithValue(service)]);
  Etat get etat => conteneur.read(magasinProvider);
  Magasin get mag => conteneur.read(magasinProvider.notifier);
  AlarmeEnCours? get alarme => conteneur.read(alarmeProvider);
  ControleAlarme get ctl => conteneur.read(alarmeProvider.notifier);
}
Future<void> prepare() async {
  TestWidgetsFlutterBinding.ensureInitialized(); policeEnLigne = false; await initializeDateFormatting('fr');
  final d = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  final f = FontLoader('Roboto');
  for (final n in ['Regular', 'Medium', 'Bold', 'Black']) { f.addFont(File('$d/Roboto-$n.ttf').readAsBytes().then((b) => ByteData.view(b.buffer))); }
  await f.load();
}
Future<Banc> lance(WidgetTester t, {DateTime? heure, Size taille = const Size(360, 640), bool accueil = true, double texte = 1}) async {
  t.view.physicalSize = taille; t.view.devicePixelRatio = 1; t.platformDispatcher.textScaleFactorTestValue = texte;
  addTearDown(t.view.reset); addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final b = Banc(heure ?? DateTime(2026, 12, 29, 10));
  if (accueil) b.mag.finirBienvenue('Ella');
  await t.pumpWidget(UncontrolledProviderScope(container: b.conteneur, child: const DeboutBubu()));
  await t.pump(const Duration(seconds: 1));
  return b;
}
Future<void> range(WidgetTester t, Banc b) async { await t.pumpWidget(const SizedBox()); b.conteneur.dispose(); await t.pump(const Duration(seconds: 6)); }
