// Dev link: a tiny localhost command channel into a running Studio playtest.
//
// The game (Studio only, see ServerScriptService/Server/DevService.luau) long-polls this server
// for structured test commands and posts results back. Nothing here exists in live servers.
//
//   node tools/devlink.js serve                       run the daemon (keep it running)
//   node tools/devlink.js send <server|client> <cmd> [args...]   run a command, print the result
//   node tools/devlink.js status                      is the daemon up / is a playtest polling?
//
// Examples:
//   node tools/devlink.js send server energy 1
//   node tools/devlink.js send client cam 0 30 40 0 5 -100
//   node tools/devlink.js send client tap 30

const http = require("http");
const fs = require("fs");
const path = require("path");

// 38917, or DEVLINK_PORT for a second build's own daemon (its place sets the Workspace attribute DevLinkPort).
const PORT = Number(process.env.DEVLINK_PORT) || 38917;
const HOST = "127.0.0.1";

function serve() {
  let queue = [];
  let waiters = []; // pending long-polls from the game
  const results = new Map(); // id -> resolve
  let nextId = 1;
  let lastPoll = 0;

  function flush() {
    if (queue.length === 0 || waiters.length === 0) return;
    const res = waiters.shift();
    const batch = queue;
    queue = [];
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(JSON.stringify(batch));
  }

  function readBody(req) {
    return new Promise((resolve) => {
      let body = "";
      req.on("data", (c) => (body += c));
      req.on("end", () => resolve(body));
    });
  }

  const server = http.createServer(async (req, res) => {
    const url = req.url.split("?")[0];
    if (req.method === "GET" && url === "/poll") {
      lastPoll = Date.now();
      waiters.push(res);
      const timer = setTimeout(() => {
        const index = waiters.indexOf(res);
        if (index >= 0) {
          waiters.splice(index, 1);
          res.writeHead(200, { "Content-Type": "application/json" });
          res.end("[]");
        }
      }, 12000);
      res.on("close", () => {
        clearTimeout(timer);
        const index = waiters.indexOf(res);
        if (index >= 0) waiters.splice(index, 1);
      });
      flush();
    } else if (req.method === "POST" && url === "/result") {
      const body = await readBody(req);
      try {
        const data = JSON.parse(body);
        const resolve = results.get(data.id);
        if (resolve) {
          results.delete(data.id);
          resolve(data);
        }
      } catch {
        /* ignore */
      }
      res.writeHead(200);
      res.end("ok");
    } else if (req.method === "POST" && url === "/push") {
      const body = await readBody(req);
      let command;
      try {
        command = JSON.parse(body);
      } catch {
        res.writeHead(400);
        res.end(JSON.stringify({ ok: false, value: "bad json" }));
        return;
      }
      command.id = nextId++;
      const waitMs = command.timeout || 20000;
      const done = new Promise((resolve) => {
        results.set(command.id, resolve);
        setTimeout(() => {
          if (results.has(command.id)) {
            results.delete(command.id);
            resolve({ ok: false, value: "timeout: no playtest answered (is the game running?)" });
          }
        }, waitMs);
      });
      queue.push(command);
      flush();
      const result = await done;
      res.writeHead(200, { "Content-Type": "application/json" });
      res.end(JSON.stringify(result));
    } else if (req.method === "GET" && url === "/file") {
      // The animation lab reloads data modules from disk into a running playtest (lab command:
      // reload). Only files inside this repository, and this server only listens on localhost.
      const root = path.resolve(__dirname, "..");
      const wanted = new URL(req.url, "http://localhost").searchParams.get("path") || "";
      const file = path.resolve(root, wanted);
      if (!file.startsWith(root + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
        res.writeHead(404, { "Content-Type": "text/plain" });
        res.end("no such file in the repository: " + wanted);
      } else {
        res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
        res.end(fs.readFileSync(file, "utf8"));
      }
    } else if (req.method === "GET" && url === "/status") {
      res.writeHead(200, { "Content-Type": "application/json" });
      res.end(JSON.stringify({ up: true, gamePolling: Date.now() - lastPoll < 15000, queued: queue.length }));
    } else {
      res.writeHead(404);
      res.end();
    }
  });
  server.listen(PORT, HOST, () => console.log(`[devlink] listening on http://${HOST}:${PORT}`));
}

function post(path, payload) {
  return new Promise((resolve, reject) => {
    const data = JSON.stringify(payload);
    const req = http.request({ host: HOST, port: PORT, path, method: "POST", headers: { "Content-Type": "application/json", "Content-Length": Buffer.byteLength(data) } }, (res) => {
      let body = "";
      res.on("data", (c) => (body += c));
      res.on("end", () => resolve(body));
    });
    req.on("error", reject);
    req.write(data);
    req.end();
  });
}

function get(path) {
  return new Promise((resolve, reject) => {
    http
      .get({ host: HOST, port: PORT, path }, (res) => {
        let body = "";
        res.on("data", (c) => (body += c));
        res.on("end", () => resolve(body));
      })
      .on("error", reject);
  });
}

function parseArg(text) {
  if (text === "true") return true;
  if (text === "false") return false;
  if (text !== "" && !isNaN(Number(text))) return Number(text);
  return text;
}

async function main() {
  const [mode, target, cmd, ...rest] = process.argv.slice(2);
  if (mode === "serve") {
    serve();
  } else if (mode === "send") {
    try {
      const body = await post("/push", { target, cmd, args: rest.map(parseArg) });
      const result = JSON.parse(body);
      const value = typeof result.value === "string" ? result.value : JSON.stringify(result.value);
      console.log((result.ok ? "" : "[failed] ") + value);
      if (!result.ok) process.exitCode = 2;
    } catch (err) {
      console.error("[devlink] daemon not reachable: " + err.message);
      process.exitCode = 1;
    }
  } else if (mode === "status") {
    try {
      console.log(await get("/status"));
    } catch {
      console.log(JSON.stringify({ up: false }));
    }
  } else {
    console.log("usage: devlink.js serve | send <server|client> <cmd> [args...] | status");
  }
}

main();
