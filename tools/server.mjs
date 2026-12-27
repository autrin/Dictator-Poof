import { createServer } from "node:http";
import { createReadStream, readFileSync, readdirSync } from "node:fs";
import { gzipSync } from "node:zlib";
import { extname } from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL(".", import.meta.url));
const files = new Set(readdirSync(root).filter(name =>
  /^index[.][a-z0-9.]+$/.test(name) || ["source.zip", "licenses.txt"].includes(name)));
const types = {".html":"text/html; charset=utf-8", ".wasm":"application/wasm",
  ".js":"text/javascript", ".png":"image/png", ".txt":"text/plain", ".zip":"application/zip"};
const page = readFileSync(root + "index.html", "utf8").replace("<head>",
  `<head><script>
window.Sarv = {
  failures: 0,
  async send(body) {
    if (this.busy) return;
    this.busy = true;
    const session = JSON.parse(body)[1];
    try {
      const response = await fetch("/visit", {method: "POST", body, credentials: "omit",
        headers: {"Content-Type": "application/json"}, signal: AbortSignal.timeout(15000)});
      if (response.status === 429) return;
      if (!response.ok) {
        this.pose = "error";
        return;
      }
      this.pose = await response.text();
      this.failures = 0;
    } catch {
      if (++this.failures >= 3) this.pose = "error";
    } finally {
      this.session = session;
      this.busy = false;
    }
  }
};
</script>`);
const compressed = new Map(["index.wasm", "index.pck", "index.js"].map(name =>
  [name, gzipSync(readFileSync(root + name), {level: 4})]));
const rooms = new Map();
const token = value => typeof value === "string" && /^[a-f0-9]{32}$/.test(value);

setInterval(() => {
  for (const [key, room] of rooms) {
    for (const [id, peer] of room) if (Date.now() - peer.time > 20000) room.delete(id);
    if (!room.size) rooms.delete(key);
  }
}, 2000).unref();

function exchange(body, res) {
  const fail = code => res.writeHead(code).end();
  let data;
  try { data = JSON.parse(body); } catch { return fail(400); }
  if (!Array.isArray(data) || data.length !== 6) return fail(400);
  const [key, id, x, y, z, yaw] = data;
  if (!token(key) || !token(id) || ![x,y,z,yaw].every(Number.isFinite) ||
      x < -68 || x > 23 || y < -2 || y > 10 || z < -52 || z > 12 || Math.abs(yaw) > 7)
    return fail(400);
  if (!rooms.has(key) && rooms.size >= 200) return fail(503);
  const room = rooms.get(key) ?? new Map();
  if (!room.has(id) && room.size >= 2) return fail(409);
  const prior = room.get(id);
  if (prior && Date.now() - prior.time < 60) return fail(429);
  rooms.set(key, room);
  room.set(id, {time:Date.now(), pose:[x,y,z,yaw]});
  const other = Array.from(room.keys()).find(peer => peer !== id);
  res.writeHead(200, {"Content-Type":"application/json"}).end(JSON.stringify(room.get(other)?.pose ?? []));
}

createServer({requestTimeout:10000}, (req, res) => {
  res.setHeader("Cache-Control", "no-store");
  res.setHeader("Referrer-Policy", "no-referrer");
  if (req.url === "/visit" && req.method === "POST") {
    if (req.headers["content-type"] !== "application/json" ||
        !(Number(req.headers["content-length"]) <= 256)) return res.writeHead(400).end();
    let body = "";
    req.on("data", chunk => body += chunk);
    req.on("end", () => exchange(body, res));
    return;
  }
  const name = req.url === "/" ? "index.html" : req.url.slice(1);
  if (!files.has(name) || req.method !== "GET") return res.writeHead(404).end();
  res.setHeader("Content-Type", types[extname(name)] ?? "application/octet-stream");
  if (name === "index.html") return res.end(page);
  if (compressed.has(name) && /\bgzip\b/.test(req.headers["accept-encoding"] || "")) {
    res.setHeader("Content-Encoding", "gzip");
    res.setHeader("Vary", "Accept-Encoding");
    return res.end(compressed.get(name));
  }
  createReadStream(root + name).on("error", () => res.destroy()).pipe(res);
}).listen(Number(process.env.PORT || 8080), process.env.HOST || "127.0.0.1", () => console.log("Ready"));
