export interface Env {
  ROOMS: DurableObjectNamespace;
}

const MAX_ROOM_PARTICIPANTS = 25;
const MAX_SIGNAL_PACKET_BYTES = 32_000;
const MAX_PROJECT_PACKET_BYTES = 256_000;
const ROOM_CODE_PATTERN = /^[A-Za-z0-9_-]{20,80}$/;
const PEER_ID_PATTERN = /^[A-Za-z0-9-]{16,64}$/;

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname === "/health") {
      return Response.json({
        service: "worklio-signaling",
        status: "ok",
        storesProjectData: true,
        transport: "durable-websocket-relay",
        maxRoomParticipants: MAX_ROOM_PARTICIPANTS,
        maxProjectPacketBytes: MAX_PROJECT_PACKET_BYTES,
      });
    }
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("Worklio relay endpoint. WebSocket upgrade required.", { status: 426 });
    }

    const room = url.pathname.split("/").filter(Boolean).join("");
    if (!ROOM_CODE_PATTERN.test(room)) {
      return new Response("Invalid room code.", { status: 400 });
    }

    const id = env.ROOMS.idFromName(room);
    return env.ROOMS.get(id).fetch(request);
  },
};

export class Room {
  constructor(private state: DurableObjectState) {}

  async fetch(request: Request): Promise<Response> {
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("WebSocket required.", { status: 426 });
    }

    // Durable Object requests are serialized, so admission and socket acceptance
    // happen atomically for this room. Closed sockets are ignored.
    const activeSockets = this.state.getWebSockets()
      .filter((socket) => socket.readyState === WebSocket.OPEN);
    if (activeSockets.length >= MAX_ROOM_PARTICIPANTS) {
      return new Response("This Worklio team already has 25 connected participants.", {
        status: 429,
        headers: { "Retry-After": "30" },
      });
    }

    const pair = new WebSocketPair();
    const client = pair[0];
    const server = pair[1];
    this.state.acceptWebSocket(server);
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(sender: WebSocket, message: string | ArrayBuffer): Promise<void> {
    if (typeof message !== "string" || message.length > MAX_PROJECT_PACKET_BYTES) {
      sender.close(1009, "Invalid or oversized relay packet");
      return;
    }

    let packet: Record<string, unknown>;
    try {
      packet = JSON.parse(message) as Record<string, unknown>;
    } catch {
      sender.close(1003, "Invalid relay packet");
      return;
    }

    const peers = this.state.getWebSockets();
    const senderAttachment = sender.deserializeAttachment() as { peerId?: string } | null;

    if (packet.type === "hello") {
      if (typeof packet.from !== "string" || !PEER_ID_PATTERN.test(packet.from)) {
        sender.close(1008, "Invalid peer identifier");
        return;
      }
      if (senderAttachment?.peerId && senderAttachment.peerId !== packet.from) {
        sender.close(1008, "Peer identifier cannot be changed");
        return;
      }
      sender.serializeAttachment({ peerId: packet.from });

      // Notify the new participant about connected peers.
      for (const peer of peers) {
        if (peer === sender || peer.readyState !== WebSocket.OPEN) continue;
        const attachment = peer.deserializeAttachment() as { peerId?: string } | null;
        if (attachment?.peerId) {
          try {
            sender.send(JSON.stringify({ type: "peer-present", from: attachment.peerId }));
          } catch {
            try { peer.close(1011, "Relay error"); } catch {}
          }
        }
      }

      // Restore the last accepted snapshot before allowing the joining client
      // to publish anything. WebSocket preserves this message order.
      const savedSnapshot = await this.state.storage.get<Record<string, unknown>>("workspace_snapshot");
      if (savedSnapshot && sender.readyState === WebSocket.OPEN) {
        try {
          sender.send(JSON.stringify({
            type: "project-update",
            from: "worklio-relay",
            snapshot: savedSnapshot,
          }));
        } catch {
          try { sender.close(1011, "Unable to restore workspace snapshot"); } catch {}
          return;
        }
      }

      // Sent even for a brand-new room with no saved snapshot. New clients
      // publish their initial state only after receiving this packet.
      if (sender.readyState === WebSocket.OPEN) {
        try {
          sender.send(JSON.stringify({ type: "room-ready", from: "worklio-relay" }));
        } catch {
          try { sender.close(1011, "Unable to complete room handshake"); } catch {}
          return;
        }
      }
    } else {
      const senderId = senderAttachment?.peerId;
      if (!senderId || packet.from !== senderId) {
        sender.close(1008, "Send hello before relaying");
        return;
      }

      if (packet.type === "project-update") {
        if (typeof packet.snapshot !== "object" || packet.snapshot === null || Array.isArray(packet.snapshot)) {
          sender.close(1008, "Invalid project update");
          return;
        }
        const snapshotBytes = new TextEncoder().encode(JSON.stringify(packet.snapshot)).byteLength;
        if (snapshotBytes > MAX_PROJECT_PACKET_BYTES) {
          sender.close(1009, "Project update is too large");
          return;
        }
        // Persist the latest workspace snapshot in this room's SQLite-backed
        // Durable Object storage. This is bounded by the existing packet cap.
        await this.state.storage.put("workspace_snapshot", packet.snapshot);
      } else {
        // Keep legacy WebRTC signaling available to already-installed builds.
        if (!["offer", "answer", "ice"].includes(String(packet.type))) {
          sender.close(1008, "Unsupported relay packet");
          return;
        }
        if (message.length > MAX_SIGNAL_PACKET_BYTES) {
          sender.close(1009, "Signaling packet is too large");
          return;
        }
        if (typeof packet.to !== "string" || !PEER_ID_PATTERN.test(packet.to)) {
          sender.close(1008, "A valid recipient is required");
          return;
        }
      }
    }

    // Project updates are broadcast only to other members of this room.
    // Legacy SDP/ICE messages remain targeted to their intended recipient.
    for (const peer of peers) {
      if (peer === sender || peer.readyState !== WebSocket.OPEN) continue;
      const attachment = peer.deserializeAttachment() as { peerId?: string } | null;
      const isHello = packet.type === "hello";
      const isProjectUpdate = packet.type === "project-update";

      if (isProjectUpdate || isHello) {
        if (!attachment?.peerId) continue;
      } else if (attachment?.peerId !== packet.to) {
        continue;
      }

      try {
        if (isHello) {
          // Keep the original announcement for older app versions using WebRTC.
          peer.send(message);
          if (typeof packet.from === "string") {
            peer.send(JSON.stringify({ type: "peer-joined", from: packet.from }));
          }
        } else {
          peer.send(message);
        }
      } catch {
        try { peer.close(1011, "Relay error"); } catch {}
      }
    }
  }

  webSocketClose(socket: WebSocket): void {
    try { socket.close(); } catch {}
  }

  webSocketError(socket: WebSocket): void {
    try { socket.close(1011, "Socket error"); } catch {}
  }
}
