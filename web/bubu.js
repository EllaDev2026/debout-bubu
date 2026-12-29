// Ce que le navigateur seul sait faire : garder l'écran allumé, sonner sur iPhone, savoir si Bubu est installé.
(() => {
  let ctx, source, gain, verrou, veiller = false, jeton = 0;
  const sons = {};
  const ecran = async () => {
    if (!veiller || document.visibilityState !== 'visible' || !navigator.wakeLock || (verrou && !verrou.released)) return;
    try { verrou = await navigator.wakeLock.request('screen'); if (!veiller) verrou.release(); } catch (e) { verrou = null; }
  };
  // Un navigateur n'autorise le son qu'après un toucher : le premier toucher prépare la sonnerie de la nuit.
  const geste = () => {
    try { ctx ??= new (window.AudioContext || window.webkitAudioContext)(); if (ctx.state !== 'running') ctx.resume().catch(() => {}); } catch (e) {}
    ecran();
  };
  for (const e of ['pointerup', 'touchend', 'click', 'keydown']) addEventListener(e, geste, { capture: true, passive: true });
  document.addEventListener('visibilitychange', () => { if (document.visibilityState === 'visible') { ecran(); if (ctx && ctx.state !== 'running') ctx.resume().catch(() => {}); } });
  const charge = (url) => sons[url] ??= fetch(url).then((r) => { if (!r.ok) throw Error(r.status); return r.arrayBuffer(); }).then((b) => { sons[url].brut = b; }).catch(() => { delete sons[url]; });
  const arreter = () => { jeton++; try { source?.stop(); } catch (e) {} source = null; if (navigator.audioSession) navigator.audioSession.type = 'auto'; };
  window.bubu = {
    installe: () => navigator.standalone === true || matchMedia('(display-mode: standalone)').matches,
    veiller: (oui, url) => { veiller = oui; if (oui) { ecran(); if (url) charge(url); } else { verrou?.release().catch(() => {}); verrou = null; } },
    // Répond non si le son n'est pas prêt : l'app sonne alors par son chemin habituel.
    sonner: (url, volume) => {
      const brut = sons[url]?.brut;
      if (!brut || !ctx || ctx.state !== 'running') return false;
      arreter();
      const j = jeton;
      if (navigator.audioSession) navigator.audioSession.type = 'playback'; // sonne même en mode silencieux
      gain = ctx.createGain(); gain.gain.value = volume; gain.connect(ctx.destination);
      ctx.decodeAudioData(brut.slice(0)).then((b) => { if (j !== jeton) return; source = ctx.createBufferSource(); source.buffer = b; source.loop = true; source.connect(gain); source.start(); });
      return true;
    },
    volume: (v) => { if (gain) gain.gain.value = v; },
    arreter,
    recharger: () => location.reload(),
    ouvrir: (url) => { window.open(url, '_blank', 'noopener'); },
  };
})();
