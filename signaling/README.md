# Worklio ephemeral signaling service

This Cloudflare Worker is a WebRTC signaling relay for Worklio shared projects. It forwards offer/answer/ICE packets between currently connected devices in the same room.

## Capacity target

- A room accepts up to **20 connected devices**. Additional connections receive HTTP 429 until a participant disconnects.
- This is a per-room admission limit, not a guarantee that 20 devices will connect successfully on every mobile network.
- The WebRTC implementation currently uses a peer-to-peer mesh. Each device may maintain up to 19 peer connections in a full 20-person room; this must be validated on real devices and varied networks before claiming reliable 20-person collaboration.
- The target of 10,000 total app users means users distributed across many separate rooms. It is not a tested concurrency or capacity guarantee. Cloudflare plan quotas, signaling traffic, and device/network limits still apply.

## Privacy and data model

- Worklio project names, tasks, participant profiles, and task history are not written to a database by this Worker.
- The Worker does not persist room contents or signaling messages.
- A temporary peer identifier is attached to each active WebSocket so a newly joined device can identify peers already in the room.
- SDP/ICE signaling packets are forwarded only to their intended recipient. Join announcements are sent to the room.
- When the last participant disconnects, there is no project copy to recover from this service. Each device keeps its own SQLite copy.
- Anyone with the invitation secret can attempt to join that room. Treat invitation links like passwords and share them only with intended participants.

## Deploy from GitHub Actions (mobile-friendly)

1. Create a Cloudflare account and open **Workers & Pages**.
2. In Cloudflare, create an API token with permission to edit Workers Scripts for the account. Do not send this token in chat.
3. In the GitHub repository, open **Settings → Secrets and variables → Actions** and add:
   - `CLOUDFLARE_API_TOKEN` – the API token from Cloudflare.
   - `CLOUDFLARE_ACCOUNT_ID` – the account ID shown in Cloudflare.
4. Open the repository's **Actions** tab.
5. Select **Deploy Planly signaling** and tap **Run workflow**.
6. When the run succeeds, open Cloudflare Workers & Pages and copy the Worker URL. It should look like `https://planly-signaling.<your-subdomain>.workers.dev`.
7. In Worklio, open **Shared → Connection settings** and save that HTTPS address. Invitation links will carry the signaling address to the invited device.

The repository includes `.github/workflows/deploy-signaling.yml` for this deployment. The Worker is designed to fit a free-tier deployment, but actual free usage depends on Cloudflare's current plan quotas and account eligibility. Check the current limits before launch; this project cannot guarantee unlimited free usage.

## Local CLI alternative

From this folder run `npx wrangler login`, then `npx wrangler deploy`.

## Connectivity

WebRTC uses direct peer-to-peer data channels where possible. This initial configuration includes public STUN servers but no TURN credentials. Some mobile networks, symmetric NATs, or restrictive firewalls may block direct connections. A TURN relay may be needed for reliable connectivity on those networks; it relays encrypted packets and may have separate quotas or charges.

The Worker is signaling only. It does not store or back up project content. A participant must be online for another device to obtain that participant's latest changes; each device otherwise retains its own local copy.
