import 'package:debout_bubu/jeux/labyrinthe.dart';
import 'package:debout_bubu/jeux/suite.dart';
import 'package:debout_bubu/logique/alarme.dart';
import 'package:debout_bubu/modeles/modeles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'commun.dart';

Future<Banc> joue(WidgetTester t, String jeu) async { final b = await lance(t, taille: const Size(360, 760)); b.ctl.declencher(Reveil(id: 1, choixJeu: jeu)); await t.pump(); await t.ensureVisible(find.text('Jouer pour l\'arrêter')); await t.tap(find.text('Jouer pour l\'arrêter')); await t.pump(); await t.pump(const Duration(milliseconds: 50)); return b; }
Future<void> touche(WidgetTester t, Finder f) async { await t.ensureVisible(f); await t.tap(f); await t.pump(); }
Future<void> gagne(WidgetTester t, Banc b) async { await t.pump(const Duration(milliseconds: 700)); expect(b.alarme!.phase, Phase.bravo); expect(b.sons.journal.last, 'arret'); await range(t, b); }
Finder k(String s) => find.byKey(ValueKey(s));
void main() {
  setUpAll(prepare);
  testWidgets('Memory', (t) async {
    final b = await joue(t, 'memory'); final m = <String, List<int>>{};
    for (var i = 0; i < 16; i++) { final im = t.widget<Image>(find.descendant(of: k('carte$i'), matching: find.byType(Image))); m.putIfAbsent((im.image as AssetImage).assetName, () => []).add(i); }
    await t.pump(const Duration(milliseconds: 2500)); final p = m.values.toList();
    await touche(t, k('carte${p[0][0]}')); await touche(t, k('carte${p[1][0]}')); await t.pump(const Duration(seconds: 1)); expect(b.alarme!.phase, Phase.jeu);
    for (final x in p) { await touche(t, k('carte${x[0]}')); await touche(t, k('carte${x[1]}')); }
    await gagne(t, b);
  });
  testWidgets('Intrus', (t) async { final b = await joue(t, 'intrus'); await touche(t, k(find.byKey(const ValueKey('img0')).evaluate().isEmpty ? 'img1' : 'img0')); expect(b.alarme!.phase, Phase.jeu); for (var i = 0; i < 6; i++) { await touche(t, k('intrus')); } await gagne(t, b); });
  testWidgets('Puzzle', (t) async {
    final b = await joue(t, 'puzzle');
    int place(int m) => int.parse(RegExp(r'place (\d)').firstMatch(t.widgetList<Semantics>(find.byType(Semantics)).map((s) => s.properties.label ?? '').firstWhere((l) => l.startsWith('Morceau ${m + 1},')))!.group(1)!) - 1;
    int en(int p) => [for (var m = 0; m < 9; m++) m].firstWhere((m) => place(m) == p);
    for (var i = 0; i < 9; i++) { if (place(i) != i) { final autre = en(i); await touche(t, k('p$i')); await touche(t, k('p$autre')); } }
    await gagne(t, b);
  });
  testWidgets('Réflexe', (t) async {
    final b = await joue(t, 'reflexe'); await touche(t, k('attend')); expect(b.alarme!.phase, Phase.jeu);
    for (var i = 0; i < 4000 && b.alarme!.phase == Phase.jeu; i++) { if (k('go').evaluate().isNotEmpty) await touche(t, k('go')); await t.pump(const Duration(milliseconds: 40)); }
    await gagne(t, b);
  });
  testWidgets('Mot mystère', (t) async {
    final b = await joue(t, 'mot');
    for (var n = 0; n < 2; n++) {
      final mot = (t.widget(find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('mot-'))).key as ValueKey<String>).value.substring(4); final pris = <String>{};
      for (final c in mot.split('')) { final f = find.byWidgetPredicate((w) { final x = w.key; return x is ValueKey<String> && RegExp('^l\\d$c\$').hasMatch(x.value) && !pris.contains(x.value); }).first; final id = (t.widget(f).key as ValueKey<String>).value; await touche(t, k(id)); pris.add(id); }
      await t.pump(const Duration(milliseconds: 700));
    }
    await gagne(t, b);
  });
  testWidgets('Calcul rapide', (t) async { final b = await joue(t, 'calcul'); await touche(t, k('bon')); await touche(t, find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('faux')).first); expect(b.alarme!.phase, Phase.jeu); for (var i = 0; i < 5; i++) { expect(b.alarme!.phase, Phase.jeu); await touche(t, k('bon')); } await gagne(t, b); });
  testWidgets('Refais la suite', (t) async {
    final b = await joue(t, 'suite'); final s = t.state<SuiteEtat>(find.byWidgetPredicate((w) => w.runtimeType.toString() == '_Suite'));
    Future<void> attend() async { for (var i = 0; i < 60 && !s.ecoute; i++) { await t.pump(const Duration(milliseconds: 200)); } expect(s.ecoute, true); }
    await attend(); await touche(t, k('pad${(s.suite[0] + 1) % 4}')); expect(s.tour, 0);
    for (var n = 0; n < 3; n++) { await attend(); for (final i in [...s.suite]) { await touche(t, k('pad$i')); } if (n < 2) await t.pump(const Duration(milliseconds: 600)); }
    await gagne(t, b);
  });
  testWidgets('Dans l\'ordre', (t) async {
    final b = await joue(t, 'ordre'); final l = t.widgetList(find.byWidgetPredicate((w) => w.key is ValueKey<String> && RegExp(r'^n\d+$').hasMatch((w.key as ValueKey<String>).value))).map((w) => int.parse((w.key as ValueKey<String>).value.substring(1))).toList()..sort(); expect(l.length, 16);
    await touche(t, k('n${l[5]}')); for (final n in l.take(15)) { await touche(t, k('n$n')); } expect(b.alarme!.phase, Phase.jeu); await touche(t, k('n${l[15]}')); await gagne(t, b);
  });
  testWidgets('au bout de 3 minutes, on choisit un autre jeu à l\'écran', (t) async {
    final b = await joue(t, 'mot'); for (var i = 0; i < 182; i++) { await t.pump(const Duration(seconds: 1)); } final p = b.alarme!.propositions; expect(p.length, 3);
    await touche(t, find.text('Garder celui-ci')); expect(b.alarme!.jeu, 'mot'); for (var i = 0; i < 182; i++) { await t.pump(const Duration(seconds: 1)); } final q = b.alarme!.propositions; await touche(t, k('propose-${q[0]}')); expect(b.alarme!.jeu, q[0]); await range(t, b);
  });
  testWidgets('Labyrinthe', (t) async {
    final b = await joue(t, 'labyrinthe'); final s = t.state<LabyrintheEtat>(find.byWidgetPredicate((w) => w.runtimeType.toString() == '_Laby')); final l = s.plan;
    // Même déplacement que le jeu, pour chercher le chemin.
    int glisse(int p, int d, int stop) { while (!l.murs[p][d]) { p = l.voisin(p, d); if (p == stop || p == 63 || !l.murs[p][(d + 1) % 4] || !l.murs[p][(d + 3) % 4]) break; } return p; }
    for (final but in [l.etoile, 63]) {
      final vu = {s.p: <int>[]}, file = [s.p]; final stop = but == l.etoile ? but : -1;
      while (file.isNotEmpty && !vu.containsKey(but)) { final p = file.removeAt(0); for (var d = 0; d < 4; d++) { final q = glisse(p, d, stop); if (!vu.containsKey(q)) { vu[q] = [...vu[p]!, d]; file.add(q); } } }
      for (final d in vu[but]!) { await touche(t, k('fleche$d')); }
      expect(s.p, but);
    }
    await gagne(t, b);
  });
  testWidgets('Rythme', (t) async {
    final b = await joue(t, 'rythme'); await t.ensureVisible(k('soleil')); await touche(t, k('soleil')); expect(b.alarme!.phase, Phase.jeu);
    double d() => t.getSize(find.descendant(of: k('soleil'), matching: find.byType(AnimatedBuilder)).last).width;
    var avant = d();
    for (var i = 0; i < 3000 && b.alarme!.phase == Phase.jeu; i++) { await t.pump(const Duration(milliseconds: 20)); if (b.alarme!.phase != Phase.jeu) break; final x = d(); if (avant > 133 && x <= 133) await t.tap(k('soleil')); avant = x; }
    await gagne(t, b);
  });
}
