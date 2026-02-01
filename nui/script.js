const audio = document.getElementById('radio-audio');

window.addEventListener('message', (event) => {
  const payload = event.data;
  if (!payload || payload.type !== 'playVoice') {
    return;
  }

  if (payload.url) {
    audio.src = payload.url;
  }

  const volume = Number(payload.volume);
  if (!Number.isNaN(volume)) {
    audio.volume = Math.max(0, Math.min(1, volume));
  }

  audio.currentTime = 0;
  audio.play().catch(() => {});
});
