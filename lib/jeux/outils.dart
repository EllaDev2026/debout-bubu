import 'package:flutter/material.dart';
import '../theme.dart';
class Points extends StatelessWidget {
  final int fait, but;
  const Points(this.fait, this.but, {super.key});
  @override
  Widget build(BuildContext context) => Semantics(label: '$fait sur $but', child: Padding(padding: const EdgeInsets.only(bottom: 18), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 0; i < but; i++) AnimatedContainer(duration: const Duration(milliseconds: 200), margin: const EdgeInsets.symmetric(horizontal: 4), width: 18, height: 18, decoration: BoxDecoration(shape: BoxShape.circle, color: i < fait ? peche : context.c.carte2, border: Border.all(color: i < fait ? peche : context.c.trait, width: 2)))])));
}
