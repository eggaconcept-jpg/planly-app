export interface Env {
  ROOMS: DurableObjectNamespace;
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname === "/health") {
      return Response.json({ service: "planly-signaling", status: "ok", storesProjectData: false });
    }
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("Planly signaling endpoint. WebSocket upgrade required.", { status: 426 });
    }

    const room = url.pathname.replace(/^\\/+|\\/+$/g, "");
    if (!/^[A-Za-z0-9_-]{20,80}$/.test(room)) {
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
    const pair = new WebSocketPair();
    const client = pair[0];
    const server = pair[1];
    this.state.acceptWebSocket(server);
    return new Response(null, { status: 101, webSocket: client });
  }

  webSocketMessage(sender: WebSocket, message: string | ArrayBuffer): void {
    if (typeof message !== "string" || message.length > 32_000) {
      sender.close(1009, "Invalid or oversized signaling packet");
      return;
    }

    let packet: Record<string, unknown>;
    try {
      packet = JSON.parse(message) as Record<string, unknown>;
    } catch {
      sender.close(1003, "Invalid signaling packet");
      return;
    }

    const peers = this.state.getWebSockets();
    if (packet.type === "hello" && typeof packet.from === "string") {
      // Keep only a peer identifier as an ephemeral WebSocket attachment.
      sender.serializeAttachment({ peerId: packet.from });
      // Tell the joining device about currently connected peers so mesh setup
      // also works when those peers joined before it.
      for (const peer of peers) {
        if (peer === sender || peer.readyState !== WebSocket.READY_STATE_OPEN) continue;
        const attachment = peer.deserializeAttachment() as { peerId?: string } | null;
        if (attachment?.peerId) {
          sender.send(JSON.stringify({ type: "peer-present", from: attachment.peerId }));
        }
      }
    }

    // Relay only transient signaling packets; never persist messages or project content.
    for (const peer of peers) {
      if (peer !== sender && peer.readyState === WebSocket.READY_STATE_OPEN) {
        try {
          peer.send(message);
        } catch {
          try { peer.close(1011, "Relay error"); } catch {}
        }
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
