// Le pont vers web/bubu.js.
import 'dart:js_interop';

@JS('bubu')
external _Bubu get _bubu;
extension type _Bubu(JSObject _) implements JSObject {
  external bool installe();
  external void veiller(bool oui, String url);
  external bool sonner(String url, double volume);
  external void volume(double v);
  external void arreter();
  external void effet(String url, double volume);
  external void ouvrir(String url);
  external void recharger();
}
String _adresse(String son) => 'assets/assets/$son';

bool dejaInstalle() => _bubu.installe();
void garderEcranAllume(bool oui, String son) => _bubu.veiller(oui, _adresse(son));
bool sonnerWeb(String son, double volume) => _bubu.sonner(_adresse(son), volume);
void volumeWeb(double volume) => _bubu.volume(volume);
void effetWeb(String son, double volume) => _bubu.effet(_adresse(son), volume);
void arreterWeb() => _bubu.arreter();
void ouvrirLien(String adresse) => _bubu.ouvrir(adresse);
void recharger() => _bubu.recharger();
