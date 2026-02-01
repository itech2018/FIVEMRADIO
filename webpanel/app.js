const statusEl = document.getElementById('status');
const channelsEl = document.getElementById('channels');

const tokenInput = document.getElementById('token');
const loadChannelsButton = document.getElementById('load-channels');
const sendTextButton = document.getElementById('send-text');
const sendVoiceButton = document.getElementById('send-voice');
const sendForceButton = document.getElementById('send-force');

function getHeaders() {
  const token = tokenInput.value.trim();
  return token ? { Authorization: `Bearer ${token}` } : {};
}

function setStatus(message) {
  statusEl.textContent = message;
}

async function apiRequest(path, options = {}) {
  const response = await fetch(path, {
    ...options,
    headers: {
      'Content-Type': 'application/json',
      ...getHeaders(),
      ...(options.headers || {})
    }
  });

  const text = await response.text();
  try {
    return { status: response.status, data: JSON.parse(text) };
  } catch (error) {
    return { status: response.status, data: text };
  }
}

loadChannelsButton.addEventListener('click', async () => {
  setStatus('Loading channels...');
  const result = await apiRequest('./channels');
  channelsEl.textContent = JSON.stringify(result.data, null, 2);
  setStatus(`Channel list loaded (status ${result.status}).`);
});

sendTextButton.addEventListener('click', async () => {
  const payload = {
    channel: Number(document.getElementById('text-channel').value),
    source: document.getElementById('text-source').value.trim(),
    message: document.getElementById('text-message').value.trim()
  };

  setStatus('Sending text broadcast...');
  const result = await apiRequest('./broadcast', {
    method: 'POST',
    body: JSON.stringify(payload)
  });
  setStatus(`Text broadcast sent (status ${result.status}).`);
});

sendVoiceButton.addEventListener('click', async () => {
  const payload = {
    channel: Number(document.getElementById('voice-channel').value),
    source: document.getElementById('voice-source').value.trim(),
    url: document.getElementById('voice-url').value.trim(),
    volume: Number(document.getElementById('voice-volume').value)
  };

  setStatus('Sending voice broadcast...');
  const result = await apiRequest('./broadcast-voice', {
    method: 'POST',
    body: JSON.stringify(payload)
  });
  setStatus(`Voice broadcast sent (status ${result.status}).`);
});

sendForceButton.addEventListener('click', async () => {
  const payload = {
    playerId: Number(document.getElementById('force-player').value),
    channel: Number(document.getElementById('force-channel').value)
  };

  setStatus('Forcing channel...');
  const result = await apiRequest('./force-channel', {
    method: 'POST',
    body: JSON.stringify(payload)
  });
  setStatus(`Force channel request sent (status ${result.status}).`);
});
