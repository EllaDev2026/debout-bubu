// Bubu vivant : une image 3D par humeur, animée par le code (respiration, clignement, sauts).
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../logique/magasin.dart';
import '../modeles/modeles.dart';
import '../theme.dart';

enum Humeur { repos, parle, content, dodo, alarme, boude, reussi, curieux, flotte, mange }

/// L'inclinaison de chaque image, pour que l'accessoire penche avec Bubu.
const _penche = {Humeur.parle: 2.0, Humeur.dodo: 7.0, Humeur.boude: -4.0, Humeur.reussi: -3.0, Humeur.curieux: 9.0};

class Bubu extends ConsumerStatefulWidget {
  final Humeur humeur;
  final double hauteur;
  final bool ombre;
  const Bubu({super.key, this.humeur = Humeur.repos, this.hauteur = 200, this.ombre = true});
  static Future<void> precharger(BuildContext c) => Future.wait([for (final n in [...Humeur.values.map((h) => h.name), 'clin', 'flotte_clin', 'mache']) precacheImage(AssetImage('assets/bubu/$n.webp'), c), for (final n in const ['nuage_decor', 'nuage_bubu', 'lit_decor', 'lit_bubu', 'lit_eveil', 'flaque_arriere', 'flaque_devant']) precacheImage(AssetImage('assets/scenes/$n.webp'), c)]);
  @override
  ConsumerState<Bubu> createState() => _BubuState();
}
class _BubuState extends ConsumerState<Bubu> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 12));
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final bouge = ref.watch(magasinProvider.select((e) => e.reglages.animations)) && !MediaQuery.disableAnimationsOf(context);
    final teinte = Cadeau.teinteDe(ref.watch(magasinProvider.select((e) => e.progression.couleur)));
    if (bouge && !_c.isAnimating) _c.repeat();
    if (!bouge && _c.isAnimating) _c.stop();
    final porte = ref.watch(magasinProvider.select((e) => e.progression.accessoire));
    final h = widget.hauteur, q = widget.humeur;
    Widget img(String n) => Image.asset('assets/bubu/$n.webp', height: h, width: h * .8, gaplessPlayback: true, excludeFromSemantics: true, filterQuality: FilterQuality.medium);
    final habit = porte.isEmpty ? null : Transform.rotate(angle: (_penche[q] ?? 0) * pi / 180, alignment: const Alignment(0, .69), child: Image.asset('assets/accessoires/$porte.webp', height: h, width: h * .8, excludeFromSemantics: true));
    Widget peau(String n) { final i = ColorFiltered(colorFilter: ColorFilter.mode(teinte, BlendMode.modulate), child: img(n)); return habit == null ? i : Stack(children: [i, habit]); }
    final corps = peau(q.name), autre = peau(switch (q) { Humeur.flotte => 'flotte_clin', Humeur.mange => 'mache', _ => 'clin' });
    return Semantics(image: true, label: 'Bubu', child: RepaintBoundary(child: SizedBox(width: h * .8, height: h, child: AnimatedBuilder(animation: _c, builder: (_, __) {
      final t = bouge ? _c.value * 12 : 0.0; // secondes
      double dy = 0, sy = 1 + .013 * sin(t * 2 * pi / 3), rot = 0;
      if (q == Humeur.alarme) { rot = .045 * sin(t * 2 * pi * 6); dy = -h * .02 * sin(t * 2 * pi * 3).abs(); }
      if (q == Humeur.reussi) { final s = sin(t * 2 * pi / 1.5).abs(); dy = -h * .09 * s; sy = .96 + .06 * s; rot = .06 * sin(t * 2 * pi / 3); }
      if (q == Humeur.content) { final s = sin(t * 2 * pi / 2).abs(); dy = -h * .035 * s; }
      if (q == Humeur.dodo) sy = 1 + .022 * sin(t * 2 * pi / 4);
      if (q == Humeur.curieux) rot = .03 * sin(t * 2 * pi / 3);
      if (q == Humeur.parle) sy = 1 + .018 * sin(t * 2 * pi / .75);
      if (q == Humeur.mange) sy = 1 + .02 * sin(t * 2 * pi / .8);
      final cligne = q == Humeur.mange ? t % .8 > .4 : (q == Humeur.repos || q == Humeur.flotte) && ((t % 4 > 3.82) || (t > 6.1 && t < 6.25));
      return Stack(alignment: Alignment.bottomCenter, clipBehavior: Clip.none, children: [
        if (widget.ombre) Positioned(bottom: h * .085, child: Container(width: h * (.44 + dy / h), height: h * .055, decoration: BoxDecoration(borderRadius: BorderRadius.all(Radius.elliptical(h, h * .1)), boxShadow: [BoxShadow(color: const Color(0xFF3B2A47).withValues(alpha: .28), blurRadius: h * .05)]))),
        Transform.translate(offset: Offset(0, dy), child: Transform(alignment: const Alignment(0, .78), transform: Matrix4.diagonal3Values(2 - sy, sy, 1)..rotateZ(rot), child: cligne ? autre : corps)),
      ]);
    }))));
  }
}

/// Bubu qu'on peut toucher : il change d'humeur et dit une phrase.
class BubuTouchable extends ConsumerStatefulWidget {
  final double hauteur;
  final Humeur humeur;
  final List<(Humeur, String)> phrases;
  final void Function(String) surPhrase;
  const BubuTouchable({super.key, required this.hauteur, this.humeur = Humeur.repos, required this.phrases, required this.surPhrase});
  @override
  ConsumerState<BubuTouchable> createState() => _TouchState();
}
class _TouchState extends ConsumerState<BubuTouchable> {
  Humeur? _h;
  int _n = 0, _jeton = 0;
  void _touche() {
    final (h, p) = widget.phrases[_n++ % widget.phrases.length];
    final j = ++_jeton;
    setState(() => _h = h);
    widget.surPhrase(p);
    Future.delayed(const Duration(milliseconds: 2600), () { if (mounted && j == _jeton) setState(() => _h = null); });
  }
  @override
  Widget build(BuildContext context) => Semantics(button: true, label: 'Caresser Bubu', child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _touche, child: Bubu(humeur: _h ?? widget.humeur, hauteur: widget.hauteur)));
}

/// La bulle de l'accueil : une sphère de verre et son anneau qui passe devant et derrière Bubu.
class BulleDeBubu extends StatelessWidget {
  final double taille;
  final Widget child;
  const BulleDeBubu({super.key, required this.taille, required this.child});
  @override
  Widget build(BuildContext context) {
    final n = context.c.nuit;
    return SizedBox(width: taille * 1.24, height: taille, child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      Positioned.fill(child: CustomPaint(painter: _Verre(n, false, context.c.ton))),
      Positioned(bottom: taille * .04, child: child),
      Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _Verre(n, true, context.c.ton)))),
    ]));
  }
}
class _Verre extends CustomPainter {
  final bool nuit, devant; final Ton ton;
  _Verre(this.nuit, this.devant, this.ton);
  @override
  void paint(Canvas k, Size s) {
    final o = s.center(Offset.zero), r = s.height * .47, peau = ton == Ton.peche;
    final anneau = Rect.fromCenter(center: o + Offset(0, r * .52), width: s.width, height: r * .72);
    void arc(double d) {
      final a = Paint()..style = PaintingStyle.stroke;
      k.drawArc(anneau, d, pi, false, a..strokeWidth = r * .16..color = (nuit ? lavande : peau ? const Color(0xFFFFC9A8) : ton.pale(.7)).withValues(alpha: nuit ? .34 : .42)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .035));
      k.drawArc(anneau, d, pi, false, a..strokeWidth = r * .1..maskFilter = null..color = (nuit ? const Color(0xFFD9B4E8) : peau ? const Color(0xFFFFDCC4) : ton.pale(.5)).withValues(alpha: .55));
      k.drawArc(anneau.deflate(r * .045), d + .15, pi - .3, false, a..strokeWidth = r * .018..color = Colors.white.withValues(alpha: .85));
    }
    if (!devant) {
      for (final (e, al) in [(1.22, .10), (1.12, .16)]) { k.drawCircle(o, r * e, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = (nuit ? Colors.white : ton.choix).withValues(alpha: al)); }
      k.drawCircle(o, r * 1.05, Paint()..color = (nuit ? lavande : ton.vif).withValues(alpha: .28)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .22));
      k.drawCircle(o, r, Paint()..shader = RadialGradient(center: const Alignment(-.25, -.5), radius: 1.1, colors: nuit ? const [Color(0xFF8C6BB0), Color(0xFF5B4384), Color(0xFF3A2A5C)] : peau ? const [Color(0xFFFFFFFF), Color(0xFFFFEAD9), Color(0xFFE9CDEF)] : [Colors.white, ton.pale(.25), ton.pale(.55)]).createShader(Rect.fromCircle(center: o, radius: r)));
      arc(pi);
    } else {
      arc(0);
      k.drawCircle(o, r, Paint()..style = PaintingStyle.stroke..strokeWidth = r * .02..color = Colors.white.withValues(alpha: nuit ? .35 : .9));
      k.drawArc(Rect.fromCircle(center: o, radius: r * .88), pi * 1.08, .75, false, Paint()..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = r * .06..color = Colors.white.withValues(alpha: nuit ? .4 : .9));
    }
  }
  @override
  bool shouldRepaint(_Verre a) => a.nuit != nuit || a.ton != ton;
}


/// Bubu couché : sur son nuage ou dans son lit. Le décor ne bouge pas, Bubu respire doucement.
class BubuCouche extends ConsumerStatefulWidget {
  final String scene; // 'nuage' ou 'lit'
  final BoxFit ajuste;
  final bool eveille; // couché, mais les yeux ouverts : il cligne de temps en temps
  const BubuCouche(this.scene, {super.key, this.ajuste = BoxFit.contain, this.eveille = false});
  @override
  ConsumerState<BubuCouche> createState() => _CoucheState();
}
class _CoucheState extends ConsumerState<BubuCouche> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2300));
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final bouge = ref.watch(magasinProvider.select((e) => e.reglages.animations)) && !MediaQuery.disableAnimationsOf(context);
    final teinte = Cadeau.teinteDe(ref.watch(magasinProvider.select((e) => e.progression.couleur)));
    if (bouge && !_c.isAnimating) _c.repeat(reverse: true);
    if (!bouge && _c.isAnimating) _c.stop();
    Widget img(String n) => Image.asset('assets/scenes/${widget.scene}_$n.webp', fit: widget.ajuste, excludeFromSemantics: true, gaplessPlayback: true, filterQuality: FilterQuality.medium);
    Widget peau(String n) => ColorFiltered(colorFilter: ColorFilter.mode(teinte, BlendMode.modulate), child: img(n));
    final dort = peau('bubu'), corps = widget.eveille ? peau('eveil') : dort;
    return Semantics(image: true, label: widget.eveille ? 'Bubu est couché' : 'Bubu dort', child: RepaintBoundary(child: Stack(fit: StackFit.passthrough, children: [
      img('decor'),
      AnimatedBuilder(animation: _c, child: corps, builder: (_, w) { final k = Curves.easeInOut.transform(_c.value); return Transform(alignment: const Alignment(0, .35), transform: Matrix4.diagonal3Values(1 + .006 * k, 1 + .022 * k, 1), child: widget.eveille && bouge && _c.value > .95 ? dort : w); }),
    ])));
  }
}

/// Les « Z » qui montent au-dessus de Bubu endormi.
class Ronfle extends StatefulWidget {
  final double taille;
  const Ronfle({super.key, this.taille = 60});
  @override
  State<Ronfle> createState() => _RonfleS();
}
class _RonfleS extends State<Ronfle> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))..repeat();
  @override
  void dispose() { a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: IgnorePointer(child: SizedBox.square(dimension: widget.taille, child: AnimatedBuilder(animation: a, builder: (_, __) => Stack(clipBehavior: Clip.none, children: [for (var i = 0; i < 3; i++) () {
    final t = (a.value + i / 3) % 1, k = widget.taille;
    return Positioned(left: k * (.1 + .55 * t + .06 * sin(t * 9)), top: k * (.75 - .8 * t), child: Opacity(opacity: sin(t * pi), child: Text('Z', style: titre(k * (.22 + .22 * t), Colors.white, h: 1))));
  }()])))));
}

/// Un petit Bubu qui se promène d'un endroit à l'autre en sautillant. À poser dans un Stack.
class BubuVoyageur extends ConsumerStatefulWidget {
  final List<Offset> etapes; // où poser ses pieds
  final double taille;
  final bool Function(int)? visible; // pour rester là où on regarde
  final void Function(int) surArrivee, surTouche;
  const BubuVoyageur({super.key, required this.etapes, required this.taille, required this.surArrivee, required this.surTouche, this.visible});
  @override
  ConsumerState<BubuVoyageur> createState() => _VoyageurS();
}
class _VoyageurS extends ConsumerState<BubuVoyageur> {
  static const trajet = Duration(milliseconds: 1700);
  Timer? t, arrive;
  int ou = 0, saut = 0; bool marche = false, gauche = false;
  @override
  void initState() { super.initState(); t = Timer.periodic(const Duration(milliseconds: 4200), (_) => avance()); WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) avance(premier: true); }); }
  @override
  void didUpdateWidget(BubuVoyageur a) { super.didUpdateWidget(a); if (ou >= widget.etapes.length) ou = 0; }
  @override
  void dispose() { t?.cancel(); arrive?.cancel(); super.dispose(); }
  void avance({bool premier = false}) {
    final n = widget.etapes.length;
    if (n == 0 || !ref.read(magasinProvider).reglages.animations) return;
    // La prochaine étape visible à l'écran ; s'il n'y en a pas, simplement la suivante.
    var cible = premier ? ou : (ou + 1) % n;
    for (var i = premier ? 0 : 1; i <= n; i++) { if (widget.visible?.call((ou + i) % n) ?? true) { cible = (ou + i) % n; break; } }
    if (!premier && cible == ou) { setState(() => saut++); return; }
    setState(() { gauche = widget.etapes[cible].dx < widget.etapes[ou].dx; ou = cible; marche = true; saut++; });
    arrive?.cancel(); arrive = Timer(trajet, () { setState(() => marche = false); widget.surArrivee(ou); });
  }
  @override
  Widget build(BuildContext context) {
    if (widget.etapes.isEmpty) return const SizedBox.shrink();
    final k = widget.taille, p = widget.etapes[ou.clamp(0, widget.etapes.length - 1)];
    return Positioned.fill(child: Stack(clipBehavior: Clip.none, children: [AnimatedPositioned(duration: trajet, curve: Curves.easeInOut, left: p.dx - k * .4, top: p.dy - k * .87, child: GestureDetector(onTap: () => widget.surTouche(ou), child: TweenAnimationBuilder<double>(key: ValueKey(saut), tween: Tween(begin: 0, end: 1), duration: trajet, builder: (_, v, w) { final s = sin(v * pi * 5).abs() * (v < 1 ? 1 : 0); return Transform.translate(offset: Offset(0, -k * .22 * s), child: Transform.rotate(angle: (gauche ? -1 : 1) * .10 * s, child: w)); }, child: Bubu(humeur: marche ? Humeur.content : Humeur.repos, hauteur: k))))]));
  }
}
