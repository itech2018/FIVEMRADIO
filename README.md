# FiveM Radio System

A simple radio system that uses FiveM's Mumble natives for channel control and volume.

## Commands
- `/radio [channel]` - Join a radio channel.
- `/radiooff` - Leave the radio channel.
- `/radiovol [0.0-1.0]` - Set radio volume.
- `/radiotoggle` - Toggle the radio on/off (default key: `~`).

## Configuration
Edit `config.lua` to set default channel, channel range, default volume, and external access settings.

## External Dispatch Access
External tools (dispatch consoles, mobile apps, etc.) can listen to channel membership and broadcast text or voice via HTTP.

1. Set `Config.ExternalAccess.Enabled = true` and change the `Token` in `config.lua`.
2. Use the HTTP endpoints (replace `{token}` with your token):

- `GET /fivemradio/channels?token={token}`
  - Returns a JSON map of channels to player IDs and names.
- `POST /fivemradio/broadcast?token={token}`
  - Body: `{ "channel": 1, "message": "Signal 100", "source": "Dispatch" }`
  - Sends a dispatch text message to all players on the channel.
- `POST /fivemradio/broadcast-voice?token={token}`
  - Body: `{ "channel": 1, "url": "https://example.com/dispatch.mp3", "source": "Dispatch", "volume": 0.7 }`
  - Plays an audio stream/file for all players on the channel.
- `POST /fivemradio/force-channel?token={token}`
  - Body: `{ "playerId": 12, "channel": 1 }`
  - Forces a player onto a channel (useful for dispatch-controlled listeners).

> Note: Voice broadcast expects a reachable audio URL (mp3/ogg). Players need the NUI audio to load the URL.

## Web Dispatch Panel
A lightweight web panel is available at `/fivemradio/panel` when `WebPanelEnabled` is true. It lets dispatch view channels and send text or voice broadcasts.

## Installation
1. Place this folder in your server's `resources` directory.
2. Add `ensure FIVEMRADIO` (or the folder name) to your `server.cfg`.
