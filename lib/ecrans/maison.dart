// L'espace de Bubu. Il vit au rythme de la journée : il joue, il mange à midi, il dort la nuit.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../logique/alarme.dart';
import '../logique/magasin.dart';
import '../modeles/modeles.dart';
import '../theme.dart';
import '../widgets/bubu.dart';
import '../widgets/kit.dart';
import 'accueil.dart';
import 'reglages.dart';

/// La pièce où l'on trouve Bubu quand on arrive : son lit la nuit, le salon le matin et à midi, le jardin l'après-midi s'il est débloqué.
String pieceDuMoment({required bool nuit, required int heure, required int carottes}) {
  if (nuit) return 'chambre';
  final jardin = Cadeau.tous.firstWhere((c) => c.id == 'jardin').carottesRequises <= carottes;
  return heure >= 14 && jardin ? 'jardin' : 'salon';
}

class Maison extends ConsumerStatefulWidget {
  const Maison({super.key});
  @override
  ConsumerState<Maison> createState() => _S();
}
class _S extends ConsumerState<Maison> {
  Humeur? humeur;
  String? phrase, choisie; // choisie : la pièce touchée par l'utilisateur
  bool gouter = false, sieste = false;
  int gestes = 0;
  Timer? finPhrase, finGeste;
  @override
  void dispose() { finPhrase?.cancel(); finGeste?.cancel(); super.dispose(); }
  Offset place = const Offset(.5, .87); // position des pieds dans la pièce, de 0 à 1

  void fait(Humeur? h, String p, {bool mange = false, bool dort = false, int ms = 2800}) {
    setState(() { humeur = h; phrase = p; gouter = mange; sieste = dort; if (dort) choisie = 'chambre'; });
    ref.read(paroleProvider)(p);
    if (!dort && ref.read(magasinProvider).reglages.sons) ref.read(sonsProvider).effet('bien');
    finPhrase?.cancel(); finGeste?.cancel();
    finPhrase = Timer(const Duration(milliseconds: 3600), () => setState(() => phrase = null));
    finGeste = Timer(Duration(milliseconds: ms), () => setState(() { humeur = null; gouter = false; sieste = false; phrase = null; }));
  }
  @override
  Widget build(BuildContext context) {
    // Quand le jour, midi ou la nuit arrive, Bubu change de pièce tout seul.
    ref.listen(nuitProvider, (_, __) => setState(() { choisie = null; sieste = gouter = false; humeur = null; }));
    ref.listen(midiProvider, (_, __) => setState(() => choisie = null));
    final e = ref.watch(magasinProvider), p = e.progression, c = context.c, prochain = p.prochainCadeau, nuit = ref.watch(nuitProvider), midi = ref.watch(midiProvider), heure = ref.watch(minuteProvider).hour;
    final piece = choisie ?? pieceDuMoment(nuit: nuit, heure: heure, carottes: p.carottes);
    // Le jour, « Dodo » le couche, mais il garde les yeux ouverts. Il ne dort que la nuit.
    final dort = nuit, couche = sieste && !nuit, mange = !dort && !couche && (midi || gouter), auLit = (dort || couche) && piece == 'chambre';
    void dortDeja() => fait(null, 'Chut… je dors.', ms: 2600);
    Widget geste(String i, String t, Color f, VoidCallback a) => Expanded(child: Material(color: f, borderRadius: BorderRadius.circular(30), child: InkWell(borderRadius: BorderRadius.circular(30), onTap: a, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [objet(i, 42), const SizedBox(width: 8), Flexible(child: Text(t, style: titre(18, encre)))])))));
    return FondCiel(child: SafeArea(bottom: false, child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 130), children: [
      Row(children: [
        Semantics(label: '${p.serie} matins de suite', excludeSemantics: true, child: SizedBox(width: 56, height: 56, child: Stack(alignment: Alignment.center, children: [SizedBox.expand(child: CircularProgressIndicator(value: p.serie == 0 ? 0 : (p.serie % 7 == 0 ? 1 : p.serie % 7 / 7), strokeWidth: 5, color: peche, backgroundColor: c.carte2, strokeCap: StrokeCap.round)), Text('${p.serie}', style: titre(20, c.texte))]))),
        const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Bubu', style: titre(23, c.texte)), Text(dort ? 'Il dort' : couche ? 'Il se repose' : mange ? 'Il mange' : p.serie > 1 ? '${p.serie} matins de suite' : p.serie == 1 ? '1 matin réussi' : 'Prêt pour demain', style: TextStyle(color: c.doux, fontWeight: FontWeight.w600, fontSize: 14))])),
        Semantics(label: '${p.carottes} carottes', excludeSemantics: true, child: Container(padding: const EdgeInsets.fromLTRB(8, 4, 16, 4), decoration: BoxDecoration(color: c.carte, borderRadius: BorderRadius.circular(24)), child: Row(children: [objet('carotte', 38), Text('${p.carottes}', style: titre(20, c.texte))]))),
        const SizedBox(width: 8), Rond(Icons.settings_rounded, 'Réglages', () => ouvrir(context, const EcranReglages())),
      ]),
      const SizedBox(height: 14),
      SingleChildScrollView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, child: Row(children: [for (final x in Cadeau.tous.where((x) => x.type == TypeCadeau.decor)) _piece(x, piece, p, c)])),
      const SizedBox(height: 12),
      AspectRatio(aspectRatio: .8, child: ClipRRect(borderRadius: BorderRadius.circular(36), child: LayoutBuilder(builder: (_, b) {
        final l = b.maxWidth, h = b.maxHeight, ou = mange ? const Offset(.5, .84) : dort ? const Offset(.5, .87) : place, taille = h * (.40 + (ou.dy - .76) * .35);
        final fond = auLit ? BubuCouche('lit', key: ValueKey('lit$couche'), ajuste: BoxFit.cover, eveille: couche) : Image.asset('assets/pieces/${piece}_${nuit ? 'nuit' : 'jour'}.webp', key: ValueKey('$piece$nuit'), width: l, height: h, fit: BoxFit.cover, semanticLabel: 'La maison de Bubu');
        return GestureDetector(
          onTapUp: (t) { if (dort) return dortDeja(); if (couche) return fait(null, 'Non, je ne dors pas !', dort: true, ms: 20000); if (mange) return; place = Offset((t.localPosition.dx / l).clamp(.2, .8), (t.localPosition.dy / h).clamp(.76, .95)); fait(Humeur.content, 'J\'arrive !', ms: 1200); },
          child: Stack(children: [
            Positioned.fill(child: AnimatedSwitcher(duration: const Duration(milliseconds: 500), child: SizedBox(key: fond.key, width: l, height: h, child: fond))),
            if (!auLit) AnimatedPositioned(duration: const Duration(milliseconds: 850), curve: Curves.easeInOut, left: ou.dx * l - taille * .4, top: ou.dy * h - taille * .89, child: GestureDetector(
              onTap: () { if (dort) return dortDeja(); if (mange) return fait(null, 'Miam, c\'est trop bon !', mange: gouter); final x = [(Humeur.content, 'Hihi, ça chatouille !'), (Humeur.curieux, 'Oui ? Je t\'écoute.'), (Humeur.parle, 'On est bien, ici.')][gestes++ % 3]; fait(x.$1, x.$2); },
              child: Bubu(humeur: dort ? Humeur.dodo : mange ? Humeur.mange : humeur ?? Humeur.repos, hauteur: taille))),
            if (mange) Positioned(left: l * .5 - taille * .5, top: h * .965 - taille * .95, child: IgnorePointer(child: objet('table', taille))),
            if (dort) Positioned(left: auLit ? l * .10 : l * .56, top: auLit ? h * .20 : h * .36, child: Ronfle(taille: l * .20)),
            if (phrase != null) Positioned(left: 16, right: 16, top: 18, child: Center(child: BulleTexte(phrase!))),
          ]));
      }))),
      const SizedBox(height: 16),
      Row(children: [
        geste('carotte', 'Goûter', const Color(0xFFFFCB94), () => dort ? dortDeja() : fait(null, 'Miam, croquante !', mange: true, ms: 7000)),
        const SizedBox(width: 12),
        geste('lune', 'Dodo', const Color(0xFFA9CFE0), () => nuit ? dortDeja() : fait(null, 'Je me couche un peu, mais je ne dors pas.', dort: true, ms: 20000)),
      ]),
      const SizedBox(height: 18),
      Carte(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(prochain == null ? 'Tu as tout débloqué !' : 'Prochain cadeau : ${prochain.nom.toLowerCase()}', style: titre(19, c.texte)),
        if (prochain != null) ...[const SizedBox(height: 10), ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: p.carottes / prochain.carottesRequises, minHeight: 13, color: peche, backgroundColor: c.carte2)), const SizedBox(height: 8), Text('Encore ${prochain.carottesRequises - p.carottes} carotte${prochain.carottesRequises - p.carottes > 1 ? 's' : ''}. Tu en gagnes à chaque matin réussi.', style: TextStyle(color: c.doux, fontSize: 14.5))],
      ])),
      const Intertitre('Ses accessoires'), _rayon(TypeCadeau.accessoire, p, c),
      const Intertitre('Sa couleur'), _rayon(TypeCadeau.couleur, p, c),
    ])))));
  }
  bool _ferme(Cadeau x, Progression p) {
    if (x.carottesRequises <= p.carottes) return false;
    message(context, '${x.nom} : il faut ${x.carottesRequises} carottes, tu en as ${p.carottes}.');
    return true;
  }
  void _porte(Cadeau x, Progression p) {
    if (_ferme(x, p)) return;
    ref.read(magasinProvider.notifier).porter(x);
    if (!ref.read(nuitProvider)) fait(Humeur.content, x.id == p.accessoire ? 'Je le range.' : 'Alors, ça me va ?');
  }
  Widget _piece(Cadeau x, String piece, Progression p, Couleurs c) {
    final on = piece == x.id, ferme = x.carottesRequises > p.carottes;
    return Padding(padding: const EdgeInsets.only(right: 8), child: Semantics(button: true, selected: on, label: ferme ? '${x.nom}, ${x.carottesRequises} carottes' : x.nom, excludeSemantics: true, child: Material(color: on ? c.choix : c.carte, borderRadius: BorderRadius.circular(24), child: InkWell(key: ValueKey('piece-${x.id}'), borderRadius: BorderRadius.circular(24), onTap: () { if (!_ferme(x, p)) setState(() { choisie = x.id; if (sieste) { sieste = false; finGeste?.cancel(); phrase = null; } }); }, child: Container(height: 48, padding: const EdgeInsets.symmetric(horizontal: 16), alignment: Alignment.center, child: Row(children: [if (ferme) Icon(Icons.lock_rounded, size: 15, color: c.doux), if (ferme) const SizedBox(width: 4), Text(x.nom, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: on ? encre : ferme ? c.doux : c.texte))]))))));
  }
  Widget _rayon(TypeCadeau t, Progression p, Couleurs c) => SizedBox(height: 150, child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [for (final x in Cadeau.tous.where((x) => x.type == t)) _cadeau(x, p, c)]));
  Widget _cadeau(Cadeau x, Progression p, Couleurs c) {
    final habit = x.type == TypeCadeau.accessoire, on = habit ? p.accessoire == x.id : p.couleur == x.id, ferme = x.carottesRequises > p.carottes;
    final bubu = ColorFiltered(colorFilter: ColorFilter.mode(habit ? Cadeau.teinteDe(p.couleur) : x.teinte!, BlendMode.modulate), child: Image.asset('assets/bubu/repos.webp'));
    return Padding(padding: const EdgeInsets.only(right: 12), child: Semantics(button: true, selected: on, label: ferme ? '${x.nom}, ${x.carottesRequises} carottes' : x.nom, excludeSemantics: true, child: GestureDetector(key: ValueKey('cadeau-${x.id}'), onTap: () => _porte(x, p), child: Container(width: 112, padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: c.carte, borderRadius: BorderRadius.circular(26), border: Border.all(color: on ? c.choix : Colors.transparent, width: 3.5)), child: Column(children: [
      Expanded(child: Opacity(opacity: ferme ? .5 : 1, child: habit ? Stack(children: [bubu, Image.asset('assets/accessoires/${x.id}.webp')]) : bubu)),
      FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: ferme ? [Icon(Icons.lock_rounded, size: 14, color: c.doux), Text(' ${x.carottesRequises}', style: TextStyle(fontWeight: FontWeight.w800, color: c.doux)), objet('carotte', 22)] : [Text(x.nom, style: TextStyle(fontWeight: FontWeight.w800, color: c.texte))])),
    ])))));
  }
}
