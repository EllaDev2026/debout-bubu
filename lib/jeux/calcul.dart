import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';
import 'mini_jeu.dart';
import 'outils.dart';

class CalculRapide implements MiniJeu {
  @override final id = 'calcul';
  @override final nom = 'Calcul rapide';
  @override final regle = 'Trouve cinq bons résultats.';
  @override Widget demarrer({required surVictoire, required surReaction}) => _Calcul(surVictoire, surReaction);
}
class _Calcul extends StatefulWidget {
  final VoidCallback gagne; final Reaction reagit;
  const _Calcul(this.gagne, this.reagit);
  @override State<_Calcul> createState() => _S();
}
class _S extends State<_Calcul> {
  static const but = 5;
  final h = Random();
  int points = 0, juste = 0; String question = ''; List<int> choix = [];
  @override void initState() { super.initState(); prepare(); }
  void prepare() {
    final sorte = h.nextInt(3), a = 12 + h.nextInt(48), b = 7 + h.nextInt(30), x = 3 + h.nextInt(7), y = 3 + h.nextInt(7);
    final (q, r) = switch (sorte) { 0 => ('$a + $b', a + b), 1 => ('${a + b} - $b', a), _ => ('$x × $y', x * y) };
    question = q; juste = r;
    final l = {juste};
    while (l.length < 4) { final n = juste + const [-10, -3, -2, -1, 1, 2, 3, 10][h.nextInt(8)]; if (n > 0) l.add(n); }
    choix = l.toList()..shuffle();
  }
  void touche(int n) {
    if (points == but) return;
    if (n != juste) { widget.reagit(false, 'Presque ! Un point en moins.'); setState(() { points = max(0, points - 1); prepare(); }); return; }
    widget.reagit(true); setState(() { points++; if (points < but) prepare(); });
    if (points == but) widget.gagne();
  }
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Points(points, but),
    Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 16), decoration: BoxDecoration(color: context.c.carte, borderRadius: BorderRadius.circular(32)), child: FittedBox(fit: BoxFit.scaleDown, child: Text(question, style: titre(56, context.c.texte)))),
    const SizedBox(height: 16),
    GridView.count(padding: EdgeInsets.zero, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, childAspectRatio: 1.7, mainAxisSpacing: 12, crossAxisSpacing: 12, children: [for (final (i, n) in choix.indexed) Material(color: const [peche, lavande, ciel, Color(0xFFF6A9BC)][i], borderRadius: BorderRadius.circular(28), child: InkWell(key: ValueKey(n == juste ? 'bon' : 'faux$i'), borderRadius: BorderRadius.circular(28), onTap: () => touche(n), child: Center(child: Text('$n', style: titre(34, encre)))))]),
  ]);
}
