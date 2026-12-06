# Planly ephemeral signaling service

This Cloudflare Worker is only a WebRTC signaling relay. It forwards offer/answer/ICE packets between currently connected devices in the same room.

## Privacy and data model

- Planly project names, tasks, participant profiles, and task history are not written to a database by this Worker.
- The Worker does not persist room contents or signaling messages.
- A temporary peer identifier is attached to each active WebSocket so a newly joined device can identify peers already in the room.
- Messages are forwarded only to currently connected WebSocket peers.
- When the last participant disconnects, there is no project copy to recover from this service. Each device keeps its own SQLite copy.
- Anyone with the invitation secret can attempt to join that room. Treat invitation links like passwords and share them only with intended participants.

## Deploy from GitHub Actions (mobile-friendly)

1. Create a free Cloudflare account and open **Workers & Pages**.
2. In Cloudflare, create an API token with permission to edit Workers Scripts for the account. Do not send this token in chat.
3. In the GitHub repository, open **Settings → Secrets and variables → Actions** and add:
   - `CLOUDFLARE_API_TOKEN` – the API token from Cloudflare.
   - `CLOUDFLARE_ACCOUNT_ID` – the account ID shown in Cloudflare.
4. Open the repository's **Actions** tab.
5. Select **Deploy Planly signaling** and tap **Run workflow**.
6. When the run succeeds, open Cloudflare Workers & Pages and copy the Worker URL. It should look like `https://planly-signaling.<your-subdomain>.workers.dev`.
7. In Planly, open **Shared → Connection settings** and save that HTTPS address. Invitation links will carry the signaling address to the invited device.

The repository includes `.github/workflows/deploy-signaling.yml` for this deployment. Cloudflare's free Durable Objects allowance is subject to provider limits and can change; verify current quotas before commercial launch.

## Local CLI alternative

From this folder run `npx wrangler login`, then `npx wrangler deploy`.

## Connectivity

WebRTC uses direct peer-to-peer data channels where possible. This initial configuration includes public STUN servers but no TURN credentials. Some mobile networks, symmetric NATs, or restrictive firewalls may block direct connections. A TURN relay may be needed for reliable connectivity on those networks; it relays encrypted packets and may have separate quotas or charges.

The Worker is signaling only. It does not store or back up project content. A participant must be online for another device to obtain that participant's latest changes; each device otherwise retains its own local copy.
