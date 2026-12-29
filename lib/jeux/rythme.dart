import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import 'mini_jeu.dart';
import 'outils.dart';

class RythmeDuMatin implements MiniJeu {
  @override final id = 'rythme';
  @override final nom = 'Rythme du matin';
  @override final regle = 'Touche quand l\'anneau rejoint le soleil. Ça accélère !';
  @override Widget demarrer({required surVictoire, required surReaction}) => _Rythme(surVictoire, surReaction);
}
class _Rythme extends StatefulWidget {
  final VoidCallback gagne; final Reaction reagit;
  const _Rythme(this.gagne, this.reagit);
  @override State<_Rythme> createState() => _S();
}
class _S extends State<_Rythme> with SingleTickerProviderStateMixin {
  static const but = 10, tolerance = 150, cible = .75;
  int points = 0, periode = 1500; bool tape = false, fini = false; String mot = ''; Color? teinte; Timer? t;
  late final a = AnimationController(vsync: this)..addStatusListener((s) { if (s == AnimationStatus.completed && !fini) lance(); });
  @override void initState() { super.initState(); lance(); }
  @override void dispose() { t?.cancel(); a.dispose(); super.dispose(); }
  void lance() { tape = false; teinte = null; a.duration = Duration(milliseconds: periode); a.forward(from: 0); }
  void coup() {
    if (tape || fini) return;
    tape = true; final e = (a.value - cible) * periode;
    setState(() {
      if (e.abs() < tolerance) { points++; periode = max(850, periode - 45); mot = 'Pile !'; teinte = const Color(0xFF55A868); }
      else { points = max(0, points - 1); mot = e < 0 ? 'Trop tôt' : 'Trop tard'; teinte = const Color(0xFFD94F4F); }
    });
    widget.reagit(e.abs() < tolerance);
    if (points == but) { fini = true; t = Timer(const Duration(milliseconds: 300), widget.gagne); }
  }
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    FittedBox(child: Points(points, but)),
    Semantics(button: true, label: 'Taper en rythme', child: Listener(key: const ValueKey('soleil'), behavior: HitTestBehavior.opaque, onPointerDown: (_) => coup(), child: SizedBox(width: 290, height: 290, child: Stack(alignment: Alignment.center, children: [
      objet('soleil', 272),
      AnimatedBuilder(animation: a, builder: (_, __) { final d = 280 - a.value * 200; return Container(width: d, height: d, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: teinte ?? lavande, width: 9))); }),
    ])))),
    const SizedBox(height: 8), SizedBox(height: 34, child: Text(mot, style: titre(24, context.c.texte))),
  ]);
}
