// Couleurs et police. La palette vient de l'image choisie par Ella.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const creme = Color(0xFFF2E7DD), ciel = Color(0xFF87B5CC), peche = Color(0xFFFAB36A), lavande = Color(0xFFB981C8);
const encre = Color(0xFF3B2A47);

/// La couleur de l'app le jour, au choix. La nuit reste la même pour tout le monde.
enum Ton {
  peche('Pêche', Color(0xFFFAB36A), Color(0xFFB981C8), Color(0xFF9A5DAB), Color(0xFF8F87C0)),
  ocean('Océan', Color(0xFF7DB9E8), Color(0xFF8FC1E6), Color(0xFF23689B), Color(0xFF5E8FBF)),
  foret('Forêt', Color(0xFF8CC79A), Color(0xFF9CCFA6), Color(0xFF2B7146), Color(0xFF639A77)),
  soleil('Soleil', Color(0xFFF6CE5B), Color(0xFFF3CC66), Color(0xFF8A6100), Color(0xFFC09A4A)),
  ardoise('Ardoise', Color(0xFFA9B4C2), Color(0xFFB4BFCC), Color(0xFF45566B), Color(0xFF74859A));
  final String nom;
  final Color vif, choix, accent, agenda;
  const Ton(this.nom, this.vif, this.choix, this.accent, this.agenda);
  /// La même couleur, plus ou moins mêlée de blanc : 0 = blanc, 1 = la couleur.
  Color pale(double t) => Color.lerp(Colors.white, vif, t)!;
  /// La carte d'un type d'événement : toujours dans la couleur choisie, avec des nuances pour les distinguer.
  Color nuance(int i) {
    final h = HSLColor.fromColor(vif);
    return h.withHue((h.hue + const [0, 12, -6, 6][i % 4]) % 360).withSaturation(h.saturation.clamp(0, .78)).withLightness(const [.84, .78, .88][i % 3]).toColor();
  }
}

class Couleurs extends ThemeExtension<Couleurs> {
  final bool nuit;
  final Ton ton;
  final List<Color> fond;
  final Color carte, carte2, texte, doux, trait, accent;
  const Couleurs({required this.nuit, this.ton = Ton.peche, required this.fond, required this.carte, required this.carte2, required this.texte, required this.doux, required this.trait, required this.accent});
  static const jour = Couleurs(nuit: false, fond: [Color(0xFFFFFFFF), Color(0xFFFDF8F3), creme], carte: Colors.white, carte2: Color(0xFFF7EFE8), texte: encre, doux: Color(0xFF75647F), trait: Color(0xFFEADDD3), accent: Color(0xFF9A5DAB));
  static Couleurs jourDe(Ton t) => t == Ton.peche ? jour : Couleurs(nuit: false, ton: t, fond: [Colors.white, t.pale(.10), t.pale(.32)], carte: Colors.white, carte2: t.pale(.16), texte: const Color(0xFF26303C), doux: const Color(0xFF5C6876), trait: t.pale(.35), accent: t.accent);
  Color get choix => nuit ? lavande : ton.choix;
  static Couleurs nuiteeDe(Ton t) => Couleurs(nuit: true, ton: t, fond: const [Color(0xFF0A1040), Color(0xFF142068), Color(0xFF2D459C)], carte: const Color(0xFF1F2C74), carte2: const Color(0xFF2E3D8C), texte: const Color(0xFFFFF7F0), doux: const Color(0xFFC3CDF2), trait: const Color(0xFF3F50A2), accent: const Color(0xFFD9A9E6));
  @override
  Couleurs copyWith() => this;
  @override
  Couleurs lerp(Couleurs? o, double t) => o == null ? this : Couleurs(nuit: t < .5 ? nuit : o.nuit, ton: t < .5 ? ton : o.ton, fond: [for (var i = 0; i < 3; i++) Color.lerp(fond[i], o.fond[i], t)!], carte: Color.lerp(carte, o.carte, t)!, carte2: Color.lerp(carte2, o.carte2, t)!, texte: Color.lerp(texte, o.texte, t)!, doux: Color.lerp(doux, o.doux, t)!, trait: Color.lerp(trait, o.trait, t)!, accent: Color.lerp(accent, o.accent, t)!);
}
extension Raccourci on BuildContext { Couleurs get c => Theme.of(this).extension<Couleurs>()!; }

/// Mis à false dans les tests, pour ne pas chercher la police sur Internet.
bool policeEnLigne = true;

ThemeData themeDe(bool nuit, [Ton ton = Ton.peche]) {
  final c = nuit ? Couleurs.nuiteeDe(ton) : Couleurs.jourDe(ton);
  final base = ThemeData(brightness: nuit ? Brightness.dark : Brightness.light, useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: c.choix, brightness: nuit ? Brightness.dark : Brightness.light, surface: c.carte, onSurface: c.texte, primary: c.accent));
  final t = policeEnLigne ? GoogleFonts.nunitoTextTheme(base.textTheme) : base.textTheme;
  return base.copyWith(textTheme: t.apply(bodyColor: c.texte, displayColor: c.texte), scaffoldBackgroundColor: c.fond[1], extensions: [c],
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: encre, contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))));
}
TextStyle titre(double s, Color c, {FontWeight w = FontWeight.w800, double? h}) {
  final t = TextStyle(fontSize: s, color: c, fontWeight: w, height: h ?? 1.1, fontFeatures: const [FontFeature.tabularFigures()]);
  return policeEnLigne ? GoogleFonts.baloo2(textStyle: t) : t;
}
