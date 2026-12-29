// Ce que le navigateur seul sait faire : garder l'écran allumé, sonner sur iPhone, savoir si Bubu est installé.
(() => {
  let ctx, verrou, veiller = false, voulu = null, source, gain, petit, garde, dernier = -1, rates = 0, secours = false, parole = false;
  const sons = {};
  const iphone = /iPhone|iPad|iPod/.test(navigator.userAgent) || (/Mac/.test(navigator.userAgent) && navigator.maxTouchPoints > 1);
  // « playback » : le son sort même quand l'iPhone est en mode silencieux. À régler avant le premier son.
  try { if (navigator.audioSession) navigator.audioSession.type = 'playback'; } catch (e) {}
  // Une seconde de silence en boucle : elle garde le son de l'iPhone éveillé, et ce lecteur sert de secours pour la sonnerie.
  const blanc = (() => {
    const n = 8000, v = new DataView(new ArrayBuffer(44 + n)), t = (o, x) => [...x].forEach((c, i) => v.setUint8(o + i, c.charCodeAt(0)));
    t(0, 'RIFF'); v.setUint32(4, 36 + n, true); t(8, 'WAVEfmt '); v.setUint32(16, 16, true); v.setUint16(20, 1, true); v.setUint16(22, 1, true);
    v.setUint32(24, n, true); v.setUint32(28, n, true); v.setUint16(32, 1, true); v.setUint16(34, 8, true); t(36, 'data'); v.setUint32(40, n, true);
    for (let i = 0; i < n; i++) v.setUint8(44 + i, 128);
    let b = ''; for (let i = 0; i < v.byteLength; i++) b += String.fromCharCode(v.getUint8(i));
    return 'data:audio/wav;base64,' + btoa(b);
  })();
  const lecteur = new Audio(blanc); lecteur.loop = true; lecteur.setAttribute('playsinline', '');
  const joue = () => lecteur.play().catch(() => {});
  // Sur l'écran verrouillé, « pause » ne doit pas arrêter la sonnerie : seul le jeu l'arrête.
  try { if (iphone) { navigator.mediaSession.metadata = new MediaMetadata({ title: 'Debout Bubu', artist: 'Bubu veille sur ton réveil' }); navigator.mediaSession.setActionHandler('pause', () => { if (voulu) joue(); else lecteur.pause(); }); navigator.mediaSession.setActionHandler('play', joue); } } catch (e) {}
  // L'iPhone refuse tout son tant qu'on n'a pas touché la page depuis son ouverture : on le demande.
  let mot, touche = false;
  const demande = () => {
    if (!iphone || touche || mot || !(veiller || voulu)) return;
    mot = document.createElement('div'); mot.id = 'bubu-son'; mot.setAttribute('role', 'status'); mot.textContent = '🔔 Touche l\'écran pour activer le son du réveil';
    mot.style.cssText = 'position:fixed;z-index:9999;left:16px;right:16px;top:calc(env(safe-area-inset-top) + 12px);padding:16px;border-radius:26px;background:#3b2a48;color:#fff;font:700 17px/1.3 system-ui,sans-serif;text-align:center;pointer-events:none';
    document.body.append(mot);
  };
  const ecran = async () => {
    if (!veiller || document.visibilityState !== 'visible' || !navigator.wakeLock || (verrou && !verrou.released)) return;
    try { verrou = await navigator.wakeLock.request('screen'); if (!veiller) verrou.release(); } catch (e) { verrou = null; }
  };
  const reveille = () => { if (ctx && ctx.state !== 'running') ctx.resume().catch(() => {}); };
  // Un navigateur n'autorise le son qu'après un toucher : le premier toucher prépare la sonnerie de la nuit.
  const geste = () => {
    touche = true; mot?.remove(); mot = null;
    try { if (!ctx) { ctx = new (window.AudioContext || window.webkitAudioContext)(); ctx.onstatechange = () => { if (voulu) reveille(); }; } reveille(); } catch (e) {}
    if (lecteur.paused && (iphone || secours)) joue();
    // La voix aussi doit être autorisée par un toucher.
    if (iphone && !parole && window.speechSynthesis) { parole = true; try { const p = new SpeechSynthesisUtterance(' '); p.volume = 0; speechSynthesis.speak(p); } catch (e) {} }
    ecran();
    if (voulu) verifie();
  };
  for (const e of ['pointerup', 'touchend', 'click', 'keydown']) addEventListener(e, geste, { capture: true, passive: true });
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') { ecran(); reveille(); if (iphone && ctx) joue(); if (voulu) verifie(); }
    else if (!veiller && !voulu) lecteur.pause();
  });
  const charge = (url) => sons[url] ??= fetch(url).then((r) => { if (!r.ok) throw Error(r.status); return r.arrayBuffer(); }).then((b) => { sons[url].blob = URL.createObjectURL(new Blob([b], { type: 'audio/wav' })); return b; }).catch((e) => { delete sons[url]; throw e; });
  const decode = async (url) => { const b = await charge(url); return b.lu ??= await ctx.decodeAudioData(b.slice(0)); };
  const lance = async (url, volume, boucle) => {
    const b = await decode(url), g = ctx.createGain(), s = ctx.createBufferSource();
    g.gain.value = volume; g.connect(ctx.destination); s.buffer = b; s.loop = boucle; s.connect(g);
    return [s, g];
  };
  const coupe = (s) => { try { s?.stop(); } catch (e) {} };
  // Chaque seconde pendant la sonnerie : si le son s'est arrêté, on le relance ; après 2 échecs, le lecteur de secours sonne.
  const verifie = async () => {
    const v = voulu; if (!v) return;
    reveille();
    if (ctx && !source && !v.enCours) {
      v.enCours = true;
      try { const [s, g] = await lance(v.url, v.volume, true); if (voulu === v) { g.gain.value = v.volume; source = s; gain = g; s.start(); } } catch (e) {}
      v.enCours = false;
    }
  };
  const surveille = () => {
    if (!voulu) return;
    const vivant = ctx && ctx.state === 'running' && source && ctx.currentTime !== dernier;
    dernier = ctx ? ctx.currentTime : -1;
    if (vivant) { rates = 0; if (secours) { secours = false; lecteur.src = blanc; if (iphone) joue(); else lecteur.pause(); } return; }
    verifie();
    // Bubu en arrière-plan (WhatsApp ouvert...) : l'iPhone n'y laisse vivre que le lecteur.
    if (++rates >= 2 || document.hidden) { if (!secours) { secours = true; lecteur.src = sons[voulu.url]?.blob ?? voulu.url; } lecteur.volume = voulu.volume; if (lecteur.paused) joue(); }
  };
  const arreter = () => {
    voulu = null; clearInterval(garde); coupe(source); source = gain = null; rates = 0;
    if (secours) { secours = false; lecteur.pause(); lecteur.src = blanc; if (iphone) joue(); }
  };
  window.bubu = {
    installe: () => navigator.standalone === true || matchMedia('(display-mode: standalone)').matches,
    veiller: (oui, url) => { veiller = oui; if (oui) { ecran(); demande(); if (url) charge(url).catch(() => {}); if (iphone && ctx && lecteur.paused) joue(); } else { verrou?.release().catch(() => {}); verrou = null; } },
    sonner: (url, volume) => { arreter(); coupe(petit); voulu = { url, volume }; dernier = -1; demande(); verifie(); if (document.hidden) surveille(); garde = setInterval(surveille, 1000); return true; },
    volume: (v) => { if (voulu) voulu.volume = v; if (gain) gain.gain.value = v; if (secours) lecteur.volume = v; },
    arreter,
    // Les petits sons et l'aperçu des sonneries.
    effet: async (url, volume) => { if (!ctx) return; reveille(); try { const [s] = await lance(url, volume, false); coupe(petit); petit = s; s.start(); } catch (e) {} },
    etat: () => ({ ctx: ctx?.state, source: !!source, secours, lecteur: !lecteur.paused, volume: gain?.gain.value }),
    recharger: () => location.reload(),
    ouvrir: (url) => { window.open(url, '_blank', 'noopener'); },
  };
})();
