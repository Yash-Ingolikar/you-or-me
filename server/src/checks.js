const MAX_MESSAGE = 16384; // characters; an offer is about 1000
const RELAYED = { host: ["offer", "ice"], join: ["answer", "ice"] };

// One home gets a whole /64 of IPv6 addresses, so count those together.
export function addressKey(ip) {
  if (!ip.includes(":")) return ip;
  const [head, tail] = ip.split("::");
  const groups = head ? head.split(":") : [];
  if (tail !== undefined) {
    const end = tail ? tail.split(":") : [];
    while (groups.length + end.length < 8) groups.push("0");
    groups.push(...end);
  }
  return groups.slice(0, 4).map((g) => parseInt(g, 16).toString(16)).join(":");
}

export function allowed(role, message) {
  if (typeof message !== "string" || message.length > MAX_MESSAGE) return false;
  let m;
  try {
    m = JSON.parse(message);
  } catch {
    return false;
  }
  if (m === null || typeof m !== "object" || !RELAYED[role].includes(m.type)) return false;
  if (m.type === "ice") {
    return typeof m.mid === "string" && Number.isInteger(m.index) && typeof m.name === "string";
  }
  return typeof m.sdp === "string";
}
