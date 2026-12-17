// You or Me? lobby. One Durable Object per room code; it only relays signalling messages
// (WebRTC offer, answer, ICE candidates) between the host and the partner. Game traffic goes
// directly PC to PC over WebRTC and never touches this Worker.
//   wss://<worker>/host        -> {"type":"code","code":"K7QXM"}
//   wss://<worker>/join/K7QXM  -> {"type":"joined"} (host gets {"type":"peer_joined"})
//   any other message is passed to the other player as-is.
const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // no 0/O or 1/I

function newCode() {
  const bytes = crypto.getRandomValues(new Uint8Array(5));
  return [...bytes].map((b) => ALPHABET[b % ALPHABET.length]).join("");
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.headers.get("Upgrade") !== "websocket") {
      return new Response("You or Me? lobby is running.", { status: 200 });
    }
    let role, code;
    const join = url.pathname.match(/^\/join\/([A-Za-z0-9]{4,8})$/);
    if (url.pathname === "/host") {
      role = "host";
      code = newCode();
    } else if (join) {
      role = "join";
      code = join[1].toUpperCase();
    } else {
      return new Response("Not found", { status: 404 });
    }
    const inner = new URL(request.url);
    inner.searchParams.set("role", role);
    inner.searchParams.set("code", code);
    return env.ROOMS.get(env.ROOMS.idFromName(code)).fetch(new Request(inner, request));
  },
};

export class Room {
  constructor(state) {
    this.state = state;
  }

  async fetch(request) {
    const url = new URL(request.url);
    const role = url.searchParams.get("role");
    const code = url.searchParams.get("code");
    const [client, server] = Object.values(new WebSocketPair());
    const hosts = this.state.getWebSockets("host");
    const joiners = this.state.getWebSockets("join");
    let error = null;
    if (role === "host" && hosts.length > 0) error = "code_taken";
    if (role === "join" && hosts.length === 0) error = "no_room";
    if (role === "join" && joiners.length > 0) error = "room_full";
    if (error) {
      server.accept();
      server.send(JSON.stringify({ type: "error", reason: error }));
      server.close(1000, error);
      return new Response(null, { status: 101, webSocket: client });
    }
    this.state.acceptWebSocket(server, [role]);
    if (role === "host") {
      server.send(JSON.stringify({ type: "code", code }));
    } else {
      server.send(JSON.stringify({ type: "joined", code }));
      for (const h of hosts) h.send(JSON.stringify({ type: "peer_joined" }));
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  other(ws) {
    return this.state.getWebSockets(this.state.getTags(ws).includes("host") ? "join" : "host");
  }

  webSocketMessage(ws, message) {
    if (typeof message !== "string" || message.length > 16384) return;
    for (const o of this.other(ws)) o.send(message);
  }

  webSocketClose(ws) {
    for (const o of this.other(ws)) o.send(JSON.stringify({ type: "peer_left" }));
  }
}
