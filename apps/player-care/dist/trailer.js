// The trailer plays in its frame. Nothing is asked of YouTube before somebody presses play, and without this
// program the picture is a plain link to the video.
document.querySelector('[data-trailer]')?.addEventListener('click', (event) => {
  if (event.metaKey || event.ctrlKey || event.shiftKey) return;
  event.preventDefault();
  const link = event.currentTarget;
  const player = document.createElement('iframe');
  player.src = `https://www.youtube-nocookie.com/embed/${link.dataset.trailer}?autoplay=1&playsinline=1&rel=0`;
  player.title = link.textContent;
  player.allow = 'autoplay; encrypted-media; fullscreen; picture-in-picture';
  player.allowFullscreen = true;
  link.replaceWith(player);
  player.focus();
});
