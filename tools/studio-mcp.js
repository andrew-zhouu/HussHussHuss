// Minimal direct client for Roblox Studio's bundled MCP server (StudioMCP.exe, stdio JSON-RPC).
//
// Why: the server requires `studio_id` and, for many tools, `datamodel_type` (Edit | Client | Server).
// Editor integrations with an older cached tool list cannot pass those, so tools such as
// execute_luau, character_navigation and user_keyboard_input fail there. This client passes them.
//
//   node tools/studio-mcp.js list [filter]              print tool names + input schemas
//   node tools/studio-mcp.js call <tool> '<json args>'  call a tool, print text results
//   node tools/studio-mcp.js call <tool> @args.json     same, args read from a file
//   node tools/studio-mcp.js lua <Edit|Client|Server> <file.luau | -e "code">   run Luau
//   node tools/studio-mcp.js shot <name> [x y z  lx ly lz]   screenshot (optional camera + look-at)
// `studio_id` is filled in automatically for the Studio window that has HussHussHuss.rbxl open.
// Images are written to tools/.mcp-out/.

const { spawn } = require("child_process");
const fs = require("fs");
const path = require("path");

const PLACE_NAME = "HussHussHuss.rbxl";
const outDir = path.join(__dirname, ".mcp-out");

function findServer() {
  // The proxy must be the same version as the one already brokering port 13469 (the first
  // StudioMCP.exe started on this machine). STUDIO_MCP_EXE overrides the lookup.
  if (process.env.STUDIO_MCP_EXE && fs.existsSync(process.env.STUDIO_MCP_EXE)) return process.env.STUDIO_MCP_EXE;
  // Studio rewrites mcp.bat with the path of the proxy that matches the installed version.
  const bat = path.join(process.env.LOCALAPPDATA, "Roblox", "mcp.bat");
  if (fs.existsSync(bat)) {
    const match = fs.readFileSync(bat, "utf8").match(/"([^"]*StudioMCP\.exe)"/i);
    if (match && fs.existsSync(match[1])) return match[1];
  }
  const versionsDir = path.join(process.env.LOCALAPPDATA, "Roblox", "Versions");
  const candidates = fs
    .readdirSync(versionsDir)
    .map((d) => path.join(versionsDir, d, "StudioMCP.exe"))
    .filter((p) => fs.existsSync(p))
    .map((p) => ({ p, t: fs.statSync(p).mtimeMs }))
    .sort((a, b) => b.t - a.t);
  if (candidates.length === 0) throw new Error("StudioMCP.exe not found");
  return candidates[0].p;
}

const child = spawn(findServer(), [], { stdio: ["pipe", "pipe", "pipe"] });
let buffer = "";
let nextId = 1;
const pending = new Map();

child.stdout.on("data", (chunk) => {
  buffer += chunk.toString("utf8");
  let index;
  while ((index = buffer.indexOf("\n")) >= 0) {
    const line = buffer.slice(0, index).trim();
    buffer = buffer.slice(index + 1);
    if (!line) continue;
    let message;
    try {
      message = JSON.parse(line);
    } catch {
      continue;
    }
    if (message.id !== undefined && pending.has(message.id)) {
      const entry = pending.get(message.id);
      pending.delete(message.id);
      clearTimeout(entry.timer);
      if (message.error) entry.reject(new Error(JSON.stringify(message.error)));
      else entry.resolve(message.result);
    }
  }
});
child.stderr.on("data", () => {});

function request(method, params, timeoutMs = 90000) {
  const id = nextId++;
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      pending.delete(id);
      reject(new Error(`timeout waiting for ${method}`));
    }, timeoutMs);
    pending.set(id, { resolve, reject, timer });
    child.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n");
  });
}

function textOf(result) {
  return (result.content || []).map((c) => (c.type === "text" ? c.text : "")).join("");
}

function printResult(result, label) {
  let imageIndex = 0;
  for (const item of result.content || []) {
    if (item.type === "text") {
      console.log(item.text);
    } else if (item.type === "image") {
      fs.mkdirSync(outDir, { recursive: true });
      const ext = (item.mimeType || "image/png").split("/")[1].replace("jpeg", "jpg");
      const file = path.join(outDir, `${label || "image"}${imageIndex ? "_" + imageIndex : ""}.${ext}`);
      fs.writeFileSync(file, Buffer.from(item.data, "base64"));
      console.log(`[image saved] ${file}`);
      imageIndex++;
    }
  }
  if (result.isError) process.exitCode = 2;
}

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

// The proxy needs a moment to reach the broker after it starts.
async function listStudios() {
  for (let attempt = 0; attempt < 25; attempt++) {
    const listed = await request("tools/call", { name: "list_roblox_studios", arguments: {} });
    const text = textOf(listed);
    if (!/Not connected to the WS host/i.test(text)) {
      try {
        return { studios: JSON.parse(text).studios || [], raw: listed };
      } catch {
        return { studios: [], raw: listed };
      }
    }
    await sleep(200);
  }
  throw new Error("proxy never connected to the Studio MCP broker");
}

async function findStudioId() {
  const { studios } = await listStudios();
  const target = studios.find((s) => s.name === PLACE_NAME);
  if (!target) throw new Error(`no Studio window has ${PLACE_NAME} open (found: ${studios.map((s) => s.name).join(", ") || "none"})`);
  return target.id;
}

async function callTool(name, args, label) {
  if (name === "list_roblox_studios") {
    const { raw } = await listStudios();
    printResult(raw, name);
    return raw;
  }
  if (args.studio_id === undefined) {
    args.studio_id = await findStudioId();
    // Older brokers route by the "active" Studio instead of studio_id.
    await request("tools/call", { name: "set_active_studio", arguments: { studio_id: args.studio_id } });
  }
  const result = await request("tools/call", { name, arguments: args });
  printResult(result, label || args.capture_id || name);
  return result;
}

async function main() {
  const argv = process.argv.slice(2);
  const mode = argv[0];
  await request("initialize", {
    protocolVersion: "2024-11-05",
    capabilities: {},
    clientInfo: { name: "huss-dev-client", version: "1.0.0" },
  });
  child.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized", params: {} }) + "\n");

  if (mode === "serve") {
    // Stay alive as the broker on port 13469 so Studio windows and short-lived calls can connect.
    console.log("[serve] Studio MCP broker running; Ctrl+C to stop");
    await new Promise((resolve) => child.on("exit", resolve));
    return;
  }
  if (mode === "list") {
    const { tools } = await request("tools/list", {});
    for (const tool of tools) {
      if (argv[1] && !tool.name.includes(argv[1])) continue;
      console.log(`## ${tool.name}\n${JSON.stringify(tool.inputSchema)}`);
    }
  } else if (mode === "call") {
    const raw = argv[2];
    const args = raw ? JSON.parse(raw.startsWith("@") ? fs.readFileSync(raw.slice(1), "utf8") : raw) : {};
    await callTool(argv[1], args);
  } else if (mode === "lua") {
    const code = argv[2] === "-e" ? argv[3] : fs.readFileSync(argv[2], "utf8");
    await callTool("execute_luau", { code, datamodel_type: argv[1] });
  } else if (mode === "shot") {
    const args = { capture_id: argv[1] || "shot" };
    const nums = argv.slice(2).map(Number);
    if (nums.length >= 6) {
      args.camera_position = nums.slice(0, 3);
      args.look_at_position = nums.slice(3, 6);
    }
    await callTool("screen_capture", args, args.capture_id);
  } else {
    console.log("usage: studio-mcp.js list [filter] | call <tool> '<json>' | lua <Edit|Client|Server> <file|-e code> | shot <name> [cam xyz look xyz]");
  }
}

main()
  .catch((err) => {
    console.error("[error] " + err.message);
    process.exitCode = 1;
  })
  .finally(() => {
    try {
      child.stdin.end();
      child.kill();
    } catch {
      /* ignore */
    }
    setTimeout(() => process.exit(), 50);
  });
