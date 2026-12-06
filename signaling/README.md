# Planly ephemeral signaling service

This Cloudflare Worker is only a WebRTC signaling relay. It forwards offer/answer/ICE packets between currently connected devices in the same room.

## Privacy and data model

- No project, task, participant profile, or task history is written to a database.
- The Worker does not persist room contents or signaling messages.
- Messages are forwarded only to currently connected WebSocket peers.
- When the last participant disconnects, there is no project copy to recover from this service. Each device keeps its own SQLite copy.
- Anyone with the invitation secret can attempt to join that room. Treat invitation links like passwords and revoke/rotate them if shared unintentionally.

## Deploy

1. Create a Cloudflare account and install Wrangler.
2. From this folder run `npx wrangler login`.
3. Run `npx wrangler deploy`.
4. Copy the Worker HTTPS URL; the app converts it to WSS for signaling.
5. Check `/health` on the deployed URL.

Cloudflare plan quotas and pricing can change. Confirm the current allowance before public/commercial launch. This Worker is source code only until deployed to an account.

## Important connectivity limitation

WebRTC uses direct peer-to-peer data channels where possible. Some mobile networks and restrictive routers require a TURN relay. A STUN-only setup cannot guarantee a connection on every network. A TURN service may have separate quotas or charges. The signaling Worker does not store project data.
