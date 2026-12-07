# Worklio ephemeral signaling service

This Cloudflare Worker is an ephemeral WebSocket relay for Worklio shared projects. It broadcasts project snapshots to currently connected devices in the same room. It also retains targeted offer/answer/ICE forwarding for older app builds.

## Capacity target

- A room accepts up to **25 connected devices**. Additional connections receive HTTP 429 until a participant disconnects.
- This is a per-room admission limit, not a guarantee that 25 devices will connect successfully under every network condition.
- Current app builds use one WebSocket connection per participant for project updates instead of a full peer-to-peer mesh.
- Project snapshots are limited to 256 KB per update. Very large projects may need pagination or smaller incremental updates.
- The 25-person limit is a configured ceiling, not a validated performance guarantee; test with real devices and varied networks before launch.
- The target of 10,000 total app users means users distributed across many separate rooms. It is not a tested concurrency or capacity guarantee. Cloudflare plan quotas, signaling traffic, and device/network limits still apply.

## Privacy and data model

- Worklio project names, tasks, participant profiles, and task history are not written to a database by this Worker.
- The Worker does not persist room contents, project snapshots, or signaling messages.
- Project snapshots pass through the Cloudflare Worker in transit and are broadcast only to other connected members of the same room. Use the app only with participants you trust.
- A temporary peer identifier is attached to each active WebSocket so a newly joined device can identify peers already in the room.
- Legacy SDP/ICE signaling packets are forwarded only to their intended recipient.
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

## Connectivity and synchronization

Current builds use a secure WebSocket connection (WSS) to transmit project snapshots through the Worker. This avoids creating a separate direct connection between every pair of phones. The Worker relays updates but does not keep a durable copy or provide offline synchronization.

A participant must be online for another device to receive that participant's latest changes. Each device otherwise retains its own SQLite copy. If all participants disconnect, there is no server-side project backup. The Worker cannot guarantee conflict-free editing when several people change the same task simultaneously; real-device and concurrent-edit testing is required.
