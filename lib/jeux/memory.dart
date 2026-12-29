import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import 'mini_jeu.dart';

class MemoryFlash implements MiniJeu {
  @override final id = 'memory';
  @override final nom = 'Memory Flash';
  @override final regle = 'Regarde bien, puis retrouve toutes les paires.';
  @override Widget demarrer({required surVictoire, required surReaction}) => _Memory(surVictoire, surReaction);
}
class _Memory extends StatefulWidget {
  final VoidCallback gagne; final Reaction reagit;
  const _Memory(this.gagne, this.reagit);
  @override State<_Memory> createState() => _S();
}
class _S extends State<_Memory> {
  static const images = ['soleil', 'lune', 'carotte', 'etoile', 'reveil', 'voyage', 'anniversaire', 'repas'];
  late final cartes = [...images, ...images]..shuffle();
  final trouvees = <int>{}, ouvertes = <int>[];
  bool montre = true;
  Timer? t;
  @override void initState() { super.initState(); t = Timer(const Duration(milliseconds: 2400), () => setState(() => montre = false)); }
  @override void dispose() { t?.cancel(); super.dispose(); }
  void touche(int i) {
    if (montre || ouvertes.length > 1 || ouvertes.contains(i) || trouvees.contains(i)) return;
    setState(() => ouvertes.add(i));
    if (ouvertes.length < 2) return;
    if (cartes[ouvertes[0]] == cartes[ouvertes[1]]) {
      setState(() { trouvees.addAll(ouvertes); ouvertes.clear(); });
      widget.reagit(true);
      if (trouvees.length == cartes.length) widget.gagne();
    } else { widget.reagit(false); t = Timer(const Duration(milliseconds: 750), () => setState(ouvertes.clear)); }
  }
  @override
  Widget build(BuildContext context) => AspectRatio(aspectRatio: 1, child: GridView.count(padding: EdgeInsets.zero, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 10, children: [for (var i = 0; i < cartes.length; i++) _carte(context, i)]));
  Widget _carte(BuildContext c, int i) {
    final vu = montre || ouvertes.contains(i) || trouvees.contains(i);
    return Semantics(button: true, label: vu ? cartes[i] : 'Carte ${i + 1}', child: GestureDetector(key: ValueKey('carte$i'), onTap: () => touche(i), child: AnimatedContainer(duration: const Duration(milliseconds: 220), decoration: BoxDecoration(color: vu ? (trouvees.contains(i) ? const Color(0xFFFFE3C2) : Colors.white) : context.c.choix, borderRadius: BorderRadius.circular(20)), padding: const EdgeInsets.all(8), child: vu ? objet(cartes[i], 60) : const Icon(Icons.cruelty_free_rounded, color: Colors.white70, size: 30))));
  }
}
