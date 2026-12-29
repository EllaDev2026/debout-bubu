// L'alarme recouvre toute l'app. Aucun bouton d'ici ne sait l'arrêter : il faut gagner.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../jeux/catalogue.dart';
import '../logique/alarme.dart';
import '../logique/magasin.dart';
import '../logique/paroles.dart';
import '../modeles/modeles.dart';
import '../theme.dart';
import '../widgets/bubu.dart';
import '../widgets/kit.dart';
import 'accueil.dart';

class VueAlarme extends ConsumerWidget {
  const VueAlarme({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(alarmeProvider.select((a) => a?.phase));
    return switch (p) { Phase.sonnerie => const _Sonne(), Phase.jeu => const _Joue(), Phase.bravo => const _Bravo(), null => const SizedBox.shrink() };
  }
}
Widget _page(Widget Function(double) f) => SafeArea(child: LayoutBuilder(builder: (_, b) => SingleChildScrollView(child: ConstrainedBox(constraints: BoxConstraints(minHeight: b.maxHeight, minWidth: b.maxWidth), child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: Padding(padding: const EdgeInsets.fromLTRB(22, 14, 22, 18), child: f(b.maxHeight))))))));

class _Sonne extends ConsumerWidget {
  const _Sonne();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(alarmeProvider)!, ctl = ref.read(alarmeProvider.notifier), m = ref.watch(minuteProvider), c = context.c;
    final h = a.essai ? m : DateTime(m.year, m.month, m.day, a.reveil.heure, a.reveil.minute);
    return FondCiel(child: _page((haut) => Column(children: [
      Balancement(child: objet(c.nuit ? 'lune' : 'soleil', haut * .24)),
      if (c.nuit) Transform.translate(offset: Offset(haut * .13, -haut * .19), child: SizedBox(height: 0, child: OverflowBox(maxHeight: 60, child: Row(mainAxisSize: MainAxisSize.min, children: [objet('etoile', 46), objet('etoile', 26)])))),
      GrandeHeure(h.hour, h.minute, taille: 76), const SizedBox(height: 10),
      BulleTexte(ctl.phrase()),
      Bubu(humeur: a.refus > 0 ? Humeur.boude : Humeur.alarme, hauteur: (haut * .36).clamp(190, 340)),
      Bouton('Jouer pour l\'arrêter', ctl.jouer, icone: Icons.sports_esports_rounded),
      TextButton(onPressed: ctl.refuser, style: TextButton.styleFrom(minimumSize: const Size(140, 50)), child: Text('Pas envie', style: TextStyle(color: c.texte, fontWeight: FontWeight.w800, fontSize: 16))),
    ])));
  }
}
/// Le soleil ou la lune se balance doucement.
class Balancement extends StatefulWidget {
  final Widget child;
  const Balancement({super.key, required this.child});
  @override
  State<Balancement> createState() => _B();
}
class _B extends State<Balancement> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat(reverse: true);
  @override
  void dispose() { a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => RotationTransition(turns: Tween(begin: -.018, end: .018).animate(CurvedAnimation(parent: a, curve: Curves.easeInOut)), child: widget.child);
}

class _Joue extends ConsumerStatefulWidget {
  const _Joue();
  @override
  ConsumerState<_Joue> createState() => _JoueS();
}
class _JoueS extends ConsumerState<_Joue> {
  Humeur h = Humeur.repos; String? mot; int jeton = 0;
  void reagit(bool bien, [String? p]) {
    if (!mounted) return;
    final j = ++jeton, r = ref.read(magasinProvider).reglages;
    if (r.sons) ref.read(sonsProvider).effet(bien ? 'bien' : 'rate');
    setState(() { h = bien ? Humeur.content : Humeur.curieux; mot = p; });
    Future.delayed(Duration(milliseconds: p == null ? 1100 : 2400), () { if (mounted && j == jeton) setState(() { h = Humeur.repos; mot = null; }); });
  }
  @override
  Widget build(BuildContext context) {
    final a = ref.watch(alarmeProvider)!, ctl = ref.read(alarmeProvider.notifier), jeu = CatalogueJeux.de(a.jeu), c = context.c, reste = ControleAlarme.limite - a.tempsJoue;
    return Listener(behavior: HitTestBehavior.translucent, onPointerDown: (_) => ctl.touche(), child: FondCiel(child: _page((_) => Column(children: [
      Row(children: [Rond(Icons.arrow_back_rounded, 'Arrêter de jouer', ctl.refuser), Expanded(child: Column(children: [Text(a.propositions.isEmpty ? jeu.nom : 'On change ?', textAlign: TextAlign.center, style: titre(24, c.texte)), Text(a.propositions.isNotEmpty ? 'L\'alarme sonne toujours' : reste <= 30 ? 'D\'autres jeux dans $reste s' : 'Gagne pour couper l\'alarme', style: TextStyle(color: c.doux, fontWeight: FontWeight.w700, fontSize: 14))])), Balancement(child: objet('reveil', 48))]),
      const SizedBox(height: 6),
      Row(children: [Bubu(humeur: h, hauteur: 128), const SizedBox(width: 6), Expanded(child: BulleTexte(a.propositions.isNotEmpty ? 'Celui-là est dur ? En voici d\'autres.' : mot ?? (a.change && a.tempsJoue < 5 ? 'On change ! ${jeu.regle}' : jeu.regle)))]),
      const SizedBox(height: 12),
      if (a.propositions.isNotEmpty) _Propose(a),
      // Le jeu en cours est gardé de côté : « Garder celui-ci » le reprend là où il en était.
      Offstage(offstage: a.propositions.isNotEmpty, child: TickerMode(enabled: a.propositions.isEmpty, child: KeyedSubtree(key: ValueKey('jeu-${a.jeu}'), child: jeu.demarrer(surVictoire: ctl.gagner, surReaction: reagit)))),
    ]))));
  }
}

class _Propose extends ConsumerWidget {
  final AlarmeEnCours a;
  const _Propose(this.a);
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctl = ref.read(alarmeProvider.notifier), c = context.c;
    return Column(children: [
      for (final id in a.propositions) Padding(padding: const EdgeInsets.only(bottom: 12), child: Carte(key: ValueKey('propose-$id'), marge: const EdgeInsets.fromLTRB(12, 10, 16, 10), surTouche: () => ctl.choisirJeu(id), child: Row(children: [objet(CatalogueJeux.image(id), 62), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(CatalogueJeux.de(id).nom, style: titre(20, c.texte)), Text(CatalogueJeux.de(id).regle, style: TextStyle(color: c.doux, fontSize: 14))]))]))),
      Bouton('Garder celui-ci', () => ctl.choisirJeu(a.jeu), plein: false),
    ]);
  }
}

class _Bravo extends ConsumerWidget {
  const _Bravo();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(alarmeProvider)!.victoire!, ctl = ref.read(alarmeProvider.notifier), c = context.c;
    String d(int s) => s < 60 ? '$s s' : '${s ~/ 60} min ${deux(s % 60)}';
    return FondCiel(child: _page((haut) => Column(children: [
      BulleDeBubu(taille: (haut * .42).clamp(230, 330), child: Bubu(humeur: Humeur.reussi, hauteur: (haut * .36).clamp(195, 285))),
      const SizedBox(height: 18), Text('Bravo, tu es debout !', textAlign: TextAlign.center, style: titre(31, c.texte)), Text(voeu(ref.watch(magasinProvider.select((e) => e.reglages.prenom)), ref.watch(alarmeProvider)!.motif), textAlign: TextAlign.center, style: titre(19, c.accent, w: FontWeight.w700)), const SizedBox(height: 6),
      Text('${CatalogueJeux.de(v.jeu).nom} en ${d(v.secondes)}${v.ancienRecord == null ? '' : v.secondes < v.ancienRecord! ? ', nouveau record' : ', ton record est ${d(v.ancienRecord!)}'}', textAlign: TextAlign.center, style: TextStyle(color: c.doux, fontWeight: FontWeight.w700, fontSize: 16)), const SizedBox(height: 18),
      Carte(child: v.essai ? Text('C\'était un essai : les carottes se gagnent avec un vrai réveil.', textAlign: TextAlign.center, style: TextStyle(color: c.texte, fontWeight: FontWeight.w700, fontSize: 16)) : Column(children: [for (final (t, n) in v.gains) Row(children: [Expanded(child: Text(t, style: TextStyle(color: c.texte, fontWeight: FontWeight.w700, fontSize: 16))), Text('+$n', style: titre(21, c.texte)), objet('carotte', 36)])])),
      for (final x in v.cadeaux) Padding(padding: const EdgeInsets.only(top: 12), child: Carte(couleur: const Color(0xFFFFE3C2), child: Row(children: [objet('anniversaire', 56), const SizedBox(width: 12), Expanded(child: Text('Débloqué : ${x.nom.toLowerCase()}', style: titre(18, encre)))]))),
      const SizedBox(height: 22), Bouton('Commencer ma journée', () { ref.read(ongletProvider.notifier).va(0); ctl.terminer(); }),
    ])));
  }
}
