// The trailer starts by itself as soon as the page is open, without sound: browsers allow nothing louder. A press
// on the film or its button starts it again with sound. The picture and its link stay underneath until the film really runs, so a visitor whose browser
// or network stops it still has something to press. Who asks for less motion or less data starts it by hand.
(() => {
  const link = document.querySelector('[data-trailer]');
  if (!link) return;
  const YOUTUBE = 'https://www.youtube-nocookie.com';
  const screen = link.parentElement;
  const sound = screen.querySelector('.sound');
  let player = null;
  let muted = true;
  let answered = false;

  const tell = (message) => player?.contentWindow?.postMessage(JSON.stringify(message), YOUTUBE);
  const order = (func, ...args) => tell({ event: 'command', func, args });

  const show = (on) => {
    screen.classList.toggle('playing', on);
    sound.hidden = !(on && muted);
  };

  const stop = () => {
    show(false);
    player?.remove();
    player = null;
  };

  const start = (quiet) => {
    stop();
    muted = quiet;
    answered = false;
    player = document.createElement('iframe');
    player.src = `${YOUTUBE}/embed/${link.dataset.trailer}?autoplay=1&mute=${quiet ? 1 : 0}&controls=${quiet ? 0 : 1}&playsinline=1&rel=0&enablejsapi=1&origin=${encodeURIComponent(location.origin)}`;
    player.title = link.querySelector('.label').textContent;
    player.allow = 'autoplay; encrypted-media; fullscreen; picture-in-picture';
    player.allowFullscreen = true;
    screen.append(player);
    // The player reports what it does once it has been spoken to, and it may not listen yet.
    const mine = player;
    const greet = setInterval(() => {
      if (answered || player !== mine) clearInterval(greet);
      else tell({ event: 'listening', id: 'trailer' });
    }, 250);
  };

  window.addEventListener('message', (event) => {
    if (!player || event.source !== player.contentWindow || event.origin !== YOUTUBE) return;
    let info;
    try {
      info = JSON.parse(event.data).info;
    } catch {
      return;
    }
    answered = true;
    if (typeof info?.muted === 'boolean' && info.muted !== muted) {
      muted = info.muted;
      if (screen.classList.contains('playing')) show(true);
    }
    if (info?.playerState === 1) show(true);
    if (info?.playerState !== 0) return;
    // Without sound it goes round like a moving picture. With sound it has been watched.
    if (!muted) return stop();
    order('seekTo', 0, true);
    order('playVideo');
  });

  const loud = () => {
    start(false);
    show(true);
    player.focus();
  };

  screen.addEventListener('click', () => {
    if (!sound.hidden) loud();
  });

  link.addEventListener('click', (event) => {
    if (event.metaKey || event.ctrlKey || event.shiftKey) return;
    event.preventDefault();
    loud();
  });

  if (!matchMedia('(prefers-reduced-motion: reduce)').matches && !navigator.connection?.saveData) start(true);
})();
