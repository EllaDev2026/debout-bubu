import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import 'mini_jeu.dart';
import 'outils.dart';

class Intrus implements MiniJeu {
  @override final id = 'intrus';
  @override final nom = 'Trouve l\'intrus';
  @override final regle = 'Une image est à l\'envers. Trouve-la avant la fin du temps.';
  @override Widget demarrer({required surVictoire, required surReaction}) => _Intrus(surVictoire, surReaction);
}
class _Intrus extends StatefulWidget {
  final VoidCallback gagne; final Reaction reagit;
  const _Intrus(this.gagne, this.reagit);
  @override State<_Intrus> createState() => _S();
}
class _S extends State<_Intrus> with SingleTickerProviderStateMixin {
  static const but = 6, cote = 5;
  final h = Random();
  int points = 0, intrus = 0;
  String image = 'lune';
  List<double> angles = [];
  late final temps = AnimationController(vsync: this, duration: const Duration(seconds: 11))..addStatusListener((s) { if (s == AnimationStatus.completed) rate('Trop tard ! Un point en moins.'); });
  @override void initState() { super.initState(); tour(); }
  @override void dispose() { temps.dispose(); super.dispose(); }
  void tour() { setState(() { intrus = h.nextInt(cote * cote); image = ['lune', 'carotte', 'repas', 'devoir'][h.nextInt(4)]; angles = List.generate(cote * cote, (_) => (h.nextDouble() - .5) * .5); }); temps.forward(from: 0); }
  void rate(String p) { points = max(0, points - 1); widget.reagit(false, p); tour(); }
  void touche(int i) {
    if (points == but) return;
    if (i != intrus) return rate('Raté ! Un point en moins.');
    widget.reagit(true);
    setState(() => points++);
    if (points == but) { temps.stop(); widget.gagne(); } else { tour(); }
  }
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Points(points, but),
    AnimatedBuilder(animation: temps, builder: (_, __) => ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: 1 - temps.value, minHeight: 10, color: temps.value > .7 ? const Color(0xFFE76E6E) : context.c.choix, backgroundColor: context.c.carte2))),
    const SizedBox(height: 16),
    AspectRatio(aspectRatio: 1, child: GridView.count(padding: EdgeInsets.zero, physics: const NeverScrollableScrollPhysics(), crossAxisCount: cote, mainAxisSpacing: 7, crossAxisSpacing: 7, children: [for (var i = 0; i < cote * cote; i++) Semantics(button: true, label: 'Image ${i + 1}', child: GestureDetector(key: ValueKey(i == intrus ? 'intrus' : 'img$i'), onTap: () => touche(i), child: Container(decoration: BoxDecoration(color: context.c.nuit ? context.c.carte : const Color(0xFFDCEBF2), borderRadius: BorderRadius.circular(16)), padding: const EdgeInsets.all(4), child: Transform.rotate(angle: angles[i], child: Transform.flip(flipX: i == intrus, child: objet(image, 50))))))])),
  ]);
}
