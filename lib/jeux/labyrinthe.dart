import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import 'mini_jeu.dart';

class Labyrinthe implements MiniJeu {
  @override final id = 'labyrinthe';
  @override final nom = 'Labyrinthe';
  @override final regle = 'Attrape l\'étoile, puis va jusqu\'à la carotte.';
  @override Widget demarrer({required surVictoire, required surReaction}) => _Laby(surVictoire, surReaction);
}

/// Le plan du labyrinthe. Directions : 0 haut, 1 droite, 2 bas, 3 gauche.
class PlanLabyrinthe {
  static const dx = [0, 1, 0, -1], dy = [-1, 0, 1, 0];
  final int n;
  final List<List<bool>> murs;
  late final int etoile;
  PlanLabyrinthe(this.n, Random h) : murs = List.generate(n * n, (_) => [true, true, true, true]) {
    final vu = {0}, pile = [0], prof = List.filled(n * n, 0);
    while (pile.isNotEmpty) {
      final c = pile.last, x = c % n, y = c ~/ n;
      final o = [for (var d = 0; d < 4; d++) if (x + dx[d] >= 0 && x + dx[d] < n && y + dy[d] >= 0 && y + dy[d] < n && !vu.contains((y + dy[d]) * n + x + dx[d])) d];
      if (o.isEmpty) { pile.removeLast(); continue; }
      final d = o[h.nextInt(o.length)], q = (y + dy[d]) * n + x + dx[d];
      murs[c][d] = false; murs[q][(d + 2) % 4] = false; vu.add(q); pile.add(q); prof[q] = pile.length;
    }
    // L'étoile est au fond du cul-de-sac le plus lointain.
    var e = 1;
    for (var i = 1; i < n * n - 1; i++) { if (murs[i].where((m) => m).length == 3 && prof[i] > prof[e]) e = i; }
    etoile = e;
  }
  int voisin(int p, int d) => p + dy[d] * n + dx[d];
}
class _Laby extends StatefulWidget {
  final VoidCallback gagne; final Reaction reagit;
  const _Laby(this.gagne, this.reagit);
  @override State<_Laby> createState() => LabyrintheEtat();
}
class LabyrintheEtat extends State<_Laby> {
  final plan = PlanLabyrinthe(8, Random());
  int p = 0; bool prise = false, fini = false; Offset glisse = Offset.zero; Timer? t;
  @override void dispose() { t?.cancel(); super.dispose(); }
  /// Bubu avance dans le couloir jusqu'au prochain choix.
  void va(int d) {
    if (fini) return;
    var q = p; String? mot;
    while (!plan.murs[q][d]) {
      q = plan.voisin(q, d);
      if (q == plan.etoile && !prise) { prise = true; mot = 'L\'étoile ! Maintenant, la carotte.'; break; }
      if (q == plan.n * plan.n - 1 || !plan.murs[q][(d + 1) % 4] || !plan.murs[q][(d + 3) % 4]) break;
    }
    if (q == p) return;
    setState(() => p = q);
    if (mot != null) widget.reagit(true, mot);
    if (p == plan.n * plan.n - 1) { if (prise) { fini = true; t = Timer(const Duration(milliseconds: 400), widget.gagne); } else { widget.reagit(false, 'Il te faut l\'étoile d\'abord.'); } }
  }
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, b) {
    final g = b.maxWidth.clamp(0, 330).toDouble(), c = g / plan.n;
    Widget case_(int i, Widget w) => AnimatedPositioned(duration: const Duration(milliseconds: 230), curve: Curves.easeOut, left: i % plan.n * c, top: i ~/ plan.n * c, width: c, height: c, child: w);
    Widget fleche(int d, IconData i, String s) => Padding(padding: const EdgeInsets.all(4), child: IconButton.filled(key: ValueKey('fleche$d'), tooltip: s, onPressed: () => va(d), icon: Icon(i, size: 30), style: IconButton.styleFrom(backgroundColor: context.c.choix, foregroundColor: encre, fixedSize: const Size(60, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)))));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      GestureDetector(onPanStart: (_) => glisse = Offset.zero, onPanUpdate: (e) => glisse += e.delta, onPanEnd: (_) { if (glisse.distance > 18) va(glisse.dx.abs() > glisse.dy.abs() ? (glisse.dx > 0 ? 1 : 3) : (glisse.dy > 0 ? 2 : 0)); },
        child: Container(color: Colors.transparent, width: g, height: g, child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _Murs(plan, context.c.nuit ? const Color(0xFFD9B4E8) : const Color(0xFF7D5A93)))),
          case_(plan.n * plan.n - 1, Padding(padding: const EdgeInsets.all(3), child: objet('carotte', c))),
          if (!prise) case_(plan.etoile, Padding(padding: const EdgeInsets.all(4), child: objet('etoile', c))),
          case_(p, Image.asset('assets/bubu/repos.webp')),
        ]))),
      const SizedBox(height: 14), fleche(0, Icons.keyboard_arrow_up_rounded, 'Monter'),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [fleche(3, Icons.keyboard_arrow_left_rounded, 'Gauche'), fleche(2, Icons.keyboard_arrow_down_rounded, 'Descendre'), fleche(1, Icons.keyboard_arrow_right_rounded, 'Droite')]),
    ]);
  });
}
class _Murs extends CustomPainter {
  final PlanLabyrinthe l; final Color couleur;
  _Murs(this.l, this.couleur);
  @override
  void paint(Canvas k, Size s) {
    final c = s.width / l.n, p = Paint()..color = couleur..strokeWidth = 5..strokeCap = StrokeCap.round;
    for (var i = 0; i < l.murs.length; i++) {
      final x = i % l.n * c, y = i ~/ l.n * c, m = l.murs[i];
      if (m[0]) k.drawLine(Offset(x, y), Offset(x + c, y), p);
      if (m[3]) k.drawLine(Offset(x, y), Offset(x, y + c), p);
      if (m[1]) k.drawLine(Offset(x + c, y), Offset(x + c, y + c), p);
      if (m[2]) k.drawLine(Offset(x, y + c), Offset(x + c, y + c), p);
    }
  }
  @override bool shouldRepaint(_Murs a) => a.couleur != couleur;
}
