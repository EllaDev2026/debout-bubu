const adresse = 'http://localhost:8099/', tel = document.getElementById('tel'), app = document.getElementById('app'), modele = document.getElementById('modele'), absent = document.getElementById('absent'), place = document.getElementById('place');
// Le téléphone garde sa vraie taille ; s'il est plus grand que la fenêtre, on le réduit.
function taille() {
  const [l, h] = modele.value.split('x').map(Number), k = Math.min(1, (place.clientHeight - 14) / (h + 22), (place.clientWidth - 14) / (l + 22));
  tel.style.width = l + 'px'; tel.style.height = h + 'px'; tel.style.transform = `translateX(-50%) scale(${k})`;
}
async function charge() {
  try { await fetch(adresse, { mode: 'no-cors', cache: 'no-store' }); absent.hidden = true; app.src = adresse; } catch { absent.hidden = false; }
}
modele.onchange = taille; window.onresize = taille; document.getElementById('recharger').onclick = charge;
taille(); charge();
