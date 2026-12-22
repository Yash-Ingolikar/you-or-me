// You or Me? lobby. One Durable Object per room code; it only relays signalling messages
// (WebRTC offer, answer, ICE candidates) between the host and the partner. Game traffic goes
// directly PC to PC over WebRTC and never touches this Worker.
//   wss://<worker>/host         -> {"type":"code","code":"K7QXMP"}
//   wss://<worker>/join/K7QXMP  -> {"type":"joined"} (host gets {"type":"peer_joined"})
//   an offer, answer or ICE candidate is passed to the other player; anything else is dropped.
//
// Anyone can reach this address, so it trusts nothing it is sent: each internet address may only
// open a few rooms a minute, only the messages the game needs go through, every connection has a
// message allowance, and every room closes after an hour. It stores and logs nothing about players.
import { addressKey, allowed } from "./checks.js";

const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // no 0/O or 1/I
const CODE_LENGTH = 6; // 32^6 = about a billion codes

const MAX_MESSAGES = 200; // per connection; joining takes about 10
const ROOM_MS = 60 * 60 * 1000;

function newCode() {
  const bytes = crypto.getRandomValues(new Uint8Array(CODE_LENGTH));
  return [...bytes].map((b) => ALPHABET[b % ALPHABET.length]).join("");
}

// The game reads {"type":"error"} messages, so a refusal is a short WebSocket that says why.
function refuse(reason) {
  const [client, server] = Object.values(new WebSocketPair());
  server.accept();
  server.send(JSON.stringify({ type: "error", reason }));
  server.close(1000, reason);
  return new Response(null, { status: 101, webSocket: client });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") {
      return new Response("You or Me? lobby is running.", { status: 200 });
    }
    // Browsers always send Origin and the game never does: no other website can use this lobby.
    if (request.headers.has("Origin")) return new Response("Forbidden", { status: 403 });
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
    const limiter = role === "host" ? env.HOST_LIMIT : env.JOIN_LIMIT;
    const { success } = await limiter.limit({ key: addressKey(request.headers.get("CF-Connecting-IP") ?? "") });
    if (!success) return refuse("too_many_tries");
    const inner = new URL(request.url);
    inner.search = "";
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
    const hosts = this.open("host");
    const joiners = this.open("join");
    if (role === "host" && hosts.length > 0) return refuse("code_taken");
    if (role === "join" && hosts.length === 0) return refuse("no_room");
    if (role === "join" && joiners.length > 0) return refuse("room_full");
    const [client, server] = Object.values(new WebSocketPair());
    this.state.acceptWebSocket(server, [role]);
    server.serializeAttachment({ role, count: 0 });
    if (role === "host") {
      server.send(JSON.stringify({ type: "code", code }));
      await this.state.storage.setAlarm(Date.now() + ROOM_MS);
    } else {
      server.send(JSON.stringify({ type: "joined", code }));
      for (const h of hosts) h.send(JSON.stringify({ type: "peer_joined" }));
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  // Only live connections: sending on one that is already closing throws.
  open(role) {
    return this.state.getWebSockets(role).filter((ws) => ws.readyState === WebSocket.READY_STATE_OPEN);
  }

  other(ws) {
    return this.open(this.state.getTags(ws).includes("host") ? "join" : "host");
  }

  webSocketMessage(ws, message) {
    const me = ws.deserializeAttachment();
    me.count += 1;
    ws.serializeAttachment(me);
    if (me.count > MAX_MESSAGES) {
      ws.close(1008, "too many messages");
      this.left(ws);
      return;
    }
    if (!allowed(me.role, message)) return;
    for (const o of this.other(ws)) o.send(message);
  }

  webSocketClose(ws) {
    ws.close();
    this.left(ws);
  }

  webSocketError(ws) {
    this.left(ws);
  }

  left(ws) {
    for (const o of this.other(ws)) o.send(JSON.stringify({ type: "peer_left" }));
  }

  // An hour after the room opened. A pair that is already playing does not need the lobby any more,
  // so they are let go silently; a host still waiting is told to make a new room.
  async alarm() {
    const waiting = this.open("join").length === 0;
    for (const ws of this.open()) {
      if (waiting) ws.send(JSON.stringify({ type: "error", reason: "room_expired" }));
      ws.close(1000, "room expired");
    }
  }
}
