// Scripted first-session playtest, driven through the dev link (tools/devlink.js serve must be
// running and a Studio playtest must be up).
//
// Plays the way a new player would, with real taps, real walking and the real remotes:
//   court -> HUSS until full -> walk to the party -> SHOW OFF -> spend -> repeat
// until OVERTIME lets it in, then walks down Main Street, performs there, and keeps going with the
// alley court as its training zone. Prints a timeline so the pacing can be compared with
// tools/balance_sim.py, and fails loudly if a step does not behave.
//
// Along the way it checks the rules that are easy to break:
//   - the alley court pays no bonus until OVERTIME is unlocked, and x2 (and up) after
//   - training zones only pay while you are inside them; the street is x1
//   - a LOCK IN (done for real at the end) keeps the venue and the zone, and they survive a save
//
//   node tools/playtest.js [minutes=11] [tapInterval=0.2]

const http = require("http");

const HOST = "127.0.0.1";
const PORT = 38917;
const MINUTES = Number(process.argv[2] || 11);
const TAP_INTERVAL = Number(process.argv[3] || 0.2);

// Mirrors Config.luau (prices only, to decide what to buy).
const UPGRADES = {
  lungs: [12, 1.5], capacity: [16, 1.5], auto: [300, 2], presence: [150, 1.8], showmanship: [200, 1.8], focus: [600, 2.2],
};
// The first run's balls and moves (the economy of 2026-12-01). The next ones need a LOCK IN first (their tier).
const BALL_COST = [0, 86, 440, 1.8e5, 5.5e6];
const MOVE_COST = [0, 170, 6.8e4, 1.3e6];

function push(target, cmd, args = [], timeout = 30000) {
  return new Promise((resolve, reject) => {
    const data = JSON.stringify({ target, cmd, args, timeout });
    const req = http.request({ host: HOST, port: PORT, path: "/push", method: "POST", headers: { "Content-Type": "application/json", "Content-Length": Buffer.byteLength(data) } }, (res) => {
      let body = "";
      res.on("data", (c) => (body += c));
      res.on("end", () => {
        try {
          resolve(JSON.parse(body));
        } catch (err) {
          reject(err);
        }
      });
    });
    req.on("error", reject);
    req.write(data);
    req.end();
  });
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const started = Date.now();
function stamp() {
  const s = Math.floor((Date.now() - started) / 1000);
  return `${String(Math.floor(s / 60)).padStart(2, " ")}:${String(s % 60).padStart(2, "0")}`;
}
function log(text) {
  console.log(`[${stamp()}] ${text}`);
}
function fmt(n) {
  for (const [suffix, value] of [["B", 1e9], ["M", 1e6], ["K", 1e3]]) if (n >= value) return (n / value).toFixed(2) + suffix;
  return String(Math.floor(n));
}

async function server(cmd, ...args) {
  const r = await push("server", cmd, args);
  if (!r.ok) throw new Error(`server ${cmd}: ${r.value}`);
  return r.value;
}
async function client(cmd, ...args) {
  const r = await push("client", cmd, args, 60000);
  if (!r.ok) throw new Error(`client ${cmd}: ${r.value}`);
  return r.value;
}

async function fill() {
  // Taps until the game stops accepting them (full tank).
  for (let i = 0; i < 40; i++) {
    const result = await client("tap", 25, TAP_INTERVAL);
    const accepted = Number(String(result).split("/")[0]);
    if (accepted < 25) return;
  }
}

async function walk(points) {
  for (const [x, z] of points) await client("walk", x, z, 25);
}

function expect(condition, message) {
  if (!condition) throw new Error(message);
}

// The last line of the server's `zones` report: where the player stands and what the meter does.
async function meter() {
  const report = String(await server("zones"));
  const line = report.split(";;").pop();
  const now = Number((/now x([\d.]+)/.exec(line) || [])[1]);
  const cap = Number((/cap x([\d.]+)/.exec(line) || [])[1]);
  const from = (/bonus from (\S+)/.exec(line) || [])[1];
  const standing = (/standing in (\S+)/.exec(line) || [])[1];
  return { report, now, cap, from, standing };
}

// Empties the tank and taps a few times, returning what the meter says afterwards.
async function sample(taps = 20) {
  await server("energy", 0);
  await sleep(300);
  await client("tap", taps, TAP_INTERVAL);
  await sleep(250);
  return meter();
}

async function spend(profile, lastPayout) {
  // Same policy as the balance sim's ordinary player: next ball/move when affordable, save when one is
  // within one show (six stalls under the prices of 2026-12-01), otherwise the cheapest upgrade.
  let bought = [];
  for (let guard = 0; guard < 200; guard++) {
    const big = [];
    if (BALL_COST[profile.ball] !== undefined) big.push([BALL_COST[profile.ball], "buyBall"]);
    if (MOVE_COST[profile.moveMax] !== undefined) big.push([MOVE_COST[profile.moveMax], "buyMove"]);
    big.sort((a, b) => a[0] - b[0]);
    let done = false;
    let saving = false;
    for (const [cost, action] of big) {
      if (profile.power >= cost) {
        const result = await server("action", action);
        if (!String(result).startsWith("true")) throw new Error(`${action} refused: ${result}`);
        bought.push(action === "buyBall" ? "BALL" : "MOVE");
        done = true;
        break;
      }
      if (cost <= profile.power + lastPayout) saving = true;
    }
    if (!done) {
      if (saving) break;
      let best = null;
      for (const [id, [base, growth]] of Object.entries(UPGRADES)) {
        const cost = Math.floor(base * Math.pow(growth, profile.upgrades[id]) + 0.5);
        if (!best || cost < best.cost) best = { id, cost };
      }
      if (!best || profile.power < best.cost) break;
      const result = await server("action", "buyUpgrade", best.id, 1);
      if (!String(result).startsWith("true")) break;
      bought.push(best.id);
    }
    profile = await server("profile");
  }
  return { profile, bought };
}

async function main() {
  const status = await new Promise((resolve) => {
    http.get({ host: HOST, port: PORT, path: "/status" }, (res) => {
      let body = "";
      res.on("data", (c) => (body += c));
      res.on("end", () => resolve(JSON.parse(body)));
    }).on("error", () => resolve({ up: false }));
  });
  if (!status.up || !status.gamePolling) {
    console.error("dev link is not connected to a playtest (run `node tools/devlink.js serve` and press Play)");
    process.exit(1);
  }

  await server("reset");
  await client("camreset");

  // Before anything is earned: the alley court is open to walk into but pays nothing extra.
  await server("tp", "alley");
  await sleep(700);
  let m = await sample();
  expect(/alley: LOCKED/.test(m.report), "a fresh profile already has the alley court: " + m.report);
  expect(m.standing === "alley" && m.from === "-" && m.now === 1, "the locked alley court paid a bonus: " + m.report);
  expect(/zone alley\(locked\)/.test(String(await client("state"))), "the HUD does not show the alley court as locked");
  log("alley court before OVERTIME: walk-in allowed, HUSS Energy x1 (locked)");

  // The street pays x1; the lonely court pays its bonus.
  await server("tp", "at", 60, 0.5, -40);
  await sleep(700);
  m = await sample();
  expect(m.standing === "nil" && m.now === 1, "HUSSing on the street paid a bonus: " + m.report);
  await server("tp", "court");
  await sleep(700);
  m = await sample();
  expect(m.from === "court" && m.cap === 1.5 && m.now > 1.4, "the lonely court did not lock in at x1.5: " + m.report);
  log(`lonely court: locked in at x${m.now} after 20 HUSSes (cap x${m.cap}); the street stays x1`);
  await server("energy", 0);
  await sleep(300);
  log("fresh profile on the court");

  let profile = await server("profile");
  let venue = "party";
  let shows = 0;
  let clubShows = 0;
  let unlockedAt = null;
  const deadline = Date.now() + MINUTES * 60000;

  while (Date.now() < deadline) {
    await fill();
    if (venue === "party") {
      await walk([[0, -104]]);
    } else {
      // From the alley court through the stage door onto the club's stage.
      await walk([[320, -2], [320, -58]]);
    }
    const before = (await server("profile")).power;
    await sleep(350); // the HUD notices the stage a few times a second
    await client("show");
    // The payout lands as soon as the server accepts the show-off.
    let after = before;
    for (let i = 0; i < 30; i++) {
      await sleep(400);
      after = (await server("profile")).power;
      if (after > before) break;
      if (i === 4) await client("show"); // one retry, in case the first press was too early
    }
    if (after <= before) throw new Error(`show-off at ${venue} paid nothing (state: ${await client("state")})`);
    shows += 1;
    if (venue === "overtime") clubShows += 1;
    const payout = after - before;
    await sleep(4300); // the move plays out and the payout card shows
    profile = await server("profile");
    const result = await spend(profile, payout);
    profile = result.profile;
    const venuesNow = String(await server("venues"));
    const clubOpen = /overtime: OPEN/.test(venuesNow);
    log(`show ${String(shows).padStart(2)} @${venue.padEnd(8)} +${fmt(payout).padStart(7)} | run ${fmt(profile.runPower).padStart(7)} | ball ${profile.ball} move ${profile.moveMax} | lv ${Object.values(profile.upgrades).join("/")}${result.bought.includes("BALL") ? " | NEW BALL" : ""}${result.bought.includes("MOVE") ? " | NEW MOVE" : ""}`);

    if (clubOpen && venue === "party") {
      unlockedAt = stamp();
      const unlockSeenAt = Date.now();
      log("OVERTIME unlocked -> following Main Street east");
      // What a show-off earns is announced after its cinematic and its payout card, one thing at a
      // time (Notifications.luau), so the guide starts a few seconds after the unlock, not with it.
      let state = "";
      for (let i = 0; i < 30; i++) {
        state = String(await client("state"));
        if (/tracked overtime/.test(state)) break;
        await sleep(500);
      }
      if (!/tracked overtime/.test(state)) throw new Error("unlock did not start guiding to the club: " + state);
      log(`guide to the club started ${((Date.now() - unlockSeenAt) / 1000).toFixed(1)}s after the unlock was seen`);
      // Out through the gate, down the road, across the boulevard, up the carpet.
      await walk([[0, -62], [120, -60], [250, -60], [300, -60]]);
      await sleep(900);
      const seen = String(await server("venues"));
      if (!/overtime:.*seen true/.test(seen)) throw new Error("walking into the club did not count as discovering it: " + seen);
      log("arrived at OVERTIME (discovered)");
      venue = "overtime";
      // First fill happens right there, then the alley becomes the training spot.
      await walk([[320, -58]]);
      continue;
    }
    if (venue === "party") {
      await walk([[0, 8]]);
    } else {
      await walk([[320, -2], [320, 24]]);
      if (clubShows === 1) {
        const where = String(await client("where"));
        expect(/zone alley/.test(where), "the alley court is not a training zone: " + where);
        const z = await sample(24);
        expect(/alley: OPEN/.test(z.report), "OVERTIME did not bring the alley court with it: " + z.report);
        expect(z.from === "alley" && z.cap >= 2 && z.now >= 1.9, "the alley court did not lock in at its multiplier: " + z.report);
        expect(/zone alley \|/.test(String(await client("state"))), "the HUD does not show the alley court as yours");
        log(`training in the alley court: locked in at x${z.now} (zone x2, cap x${z.cap} with Lock-In Focus)`);
        await server("energy", 0);
      }
    }
  }
  log(`done: ${shows} show-offs, ${clubShows} at OVERTIME, club unlocked at ${unlockedAt || "never"}`);
  console.log(String(await server("venues")).split(";;").join("\n"));
  console.log(String(await server("zones")).split(";;").join("\n"));

  if (venue === "overtime") await lockInCheck();
}

// LOCK IN for real (topping the run up to the requirement) and make sure nothing earned is lost.
async function lockInCheck() {
  await server("power", 8e10);
  await sleep(4500); // let any show-off in progress finish
  const result = String(await server("action", "rebirth"));
  expect(result.startsWith("true"), "LOCK IN refused: " + result);
  await sleep(600);
  const profile = await server("profile");
  expect(
    profile.rebirths >= 1 && profile.runPower === 0 && profile.ball === 1,
    "LOCK IN did not reset the run: " + JSON.stringify({ rebirths: profile.rebirths, run: profile.runPower, ball: profile.ball })
  );
  const venues = String(await server("venues"));
  const zones = String(await server("zones"));
  expect(/overtime: OPEN/.test(venues), "LOCK IN took OVERTIME away: " + venues);
  expect(/alley: OPEN/.test(zones), "LOCK IN took the alley court away: " + zones);
  const saved = String(await server("roundtrip"));
  expect(/venues unlocked \[overtime\]/.test(saved) && /zones unlocked \[alley\]/.test(saved), "unlocks did not survive a save: " + saved);
  log(`LOCK IN level ${profile.rebirths}: OVERTIME and the alley court kept`);
  log(`saved and reloaded: ${saved}`);

  // Straight back to work at the club, on a brand new run.
  await server("tp", "alley");
  await sleep(700);
  const z = await sample(24);
  expect(z.from === "alley" && z.cap === 2, "after LOCK IN the alley court should be back to its base x2: " + z.report);
  await fill();
  await walk([[320, -2], [320, -58]]);
  const before = (await server("profile")).power;
  await sleep(350);
  await client("show");
  let after = before;
  for (let i = 0; i < 20 && after <= before; i++) {
    await sleep(400);
    after = (await server("profile")).power;
    if (i === 4) await client("show");
  }
  expect(after > before, "could not perform at OVERTIME right after a LOCK IN: " + (await client("state")));
  log(`first show of the new run, at OVERTIME: +${fmt(after - before)} (x3 stage, LOCK IN x${profile.rebirths + 1})`);
}

main().catch((err) => {
  console.error(`[${stamp()}] FAILED: ${err.message}`);
  process.exit(2);
});
