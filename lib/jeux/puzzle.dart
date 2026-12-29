import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';
import 'mini_jeu.dart';

class PuzzleExpress implements MiniJeu {
  @override final id = 'puzzle';
  @override final nom = 'Puzzle express';
  @override final regle = 'Touche deux morceaux pour les échanger.';
  @override Widget demarrer({required surVictoire, required surReaction}) => _Puzzle(surVictoire, surReaction);
}
class _Puzzle extends StatefulWidget {
  final VoidCallback gagne; final Reaction reagit;
  const _Puzzle(this.gagne, this.reagit);
  @override State<_Puzzle> createState() => _S();
}
class _S extends State<_Puzzle> {
  static const n = 3;
  late final List<int> l;
  int? choisi;
  bool fini = false;
  Timer? t;
  @override void initState() { super.initState(); final x = List.generate(n * n, (i) => i); do { x.shuffle(); } while ([for (var i = 0; i < x.length; i++) x[i] == i].any((b) => b)); l = x; }
  @override void dispose() { t?.cancel(); super.dispose(); }
  void touche(int i) {
    if (fini) return;
    if (choisi == null) return setState(() => choisi = i);
    final j = choisi!;
    setState(() { final x = l[i]; l[i] = l[j]; l[j] = x; choisi = null; });
    if (i != j && (l[i] == i || l[j] == j)) widget.reagit(true);
    if ([for (var k = 0; k < l.length; k++) l[k] == k].every((b) => b)) { fini = true; t = Timer(const Duration(milliseconds: 500), widget.gagne); }
  }
  Widget image(double c) => SizedBox(width: c, height: c, child: Stack(children: [
    Positioned(left: 0, right: 0, bottom: 0, child: Image.asset('assets/pieces/salon_jour.webp', width: c, height: c * 1.25, fit: BoxFit.fill)),
    Positioned(left: c * .27, bottom: c * .03, child: Image.asset('assets/bubu/content.webp', height: c * .58)),
  ]));
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, b) {
    final g = b.maxWidth.clamp(0, 340).toDouble(), p = (g - 8) / n;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(width: g, child: Wrap(spacing: 4, runSpacing: 4, children: [for (var i = 0; i < l.length; i++) Semantics(button: true, selected: choisi == i, label: 'Morceau ${l[i] + 1}, place ${i + 1}', child: GestureDetector(key: ValueKey('p${l[i]}'), onTap: () => touche(i), child: AnimatedScale(scale: choisi == i ? .9 : 1, duration: const Duration(milliseconds: 120), child: Container(width: p, height: p, foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: choisi == i ? Border.all(color: context.c.choix, width: 5) : null), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: OverflowBox(alignment: Alignment(-1 + 2.0 * (l[i] % n) / (n - 1), -1 + 2.0 * (l[i] ~/ n) / (n - 1)), maxWidth: p * n, maxHeight: p * n, minWidth: p * n, minHeight: p * n, child: image(p * n)))))))])),
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text('L\'image à refaire', style: TextStyle(color: context.c.doux, fontWeight: FontWeight.w700)), const SizedBox(width: 14), ClipRRect(borderRadius: BorderRadius.circular(14), child: image(92))]),
    ]);
  });
}
