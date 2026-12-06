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

    const room = url.pathname.replace(/^\/+|\/+$/g, "");
    if (!/^[A-Za-z0-9_-]{20,80}$/.test(room)) {
      return new Response("Invalid room code.", { status: 400 });
    }

    const id = env.ROOMS.idFromName(room);
    return env.ROOMS.get(id).fetch(request);
  },
};

export class Room {
  private sockets = new Set<WebSocket>();

  constructor(private state: DurableObjectState) {
    this.state.acceptWebSocket;
  }

  async fetch(request: Request): Promise<Response> {
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("WebSocket required.", { status: 426 });
    }
    const pair = new WebSocketPair();
    const client = pair[0];
    const server = pair[1];
    server.accept();
    this.sockets.add(server);
    server.addEventListener("message", (event) => {
      if (typeof event.data !== "string" || event.data.length > 32_000) {
        server.close(1009, "Message too large");
        this.sockets.delete(server);
        return;
      }
      // Relay signaling packets only. Project data is never written to Durable Object storage.
      for (const peer of this.sockets) {
        if (peer !== server && peer.readyState === WebSocket.READY_STATE_OPEN) {
          try { peer.send(event.data); } catch { this.sockets.delete(peer); }
        }
      }
    });
    const remove = () => this.sockets.delete(server);
    server.addEventListener("close", remove);
    server.addEventListener("error", remove);
    return new Response(null, { status: 101, webSocket: client });
  }
}
