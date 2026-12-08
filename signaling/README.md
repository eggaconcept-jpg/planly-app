# Worklio signaling relay

This Cloudflare Worker routes WebSocket connections to one SQLite-backed Durable Object per invitation room.

## Behavior

- A room allows up to 25 simultaneous participants.
- Project/workspace updates are broadcast to the other connected participants.
- The latest accepted workspace snapshot is persisted in the room's Durable Object SQLite storage.
- When a participant reconnects, the relay sends the latest stored snapshot even if no other participant is currently online.
- The app merges task and project records by stable IDs and update timestamps. The relay stores the latest snapshot, not a full revision history or an audit log.
- The current payload cap is 256 KB per workspace snapshot.
- File bytes are not included in workspace snapshots; task attachments are not a completed cross-device feature.

## Free-tier note

Cloudflare Durable Objects are available on the Workers Free plan with daily request, compute, and SQLite storage allowances. If a free-plan allowance is exceeded, further operations of that type fail until the allowance resets; this is not an unlimited capacity guarantee. Review current limits and usage in the Cloudflare dashboard before inviting large teams.

## Deploy

From this directory:

```bash
npx wrangler deploy
```

The Wrangler configuration declares the `ROOMS` Durable Object binding and the SQLite-backed `Room` migration. Keep the Worker and Durable Object migration deployed before relying on persistent shared-workspace snapshots.
