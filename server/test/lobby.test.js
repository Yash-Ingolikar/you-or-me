// Run with: npm test  (starts the lobby locally with wrangler dev, then plays both sides)
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { after, before, test } from "node:test";
import { addressKey, allowed } from "../src/checks.js";

const PORT = 8799;
const BASE = `ws://127.0.0.1:${PORT}`;
let dev;

before(async () => {
  dev = spawn("npx", ["wrangler", "dev", "--port", String(PORT)], { stdio: "ignore", detached: true });
  for (let i = 0; i < 120; i++) {
    try {
      if ((await fetch(`http://127.0.0.1:${PORT}/`)).ok) return;
    } catch {}
    await new Promise((r) => setTimeout(r, 500));
  }
  throw new Error("wrangler dev did not start");
});
after(() => process.kill(-dev.pid));

// Each test pretends to be its own internet address, so the limits do not mix.
function connect(path, ip, headers = {}) {
  const ws = new WebSocket(BASE + path, { headers: { "CF-Connecting-IP": ip, ...headers } });
  const got = [];
  const waiting = [];
  ws.onmessage = (e) => (waiting.length ? waiting.shift()(JSON.parse(e.data)) : got.push(JSON.parse(e.data)));
  ws.next = () =>
    got.length
      ? Promise.resolve(got.shift())
      : new Promise((ok, no) => {
          const t = setTimeout(() => no(new Error("no message")), 3000);
          waiting.push((m) => (clearTimeout(t), ok(m)));
        });
  ws.closed = new Promise((r) => (ws.onclose = r));
  ws.onerror = () => {};
  return ws;
}

async function room(ip) {
  const host = connect("/host", ip);
  const { type, code } = await host.next();
  assert.equal(type, "code");
  const join = connect(`/join/${code.toLowerCase()}`, ip);
  assert.deepEqual(await join.next(), { type: "joined", code });
  assert.deepEqual(await host.next(), { type: "peer_joined" });
  return { host, join, code };
}

test("host and partner exchange offer, answer and candidates", async () => {
  const { host, join, code } = await room("10.0.0.1");
  assert.match(code, /^[A-HJ-NP-Z2-9]{6}$/);
  const offer = { type: "offer", sdp: "o" };
  const answer = { type: "answer", sdp: "a" };
  const ice = { type: "ice", mid: "0", index: 0, name: "candidate" };
  host.send(JSON.stringify(offer));
  assert.deepEqual(await join.next(), offer);
  join.send(JSON.stringify(answer));
  assert.deepEqual(await host.next(), answer);
  join.send(JSON.stringify(ice));
  assert.deepEqual(await host.next(), ice);
  join.close();
  assert.deepEqual(await host.next(), { type: "peer_left" });
  host.close();
});

test("a partner cannot fake lobby messages or send junk", async () => {
  const { host, join } = await room("10.0.0.2");
  for (const bad of ['{"type":"code","code":"HACKED"}', '{"type":"peer_joined"}', '{"type":"offer","sdp":"x"}',
    '{"type":"answer"}', '{"type":"ice","mid":1,"index":"x","name":{}}', "null", "not json",
    JSON.stringify({ type: "answer", sdp: "x".repeat(20000) })]) join.send(bad);
  join.send('{"type":"answer","sdp":"real"}');
  assert.deepEqual(await host.next(), { type: "answer", sdp: "real" });
  host.close();
  join.close();
});

test("wrong code and full room are refused", async () => {
  assert.deepEqual(await connect("/join/ZZZZZZ", "10.0.0.3").next(), { type: "error", reason: "no_room" });
  const { host, join, code } = await room("10.0.0.3");
  assert.deepEqual(await connect(`/join/${code}`, "10.0.0.3").next(), { type: "error", reason: "room_full" });
  host.close();
  join.close();
});

test("a flood of messages closes the connection", async () => {
  const { host, join } = await room("10.0.0.4");
  for (let i = 0; i < 205; i++) join.send("junk");
  assert.equal((await join.closed).code, 1008);
  host.close();
});

test("one address cannot keep opening rooms or guessing codes", async () => {
  const first = async (path) => {
    const seen = [];
    for (let i = 0; i < 40; i++) {
      const ws = connect(path, "10.0.0.5");
      seen.push((await ws.next()).reason ?? "ok");
      ws.close();
    }
    return seen;
  };
  const hosts = await first("/host");
  assert.equal(hosts[0], "ok");
  assert.ok(hosts.includes("too_many_tries"));
  const joins = await first("/join/YYYYYY");
  assert.equal(joins[0], "no_room");
  assert.ok(joins.includes("too_many_tries"));
  const other = connect("/host", "10.0.0.6");
  assert.equal((await other.next()).type, "code");
  other.close();
});

test("other websites cannot use the lobby", async () => {
  const ws = connect("/host", "10.0.0.7", { Origin: "https://example.com" });
  await assert.rejects(ws.next());
});

test("helpers", () => {
  assert.equal(addressKey("1.2.3.4"), "1.2.3.4");
  assert.equal(addressKey("2001:db8:1:2:aaaa::1"), addressKey("2001:0db8:1:2:bbbb:1:2:3"));
  assert.equal(addressKey("2001:db8::1"), "2001:db8:0:0");
  assert.equal(allowed("host", '{"type":"answer","sdp":"x"}'), false);
});
