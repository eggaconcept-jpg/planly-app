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
    // Only relay transient WebRTC signaling. Never persist messages or project content.
    for (const peer of this.state.getWebSockets()) {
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
