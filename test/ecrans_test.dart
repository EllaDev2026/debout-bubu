import 'dart:convert';
import 'dart:io';
import 'package:debout_bubu/ecrans/installer.dart';
import 'package:debout_bubu/logique/mise_a_jour.dart';
import 'package:debout_bubu/version.dart';
import 'package:flutter/foundation.dart';
import 'package:debout_bubu/jeux/catalogue.dart';
import 'package:debout_bubu/logique/magasin.dart';
import 'package:debout_bubu/modeles/modeles.dart';
import 'package:debout_bubu/theme.dart';
import 'package:debout_bubu/widgets/bubu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'commun.dart';

Future<void> passe(WidgetTester t) async { await t.pump(); await t.pump(const Duration(milliseconds: 700)); }
Future<void> va(WidgetTester t, Finder f) async { await t.ensureVisible(f); await t.pump(); await t.tap(f); await passe(t); }
/// Revient en haut de la page : une liste Flutter ne garde pas les éléments trop loin.
Future<void> haut(WidgetTester t) async { await t.drag(find.byType(Scrollable).first, const Offset(0, 4000)); await passe(t); }
Future<void> cherche(WidgetTester t, Finder f) async { await t.scrollUntilVisible(f, 250, scrollable: find.byType(Scrollable).first); await t.pump(); }
/// Tout débordement de texte ou de carte fait échouer le test.
Future<void> visite(WidgetTester t, {DateTime? heure, Size taille = const Size(360, 640), double texte = 1}) async {
  final b = await lance(t, heure: heure, taille: taille, texte: texte);
  final nuit = b.conteneur.read(nuitProvider);
  expect(find.text('Essayer l\'alarme'), findsNothing); expect(find.text('Dentiste'), findsNothing); expect(find.text('Devoir de maths'), findsNothing);
  expect(find.bySemanticsLabel('Bubu dort'), nuit ? findsOneWidget : findsNothing);
  expect(find.byTooltip('Couper la voix de Bubu'), findsNothing); expect(find.byTooltip('Passer à la nuit'), findsNothing); expect(find.byTooltip('Passer au jour'), findsNothing);
  await va(t, nuit ? find.byKey(const ValueKey('ouvre-reveils')) : find.text('Mes réveils')); await passe(t);
  await va(t, find.text('Ajouter un réveil')); await cherche(t, find.text('École')); await va(t, find.text('École')); await cherche(t, find.text('La sonnerie')); await va(t, find.byTooltip('Retour')); await va(t, find.byTooltip('Retour').last); await passe(t);
  // Les jeux de la semaine
  if (nuit) { b.ctl; await va(t, find.text(CatalogueJeux.jeuDuJour(b.conteneur.read(prochainProvider)!.quand).nom)); } else { await va(t, find.text('Mes jeux')); }
  await passe(t); await va(t, find.byKey(const ValueKey('jeu-jour1'))); await passe(t); await va(t, find.byKey(const ValueKey('choix-memory'))); expect(b.etat.jeuxChoisis, {1: 'memory'}); await passe(t); await haut(t); await va(t, find.byTooltip('Semaine d\'après')); await va(t, find.byTooltip('Retour'));
  for (var v = 0; v < 3; v++) { await va(t, find.byKey(const ValueKey('onglet1'))); await va(t, find.text(['Jour', 'Semaine', 'Mois'][v]).first); }
  await cherche(t, find.text('Congés')); await t.drag(find.byType(Scrollable).first, const Offset(0, 3000)); await passe(t);
  await va(t, find.text('Ajouter')); await t.enterText(find.byType(TextField), 'Voyage à Bouaké'); await passe(t); await cherche(t, find.text('Me réveiller pour ça')); await va(t, find.text('Me réveiller pour ça')); await cherche(t, find.byTooltip('Plus, Faire le trajet')); await va(t, find.byTooltip('Plus, Faire le trajet')); await va(t, find.byTooltip('Plus, Faire le trajet')); await va(t, find.text('Enregistrer'));
  expect((b.etat.evenements.last.minutesTrajet, b.etat.reglages.trajet), (60, 60));
  expect(b.etat.evenements.last.categorie, Categorie.voyage); expect(b.etat.reveils.last.evenement, b.etat.evenements.last.id);
  // Bubu se promène dans l'agenda, on peut le toucher
  await haut(t); await va(t, find.text('Semaine')); for (var i = 0; i < 12; i++) { await t.pump(const Duration(seconds: 1)); } expect(find.byType(BubuVoyageur), findsOneWidget);
  await va(t, find.byKey(const ValueKey('onglet2'))); expect(find.text('Dentiste'), findsOneWidget); await haut(t); await va(t, find.byKey(const ValueKey('cree-repas'))); await passe(t); await va(t, find.text('Enregistrer')); expect((b.etat.evenements.last.titre, b.etat.evenements.last.categorie), ('Repas', Categorie.repas)); await passe(t);
  await va(t, find.byKey(const ValueKey('onglet3'))); expect(find.text('Câlin'), findsNothing); expect(find.text('Danser'), findsNothing); expect(find.bySemanticsLabel('Bubu dort'), nuit ? findsOneWidget : findsNothing);
  await va(t, find.byKey(const ValueKey('piece-salon'))); await haut(t); expect(find.text('Il dort'), nuit ? findsOneWidget : findsNothing); await va(t, find.text('Dodo')); await haut(t); if (!nuit) { expect(find.text('Il se repose'), findsOneWidget); expect(find.byWidgetPredicate((w) => w is BubuCouche && w.eveille), findsOneWidget); expect(find.byType(Ronfle), findsNothing); } await va(t, find.text('Goûter'));
  await cherche(t, find.byKey(const ValueKey('cadeau-noeud'))); await va(t, find.byKey(const ValueKey('cadeau-noeud'))); expect(b.etat.progression.accessoire, 'noeud');
  await haut(t); await va(t, find.byTooltip('Réglages')); expect(find.text('Toujours nuit'), findsNothing); await va(t, find.byKey(const ValueKey('ton-ocean'))); expect(b.etat.reglages.ton, Ton.ocean); await cherche(t, find.text('Activer la sauvegarde')); await va(t, find.text('Activer la sauvegarde')); expect(b.coffre.contenu.keys.single, b.etat.reglages.code); await cherche(t, find.text('Repartir de zéro')); await va(t, find.byTooltip('Retour'));
  await va(t, find.byKey(const ValueKey('onglet0')));
  b.ctl.declencher(b.etat.reveils.first); await passe(t); await va(t, find.text('Pas envie')); expect(b.alarme!.sonne, true);
  await t.binding.handlePopRoute(); await passe(t); expect(b.alarme!.sonne, true);
  await va(t, find.text('Jouer pour l\'arrêter')); b.ctl.gagner(); await passe(t); expect(find.text('Bravo, tu es debout !'), findsOneWidget); await va(t, find.text('Commencer ma journée')); expect(b.alarme, null);
  await range(t, b);
}
void main() {
  setUpAll(prepare);
  testWidgets('visite complète, petit téléphone, jour', (t) => visite(t));
  testWidgets('visite complète, nuit, grand téléphone', (t) => visite(t, heure: DateTime(2026, 12, 29, 21), taille: const Size(412, 915)));
  testWidgets('visite complète, texte agrandi', (t) => visite(t, texte: 1.3));
  testWidgets('bienvenue enregistre le prénom', (t) async { final b = await lance(t, accueil: false); await t.enterText(find.byType(TextField), 'Awa'); await va(t, find.text('Commencer')); expect(b.etat.reglages.prenom, 'Awa'); expect(find.text('Bonjour Awa'), findsOneWidget); await range(t, b); });
  testWidgets('une nouvelle version en ligne se voit, et peut attendre', (t) async {
    for (final (v, n) in [(null, 0), (versionApp, 0), (versionApp + 1, 1)]) {
      final b = await lance(t); b.enLigne = v; b.heure = b.heure.add(const Duration(minutes: 6));
      await b.conteneur.read(miseAJourProvider.notifier).verifie(); await passe(t); expect(find.text('Mettre à jour'), findsNWidgets(n));
      if (n == 1) { await va(t, find.byTooltip('Plus tard')); expect(find.text('Mettre à jour'), findsNothing); }
      await range(t, b);
    }
  });
  test('le numéro de version est le même partout', () {
    final j = jsonDecode(File('web/derniere-version.json').readAsStringSync()); expect(j['site'], lessThanOrEqualTo(versionApp)); expect(j['version'], lessThanOrEqualTo(versionApp));
    expect(File('pubspec.yaml').readAsStringSync(), contains(RegExp('^version: [0-9.]+\\+$versionApp\$', multiLine: true)));
  });
  testWidgets('le guide d\'installation suit le téléphone', (t) async {
    aInstaller = true;
    for (final (p, n, oui, non) in [(TargetPlatform.iOS, 'iPhone', 'Sur iPhone', 'Sur Android'), (TargetPlatform.android, 'Android', 'Sur Android', 'Sur iPhone')]) {
      debugDefaultTargetPlatformOverride = p;
      final b = await lance(t, accueil: false); await va(t, find.text('Installer sur mon $n')); expect(find.text(oui), findsOneWidget); expect(find.text(non), findsNothing); await range(t, b);
    }
    debugDefaultTargetPlatformOverride = null; aInstaller = false;
  });
  testWidgets('les cartes d\'événement prennent la couleur choisie', (t) async {
    for (final ton in Ton.values) { for (final k in Categorie.values) { final h = HSLColor.fromColor(ton.nuance(k.index)).hue - HSLColor.fromColor(ton.vif).hue; expect(h.abs() < 14, true, reason: '$ton $k'); } }
  });
  testWidgets('à midi Bubu mange dans son salon', (t) async { final b = await lance(t, heure: DateTime(2026, 12, 29, 12, 30)); await va(t, find.byKey(const ValueKey('onglet3'))); expect(find.text('Il mange'), findsOneWidget); expect(t.widget<Bubu>(find.byWidgetPredicate((w) => w is Bubu)).humeur, Humeur.mange); await range(t, b); });
  testWidgets('le mode nuit suit l\'heure', (t) async { for (final (h, n) in [(0, true), (2, true), (3, false), (12, false), (17, false), (18, true)]) { final b = Banc(DateTime(2026, 12, 29, h)); expect(b.conteneur.read(nuitProvider), n); b.conteneur.dispose(); } });
}
