// L'accueil. La nuit, Bubu dort sur son nuage. Le jour, il glisse dans sa flaque, les yeux ouverts.
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../jeux/catalogue.dart';
import '../logique/alarme.dart';
import '../logique/magasin.dart';
import '../modeles/conges.dart';
import '../modeles/modeles.dart';
import '../theme.dart';
import '../widgets/bubu.dart';
import '../widgets/kit.dart';
import 'jeux.dart';
import 'reveils.dart';

String quandTexte(DateTime t, DateTime m) {
  final n = DateTime.utc(t.year, t.month, t.day).difference(DateTime.utc(m.year, m.month, m.day)).inDays;
  if (n == 0) return 'Aujourd\'hui';
  if (n == 1) return 'Demain';
  final s = DateFormat(n < 7 ? 'EEEE' : 'EEEE d MMMM', 'fr').format(t);
  return s[0].toUpperCase() + s.substring(1);
}
String dansTexte(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60;
  return h >= 48 ? 'dans ${d.inDays} jours' : h == 0 ? 'dans $m min' : 'dans $h h ${deux(m)}';
}
Future<void> ouvrir(BuildContext c, Widget page) => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => page));

/// Une page qui monte du bas, comme le geste qui l'ouvre.
Future<void> monter(BuildContext c, Widget page) => Navigator.push(c, PageRouteBuilder<void>(transitionDuration: const Duration(milliseconds: 380), pageBuilder: (_, __, ___) => page, transitionsBuilder: (_, a, __, w) => SlideTransition(position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: w)));

class Accueil extends ConsumerWidget {
  const Accueil({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => context.c.nuit ? const _Nuit() : const _Jour();
}

/// Tout tient dans l'écran ; si le texte est agrandi ou le téléphone petit, la page défile.
Widget _cadre(double minimum, Widget Function(double h) f) => SafeArea(bottom: false, child: LayoutBuilder(builder: (context, b) {
  final h = max(b.maxHeight, minimum * MediaQuery.textScalerOf(context).scale(100) / 100);
  return SingleChildScrollView(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: SizedBox(height: h, child: f(h)))));
}));

// ------------------------------------------------------------------ la nuit
class _Nuit extends ConsumerWidget {
  const _Nuit();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(magasinProvider), m = ref.watch(minuteProvider), p = ref.watch(prochainProvider), prenom = e.reglages.prenom;
    void reveils() => monter(context, const MesReveils());
    Widget pilule(String image, String t, VoidCallback f) => Material(color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(26), child: InkWell(borderRadius: BorderRadius.circular(26), onTap: f, child: Padding(padding: const EdgeInsets.fromLTRB(10, 7, 18, 7), child: Row(mainAxisSize: MainAxisSize.min, children: [objet(image, 32), const SizedBox(width: 8), Flexible(child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15.5)))]))));
    return GestureDetector(onVerticalDragEnd: (d) { if ((d.primaryVelocity ?? 0) < -250) reveils(); }, child: Stack(children: [
      const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _CielNuit()))),
      _cadre(620, (h) => Column(children: [
        const SizedBox(height: 60),
        SizedBox(height: h * .012),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [Text('Bonne nuit${prenom.isEmpty ? '' : ', $prenom'}', style: titre(22, Colors.white, w: FontWeight.w700)), const SizedBox(width: 6), objet('lune', 28)]))),
        Semantics(label: 'Il est ${m.hour} heures ${m.minute}', excludeSemantics: true, child: ShaderMask(shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Color(0xFFA9E4FF)]).createShader(r), child: Text('${deux(m.hour)} : ${deux(m.minute)}', textScaler: TextScaler.noScaling, style: titre((h * .105).clamp(56, 84), Colors.white, h: 1.15)))),
        SizedBox(height: h * .008),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          pilule('reveil', p == null ? 'Aucun réveil' : 'Réveil ${quandTexte(p.quand, m).toLowerCase()} ${p.reveil.texteHeure}', reveils),
          if (p != null) pilule(CatalogueJeux.image(_jeu(p, e).id), _jeu(p, e).nom, () => ouvrir(context, const MesJeux())),
        ])),
        Expanded(child: Center(child: AspectRatio(aspectRatio: 1.1, child: _Reve(p)))),
        Semantics(button: true, label: 'Voir mes réveils', excludeSemantics: true, child: GestureDetector(key: const ValueKey('ouvre-reveils'), behavior: HitTestBehavior.opaque, onTap: reveils, child: Column(children: [
          const _Monte(),
          const SizedBox(height: 6),
          const Text.rich(TextSpan(children: [TextSpan(text: 'Glisse vers le haut pour '), TextSpan(text: 'tes réveils', style: TextStyle(fontWeight: FontWeight.w900))]), textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF1B2766), fontSize: 15.5, fontWeight: FontWeight.w600)),
        ]))),
        const SizedBox(height: 104),
      ])),
    ]));
  }
}
MiniJeuInfo _jeu(Prochain p, Etat e) { final j = p.reveil.choixJeu == null ? CatalogueJeux.jeuDuJour(p.quand, e.jeuxChoisis) : CatalogueJeux.de(p.reveil.choixJeu!); return (id: j.id, nom: j.nom); }
typedef MiniJeuInfo = ({String id, String nom});

/// Les cercles, le nuage qui flotte et Bubu qui dort dessus.
class _Reve extends ConsumerStatefulWidget {
  final Prochain? p;
  const _Reve(this.p);
  @override
  ConsumerState<_Reve> createState() => _ReveS();
}
class _ReveS extends ConsumerState<_Reve> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(seconds: 7))..repeat();
  String? phrase; int jeton = 0;
  @override
  void dispose() { a.dispose(); super.dispose(); }
  void touche() {
    final p = widget.p, j = ++jeton, t = p == null ? 'Zzz… fais de beaux rêves.' : 'Zzz… je te réveille à ${p.reveil.texteHeure}.';
    setState(() => phrase = t); ref.read(paroleProvider)(t);
    Future.delayed(const Duration(milliseconds: 3200), () { if (mounted && j == jeton) setState(() => phrase = null); });
  }
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, b) {
    final l = b.maxWidth, bouge = ref.watch(magasinProvider.select((e) => e.reglages.animations));
    return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      for (final (k, o) in const [(.98, .07), (.78, .10)]) Container(width: l * k, height: l * k, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: o))),
      AnimatedBuilder(animation: a, child: GestureDetector(onTap: touche, child: SizedBox(width: l * .94, child: const BubuCouche('nuage'))), builder: (_, w) => Transform.translate(offset: Offset(0, bouge ? sin(a.value * 2 * pi) * l * .016 : 0), child: w)),
      Positioned(left: l * .02, top: l * .10, child: Ronfle(taille: l * .2)),
      if (phrase != null) Positioned(top: 0, child: BulleTexte(phrase!)),
    ]);
  });
}
/// Le bouton orange, avec ses flèches qui montent.
class _Monte extends StatefulWidget {
  const _Monte();
  @override
  State<_Monte> createState() => _MonteS();
}
class _MonteS extends State<_Monte> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);
  @override
  void dispose() { a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Container(width: 64, height: 64, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFB96B), Color(0xFFE97A1F)]), boxShadow: [BoxShadow(color: Color(0x66E97A1F), blurRadius: 18, offset: Offset(0, 6))]), child: AnimatedBuilder(animation: a, builder: (_, w) => Transform.translate(offset: Offset(0, 2 - 5 * a.value), child: w), child: const Icon(Icons.keyboard_double_arrow_up_rounded, color: Colors.white, size: 34)));
}
/// Ciel bleu nuit, lune, étoiles, nuages, reflets sur la mer et nuages blancs en bas.
class _CielNuit extends CustomPainter {
  const _CielNuit();
  @override
  void paint(Canvas k, Size s) {
    final w = s.width, h = s.height, r = Random(7);
    k.drawRect(Offset.zero & s, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), const [Color(0xFF070C3C), Color(0xFF13217A), Color(0xFF2A55B8), Color(0xFF12207A), Color(0xFF0A1250)], const [0, .22, .40, .62, 1]));
    for (var i = 0; i < 70; i++) { k.drawCircle(Offset(r.nextDouble() * w, r.nextDouble() * h * .8), .5 + r.nextDouble() * 1.2, Paint()..color = Colors.white.withValues(alpha: .15 + r.nextDouble() * .55)); }
    final lune = Offset(w * .5, h * .065);
    k.drawCircle(lune, 46, Paint()..color = const Color(0x558FB8FF)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22));
    k.drawCircle(lune, 17, Paint()..color = const Color(0xFFC9DCFF)); k.drawCircle(lune + const Offset(-5, -3), 4, Paint()..color = const Color(0x445E7FD0)); k.drawCircle(lune + const Offset(5, 5), 2.6, Paint()..color = const Color(0x445E7FD0));
    void nuage(double x, double y, double t, Color c) { final f = Path()..fillType = PathFillType.nonZero; for (final (a, b, q) in const [(-1.0, .12, .42), (-.45, -.12, .60), (.2, -.02, .5), (.75, .12, .38)]) { f.addOval(Rect.fromCircle(center: Offset(x + a * t, y + b * t), radius: q * t)); } f.addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x - 1.42 * t, y + .08 * t, x + 1.13 * t, y + .54 * t), Radius.circular(t * .3))); k.drawPath(f, Paint()..color = c); }
    nuage(w * .10, h * .10, w * .15, const Color(0x59406FD6)); nuage(w * .93, h * .16, w * .17, const Color(0x66406FD6)); nuage(w * .02, h * .27, w * .14, const Color(0x4D5F92F0)); nuage(w * .98, h * .33, w * .11, const Color(0x4D5F92F0));
    // La mer : une ligne d'horizon et des reflets.
    for (var i = 0; i < 16; i++) { final y = h * (.42 + i * .016), l = w * (.05 + r.nextDouble() * .16); k.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(w * (.5 + (r.nextDouble() - .5) * .8), y), width: l, height: 1.6), const Radius.circular(2)), Paint()..color = const Color(0xFF9CC8FF).withValues(alpha: .10 + r.nextDouble() * .2)); }
    // Les nuages blancs du bas, sur deux rangs.
    void rang(double y, double t, Color haut, Color bas, int graine) {
      final q = Random(graine), c = Path()..addRect(Rect.fromLTRB(0, y + t * .25, w, h));
      for (var x = -t * .4; x < w + t; x += t * .82) { c.addOval(Rect.fromCircle(center: Offset(x, y + t * (.25 + q.nextDouble() * .28)), radius: t * (.46 + q.nextDouble() * .24))); }
      k.drawPath(c, Paint()..shader = ui.Gradient.linear(Offset(0, y - t * .5), Offset(0, y + t * 1.6), [haut, bas]));
    }
    rang(h - 236, 74, const Color(0xCCB4CCFF), const Color(0xFF8EB0F0), 3); rang(h - 196, 84, Colors.white, const Color(0xFFD5E3FF), 11);
  }
  @override
  bool shouldRepaint(_) => false;
}

// ------------------------------------------------------------------ le jour
class _Jour extends ConsumerWidget {
  const _Jour();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = ref.watch(magasinProvider), m = ref.watch(minuteProvider), p = ref.watch(prochainProvider), c = context.c, prenom = e.reglages.prenom;
    final j = p == null ? null : _jeu(p, e);
    Widget bouton(String t, IconData i, bool plein, VoidCallback f) => Expanded(child: SizedBox(height: 56, child: TextButton(onPressed: f, style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12), backgroundColor: plein ? const Color(0xFF191320) : Colors.transparent, foregroundColor: plein ? Colors.white : encre, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28), side: plein ? BorderSide.none : const BorderSide(color: Color(0xFF8C7F92)))), child: FittedBox(fit: BoxFit.scaleDown, child: Row(children: [Icon(i, size: 21), const SizedBox(width: 8), Text(t, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5, color: plein ? Colors.white : encre))])))));
    return Stack(children: [
      Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _CielJour(c.ton)))),
      _cadre(640, (h) => Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 0), child: FittedBox(fit: BoxFit.scaleDown, child: Text('Bonjour${prenom.isEmpty ? '' : ' $prenom'}', style: titre(28, c.texte)))),
        Container(margin: const EdgeInsets.only(top: 2), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5), decoration: BoxDecoration(color: c.ton == Ton.peche ? const Color(0xFFEBDCFA) : c.ton.pale(.38), borderRadius: BorderRadius.circular(16)), child: Text([DateFormat('EEEE d MMMM', 'fr').format(m), ?congeDu(m)?.nom].join('\n'), textAlign: TextAlign.center, style: TextStyle(color: c.ton == Ton.peche ? const Color(0xFF6B3F94) : c.accent, fontWeight: FontWeight.w800, fontSize: 14))),
        Expanded(child: Center(child: AspectRatio(aspectRatio: 1.16, child: _Flaque(p, prenom)))),
        Text(p == null ? 'Aucun réveil prévu' : 'Prochain réveil ${quandTexte(p.quand, m).toLowerCase()}', textAlign: TextAlign.center, style: titre(20, c.texte, w: FontWeight.w600)),
        if (p != null) Semantics(label: '${p.reveil.heure} heures ${p.reveil.minute}', excludeSemantics: true, child: Text(p.reveil.texteHeure, textScaler: TextScaler.noScaling, style: titre((h * .092).clamp(52, 74), const Color(0xFF191320), h: 1.05))),
        Text(p == null ? 'Dis-moi quand te réveiller.' : 'Il sonne ${dansTexte(p.quand.difference(m))}', style: TextStyle(color: c.doux, fontWeight: FontWeight.w600, fontSize: 15)),
        const SizedBox(height: 12),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(children: [
          if (j != null) Carte(couleur: Colors.white.withValues(alpha: .66), rayon: 24, marge: const EdgeInsets.fromLTRB(12, 8, 14, 8), surTouche: () => ouvrir(context, const MesJeux()), child: Row(children: [objet(CatalogueJeux.image(j.id), 46), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(j.nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: titre(17.5, c.texte)), Text('Le jeu pour l\'arrêter', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.doux, fontSize: 13.5, fontWeight: FontWeight.w600))])), Icon(Icons.chevron_right_rounded, color: c.doux)])),
          const SizedBox(height: 12),
          Row(children: [bouton('Mes réveils', Icons.alarm_rounded, true, () => monter(context, const MesReveils())), const SizedBox(width: 10), bouton('Mes jeux', Icons.sports_esports_rounded, false, () => ouvrir(context, const MesJeux()))]),
        ])),
        const SizedBox(height: 106),
      ])),
    ]);
  }
}
/// Bubu glisse dans l'eau de sa bulle, avec des ronds dans l'eau autour de lui.
class _Flaque extends ConsumerStatefulWidget {
  final Prochain? p; final String prenom;
  const _Flaque(this.p, this.prenom);
  @override
  ConsumerState<_Flaque> createState() => _FlaqueS();
}
class _FlaqueS extends ConsumerState<_Flaque> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();
  Humeur? humeur; String? phrase; int n = 0, jeton = 0;
  @override
  void dispose() { a.dispose(); super.dispose(); }
  void touche() {
    final nom = widget.prenom.isEmpty ? '' : ' ${widget.prenom}', p = widget.p, j = ++jeton;
    final (h, t) = [(Humeur.content, 'Coucou$nom ! Je glisse !'), (Humeur.content, p == null ? 'Pas de réveil ? On souffle.' : 'Je te réveille à ${p.reveil.texteHeure}.'), (Humeur.flotte, 'L\'eau est toute douce.')][n++ % 3];
    setState(() { humeur = h; phrase = t; }); ref.read(paroleProvider)(t);
    Future.delayed(const Duration(milliseconds: 3000), () { if (mounted && j == jeton) setState(() { humeur = null; phrase = null; }); });
  }
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, b) {
    final l = b.maxWidth, h = l * .8, k = l * .70, bouge = ref.watch(magasinProvider.select((e) => e.reglages.animations));
    final ton = context.c.ton;
    Widget scene(String n) => _Teinte(ton, Image.asset('assets/scenes/flaque_$n.webp', width: l, height: h, excludeFromSemantics: true, filterQuality: FilterQuality.medium));
    final bubu = Semantics(button: true, label: 'Caresser Bubu', child: GestureDetector(onTap: touche, child: ClipPath(clipper: const _LigneDEau(), child: Bubu(humeur: humeur ?? Humeur.flotte, hauteur: k, ombre: false))));
    return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      SizedBox(width: l, height: h, child: Stack(clipBehavior: Clip.none, children: [
        scene('arriere'),
        AnimatedBuilder(animation: a, child: bubu, builder: (_, w) {
          final t = bouge ? a.value * 2 * pi : 0.0, x = sin(t * 3) * l * .105, y = sin(t * 5) * h * .012 + cos(t * 3) * h * .012;
          final o = Offset(l * .5 + x, h * .755 + y);
          return Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: CustomPaint(painter: _Ronds(o, l, (a.value * 7) % 1, ton))),
            Positioned(left: o.dx - k * .4, top: o.dy - k * .80, child: Transform.rotate(alignment: const Alignment(0, .55), angle: cos(t * 3) * .055, child: w)),
          ]);
        }),
        IgnorePointer(child: scene('devant')),
      ])),
      if (phrase != null) Positioned(top: 0, child: BulleTexte(phrase!)),
    ]);
  });
}
/// Coupe le bas de Bubu en arrondi, comme s'il était dans l'eau.
class _LigneDEau extends CustomClipper<Path> {
  const _LigneDEau();
  @override
  Path getClip(Size s) => Path()..moveTo(-s.width, -s.height)..lineTo(s.width * 2, -s.height)..lineTo(s.width * 2, s.height * .75)..lineTo(s.width * .80, s.height * .75)..quadraticBezierTo(s.width * .5, s.height * .87, s.width * .20, s.height * .75)..lineTo(-s.width, s.height * .75)..close();
  @override
  bool shouldReclip(_) => false;
}
class _Ronds extends CustomPainter {
  final Offset o; final double l, t; final Ton ton;
  _Ronds(this.o, this.l, this.t, this.ton);
  @override
  void paint(Canvas k, Size s) {
    k.drawOval(Rect.fromCenter(center: o, width: l * .47, height: l * .115), Paint()..color = (ton == Ton.peche ? const Color(0xFFC2607A) : ton.accent).withValues(alpha: .33)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    for (var i = 0; i < 2; i++) { final q = (t + i / 2) % 1; k.drawOval(Rect.fromCenter(center: o, width: l * (.44 + .2 * q), height: l * (.11 + .065 * q)), Paint()..style = PaintingStyle.stroke..strokeWidth = 2.4 * (1 - q) + .4..color = Colors.white.withValues(alpha: .75 * (1 - q))); }
  }
  @override
  bool shouldRepaint(_Ronds a) => a.o != o || a.t != t;
}
/// Recolore la flaque : les reflets blancs restent blancs, le reste prend la couleur choisie.
class _Teinte extends StatelessWidget {
  final Ton ton; final Widget child;
  const _Teinte(this.ton, this.child);
  @override
  Widget build(BuildContext context) {
    if (ton == Ton.peche) return child;
    List<double> ligne(double t) { final a = (1 - t) / .22; return [.30 * a, .59 * a, .11 * a, 0, 255 * (1 - a)]; }
    final v = ton.pale(.85);
    return ColorFiltered(colorFilter: ColorFilter.matrix([...ligne(v.r), ...ligne(v.g), ...ligne(v.b), 0, 0, 0, 1, 0]), child: child);
  }
}
/// De gros nuages très doux, dans la couleur choisie.
class _CielJour extends CustomPainter {
  final Ton ton;
  const _CielJour(this.ton);
  @override
  void paint(Canvas k, Size s) {
    final w = s.width, h = s.height;
    k.drawRect(Offset.zero & s, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), ton == Ton.peche ? const [Color(0xFFFFF1E9), Color(0xFFFFE7D8), Color(0xFFFFEFE6)] : [ton.pale(.14), ton.pale(.26), ton.pale(.16)], const [0, .5, 1]));
    void boule(double x, double y, double r, Color a, Color b) { final c = Offset(w * x, h * y), q = w * r; k.drawCircle(c, q, Paint()..shader = ui.Gradient.linear(c - Offset(0, q), c + Offset(0, q), [a, b])..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)); }
    final (p, p2, v, r) = ton == Ton.peche ? const (Color(0xFFFFD3B4), Color(0x00FFE7D8), Color(0xFFE4D0F7), Color(0xFFFFC9CF)) : (ton.pale(.55), ton.pale(.26).withValues(alpha: 0), ton.pale(.42), ton.pale(.68));
    boule(.02, .27, .20, r, p2); boule(.98, .25, .23, p, p2); boule(.80, .20, .13, v, p2); boule(.0, .40, .24, p, p2); boule(1.02, .42, .25, v, p2); boule(.16, .47, .15, v, p2); boule(.90, .53, .17, r, p2); boule(.05, .62, .22, r, p2); boule(.97, .68, .22, p, p2); boule(.10, .80, .20, p, p2);
  }
  @override
  bool shouldRepaint(_CielJour a) => a.ton != ton;
}

class GrandeHeure extends StatelessWidget {
  final int h, m;
  final double taille;
  const GrandeHeure(this.h, this.m, {super.key, this.taille = 64});
  @override
  Widget build(BuildContext context) => Semantics(label: '$h heures $m', excludeSemantics: true, child: FittedBox(child: Text.rich(TextSpan(style: titre(taille, context.c.texte, h: 1.15), children: [
    TextSpan(text: deux(h)), TextSpan(text: ' h ', style: titre(taille * .42, context.c.doux, w: FontWeight.w600)), TextSpan(text: deux(m)), TextSpan(text: ' min', style: titre(taille * .42, context.c.doux, w: FontWeight.w600)),
  ]))));
}
