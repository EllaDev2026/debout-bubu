import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';
import 'mini_jeu.dart';

class DansLOrdre implements MiniJeu {
  @override final id = 'ordre';
  @override final nom = 'Dans l\'ordre';
  @override final regle = 'Touche les nombres du plus petit au plus grand.';
  @override Widget demarrer({required surVictoire, required surReaction}) => _Ordre(surVictoire, surReaction);
}
class _Ordre extends StatefulWidget {
  final VoidCallback gagne; final Reaction reagit;
  const _Ordre(this.gagne, this.reagit);
  @override State<_Ordre> createState() => _S();
}
class _S extends State<_Ordre> {
  // Des nombres pris au hasard, pas 1, 2, 3 : il faut vraiment comparer.
  late final List<int> l = (List.generate(98, (i) => i + 2)..shuffle()).take(16).toList();
  late final ordre = [...l]..sort();
  int fait = 0;
  void touche(int n) {
    if (fait == ordre.length || ordre.indexOf(n) < fait) return;
    if (n != ordre[fait]) { widget.reagit(false, 'Pas encore celui-là ! Deux pas en arrière.'); setState(() => fait = max(0, fait - 2)); return; }
    setState(() => fait++);
    if (fait % 4 == 0) widget.reagit(true);
    if (fait == ordre.length) widget.gagne();
  }
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: fait / ordre.length, minHeight: 12, color: peche, backgroundColor: context.c.carte2)), const SizedBox(height: 16),
    AspectRatio(aspectRatio: 1, child: GridView.count(padding: EdgeInsets.zero, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 10, children: [for (final n in l) () {
      final pris = ordre.indexOf(n) < fait;
      return Semantics(button: true, selected: pris, label: '$n', excludeSemantics: true, child: GestureDetector(key: ValueKey('n$n'), onTap: () => touche(n), child: AnimatedContainer(duration: const Duration(milliseconds: 160), alignment: Alignment.center, decoration: BoxDecoration(color: pris ? peche : context.c.carte, borderRadius: BorderRadius.circular(22)), child: Text('$n', style: titre(27, pris ? encre : context.c.texte)))));
    }()])),
  ]);
}
