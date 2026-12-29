// Petites pièces réutilisées partout : fond du ciel, cartes, boutons, bulle de texte.
import 'dart:math';
import 'package:flutter/material.dart';
import '../modeles/modeles.dart' show texteDuree;
import '../theme.dart';

Widget objet(String n, double t) => Image.asset('assets/objets/$n.webp', width: t, height: t, excludeFromSemantics: true, filterQuality: FilterQuality.medium);

/// Le jour : blanc, soleil et nuages. La nuit : violet foncé, lune et étoiles.
class FondCiel extends StatelessWidget {
  final Widget child;
  const FondCiel({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return AnimatedContainer(duration: const Duration(milliseconds: 600), decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: c.fond)), child: Stack(children: [
      if (c.nuit) Positioned.fill(child: CustomPaint(painter: _Etoiles())),
      child,
    ]));
  }
}
/// Les mêmes astres, mais posés dans une page qui défile : ils partent avec elle et ne cachent aucun texte.
class Astres extends StatelessWidget {
  final Widget child;
  const Astres({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final n = context.c.nuit;
    return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      Positioned(right: -8, top: -14, child: objet(n ? 'lune' : 'soleil', 118)),
      if (n) ...[Positioned(left: 14, top: 18, child: objet('etoile', 40)), Positioned(left: 62, top: 0, child: objet('etoile', 22)), Positioned(right: 0, bottom: 74, child: objet('etoile', 28))]
      else ...[Positioned(left: -30, top: 4, child: objet('nuage', 116)), Positioned(right: -26, bottom: -14, child: objet('nuage', 96))],
      child,
    ]);
  }
}
class _Etoiles extends CustomPainter {
  @override
  void paint(Canvas k, Size s) { final r = Random(7); for (var i = 0; i < 60; i++) { k.drawCircle(Offset(r.nextDouble() * s.width, r.nextDouble() * s.height * .75), .5 + r.nextDouble() * 1.1, Paint()..color = Colors.white.withValues(alpha: .15 + r.nextDouble() * .5)); } }
  @override
  bool shouldRepaint(_) => false;
}

class Carte extends StatelessWidget {
  final Widget child;
  final EdgeInsets marge;
  final Color? couleur;
  final VoidCallback? surTouche;
  final double rayon;
  const Carte({super.key, required this.child, this.marge = const EdgeInsets.all(18), this.couleur, this.surTouche, this.rayon = 28});
  @override
  Widget build(BuildContext context) {
    final c = context.c, r = BorderRadius.circular(rayon);
    return DecoratedBox(decoration: BoxDecoration(borderRadius: r, boxShadow: c.nuit ? null : [BoxShadow(color: const Color(0xFF8A6A55).withValues(alpha: .10), blurRadius: 22, offset: const Offset(0, 8))]),
        child: Material(color: couleur ?? c.carte, borderRadius: r, clipBehavior: Clip.antiAlias, child: InkWell(onTap: surTouche, child: Padding(padding: marge, child: child))));
  }
}

class Bouton extends StatelessWidget {
  final String texte;
  final VoidCallback? action;
  final IconData? icone;
  final bool plein;
  const Bouton(this.texte, this.action, {super.key, this.icone, this.plein = true});
  @override
  Widget build(BuildContext context) {
    final c = context.c, f = plein ? (c.nuit ? peche : encre) : Colors.transparent, t = plein ? (c.nuit ? encre : Colors.white) : c.texte;
    return SizedBox(width: double.infinity, height: 58, child: TextButton(onPressed: action, style: TextButton.styleFrom(backgroundColor: f, foregroundColor: t, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(29), side: plein ? BorderSide.none : BorderSide(color: c.doux.withValues(alpha: .5)))),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [if (icone != null) ...[Icon(icone, size: 22), const SizedBox(width: 8)], Flexible(child: Text(texte, textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: t)))])));
  }
}
class Rond extends StatelessWidget {
  final IconData icone;
  final String nom;
  final VoidCallback action;
  const Rond(this.icone, this.nom, this.action, {super.key});
  @override
  Widget build(BuildContext context) => IconButton(onPressed: action, tooltip: nom, icon: Icon(icone, color: context.c.texte), style: IconButton.styleFrom(backgroundColor: context.c.carte, fixedSize: const Size(48, 48)));
}
class Puce extends StatelessWidget {
  final String texte;
  final bool choisie;
  final VoidCallback action;
  const Puce(this.texte, this.choisie, this.action, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(button: true, selected: choisie, child: Material(color: choisie ? c.choix : c.carte2, borderRadius: BorderRadius.circular(24), child: InkWell(borderRadius: BorderRadius.circular(24), onTap: action, child: Container(constraints: const BoxConstraints(minHeight: 46), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: Text(texte, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: choisie ? encre : c.texte))))));
  }
}
class Intertitre extends StatelessWidget {
  final String texte;
  const Intertitre(this.texte, {super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(4, 24, 4, 12), child: Text(texte, style: titre(20, context.c.texte)));
}
class Interrupteur extends StatelessWidget {
  final String texte;
  final String? aide;
  final bool valeur;
  final ValueChanged<bool> action;
  const Interrupteur(this.texte, this.valeur, this.action, {super.key, this.aide});
  @override
  Widget build(BuildContext context) => SwitchListTile(contentPadding: EdgeInsets.zero, value: valeur, onChanged: action, activeTrackColor: context.c.choix, activeThumbColor: Colors.white,
      title: Text(texte, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: context.c.texte)), subtitle: aide == null ? null : Text(aide!, style: TextStyle(color: context.c.doux, fontSize: 14)));
}
class BulleTexte extends StatelessWidget {
  final String texte;
  const BulleTexte(this.texte, {super.key});
  @override
  Widget build(BuildContext context) => Semantics(liveRegion: true, child: AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: Container(key: ValueKey(texte), constraints: const BoxConstraints(maxWidth: 300), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11), decoration: BoxDecoration(color: context.c.nuit ? const Color(0xFFFFF7F0) : encre, borderRadius: BorderRadius.circular(22)), child: Text(texte, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: context.c.nuit ? encre : Colors.white)))));
}
/// Page secondaire : retour, titre, contenu qui défile.
class PageSimple extends StatelessWidget {
  final String nom;
  final List<Widget> enfants;
  final Widget? bas;
  const PageSimple({super.key, required this.nom, required this.enfants, this.bas});
  @override
  Widget build(BuildContext context) => Scaffold(body: FondCiel(child: SafeArea(child: Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 8), child: Row(children: [Rond(Icons.arrow_back_rounded, 'Retour', () => Navigator.pop(context)), Expanded(child: Text(nom, textAlign: TextAlign.center, style: titre(24, context.c.texte))), const SizedBox(width: 48)])),
    Expanded(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: enfants)))),
    if (bas != null) Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 14), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: bas)),
  ]))));
}
void message(BuildContext c, String t) => ScaffoldMessenger.of(c)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(t), duration: const Duration(seconds: 3)));

/// Choisir une durée avec moins et plus, par pas de 15 minutes.
class ChoixDuree extends StatelessWidget {
  final String nom;
  final int minutes, mini, maxi;
  final ValueChanged<int> action;
  const ChoixDuree(this.nom, this.minutes, this.action, {super.key, this.mini = 0, this.maxi = 360});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget b(IconData i, String t, int d) { final v = (minutes + d).clamp(mini, maxi); return IconButton(onPressed: v == minutes ? null : () => action(v), tooltip: '$t, $nom', icon: Icon(i), color: c.texte, style: IconButton.styleFrom(backgroundColor: c.carte2, fixedSize: const Size(46, 46))); }
    return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
      Expanded(child: Text(nom, style: TextStyle(color: c.texte, fontWeight: FontWeight.w700, fontSize: 15.5))),
      b(Icons.remove_rounded, 'Moins', -15),
      SizedBox(width: 78, child: FittedBox(fit: BoxFit.scaleDown, child: Text(texteDuree(minutes), style: titre(18, c.texte)))),
      b(Icons.add_rounded, 'Plus', 15),
    ]));
  }
}

/// Les pastilles pour choisir la couleur de l'app le jour.
class ChoixTon extends StatelessWidget {
  final Ton ton;
  final ValueChanged<Ton> action;
  const ChoixTon(this.ton, this.action, {super.key});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 14, runSpacing: 10, alignment: WrapAlignment.center, children: [for (final t in Ton.values) Semantics(button: true, selected: t == ton, label: 'Couleur ${t.nom}', excludeSemantics: true, child: GestureDetector(key: ValueKey('ton-${t.name}'), behavior: HitTestBehavior.opaque, onTap: () => action(t), child: Column(children: [
    AnimatedContainer(duration: const Duration(milliseconds: 200), width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [t.pale(.45), t.vif]), border: Border.all(color: t == ton ? context.c.texte : Colors.transparent, width: 3)), child: t == ton ? const Icon(Icons.check_rounded, color: encre) : null),
    const SizedBox(height: 4), Text(t.nom, style: TextStyle(color: context.c.texte, fontWeight: FontWeight.w700, fontSize: 12.5)),
  ])))]);
}
