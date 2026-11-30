--!nocheck
-- Sight probe: can the camera actually SEE the performer? (Client datamodel of a running playtest.)
--
-- Usage: paste this whole file into execute_luau (datamodel Client) once; it installs _G.SightProbe
-- and returns "installed". Then drive it with short calls:
--
--   return _G.SightProbe.now()                         -- the current frame (e.g. while `client freeze <s>` holds a move)
--   return _G.SightProbe.record({ key = "m6party", seconds = 7 })   -- arm; then trigger the move (devlink)
--   return _G.SightProbe.status()                      -- "armed" / "recording" / "done m6party (160 frames ...)"
--   node tools/devlink.js send client perf 1 sight:m6party > rec.json   -- the full JSON, through the dev link
--   python tools/lab/sight.py rec.json review/showoff-advanced/venues/party.json   -- table, and the offline re-test
--   return _G.SightProbe.dumpVenue({ key = "party", center = Vector3.new(0, 0.7, -104) })  -- job 2's venue dump
--   return _G.SightProbe.cleanup()                     -- unbind, disconnect, forget everything
--
-- What it tests, every frame: for each named point (head, upper and lower torso, both hands, both feet,
-- the ball) whether the segment from the REAL camera to it crosses any visible part's real shape (box,
-- ball or cylinder; MeshParts, unions and wedges as their oriented boxes, flagged approx), whether it is
-- inside the picture and inside the band the letterbox leaves for 4:3, 16:10, 16:9, 19.5:9 and 21:9 (the
-- vertical field of view is the same at every aspect), the performer's height in the frame (top of the
-- Head part to the lowest foot corner, as a share of the picture's height), whether the camera is inside
-- or within 1 stud of a part, and the share of the visible band each named part covers (36 rows of rays
-- over the picture height, nearest hit; computed on the frame itself, ~0.1 s, so a real-time recording
-- samples fewer frames: record a slow `client preview <move> true <slow>` for every 30 fps frame, or pass
-- coverage = false). "Visible" = Transparency < 0.95 and, for anything that moves (the crowd, Bob
-- balloons, lights), the LocalTransparencyModifier too (Crowd.clearCamera hides guests near the lens
-- that way), re-read every frame. Raycasts are not used: decoration has
-- CanQuery = false (BuildKit.decor), so the shapes are tested in Luau. Ignored: every player character,
-- the HussBall and its seams, ClientFX.VFX (effects) and the loose ClientFX helper parts. The crowd
-- (ClientFX.Crowd) and client scenery (ClientFX.VenueScene) count, labelled by category.
--
-- Nothing in the game is changed: it binds one RenderStep ("SightProbeRec", after the camera and VFX),
-- listens to the ShowOff and Dev remotes to learn when a move starts, and removes all of it after each
-- recording and on cleanup(). It never freezes anything (freezing is `node tools/devlink.js send client
-- freeze <s>|off`, which only the game's own DevTools can do: execute_luau gets a separate copy of every
-- ModuleScript). Getting data out: execute_luau has no HTTP and its results land in the transcript, so the
-- probe answers the dev link instead: a `client perf 1 sight:<key>` command reaches this client through
-- the Dev remote, and the probe replies first, with _G.SightOut[key], through the game's own result path
-- (DevService posts it to tools/devlink.js). Hundreds of KB work. DevTools' perf still runs for 1 s and
-- its late answer is dropped.
--
-- Spaces: everything it returns is WORLD space (camera position, rot = R00..R22 of the camera CFrame,
-- points). tools/lab/sight.py converts with the venue dump's performer frame. Times t are clip seconds
-- (elapsed / info.duration x Config duration), so a slowed preview gives the same t as a real show-off.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Http = game:GetService("HttpService")
local CS = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")

if _G.SightProbe and _G.SightProbe.cleanup then
	_G.SightProbe.cleanup()
end

local SP = {}
_G.SightOut = _G.SightOut or {}
local conns = {}

SP.ASPECTS = { { "4:3", 4 / 3 }, { "16:10", 16 / 10 }, { "16:9", 16 / 9 }, { "19.5:9", 19.5 / 9 }, { "21:9", 21 / 9 } }
SP.BAR = 0.089 -- letterbox bar, share of the height, top and bottom (0.1084 on a 750 x 381 phone)
SP.MOVING_TAGS = { Bob = true, Searchlight = true, DiscoLight = true, Laser = true, PartySpot = true, PartySpotLens = true,
	DiscoBall = true, EqBar = true, StageRing = true, Co2Jet = true }
SP.LIGHT_TAGS = { Bulb = true, VenueGlow = true, ZoneGlow = true, FloorGlow = true, WindowGlow = true, Chase = true, Flicker = true,
	Laser = true, Searchlight = true, DiscoLight = true, PartySpotLens = true, StageBeam = true, LedWall = true, Marquee = true }
SP.POINTS = { { "head", "Head" }, { "utorso", "UpperTorso" }, { "ltorso", "LowerTorso" }, { "rhand", "RightHand" },
	{ "lhand", "LeftHand" }, { "rfoot", "RightFoot" }, { "lfoot", "LeftFoot" } }
SP.GRID_ROWS = 36 -- coverage rays: 36 rows over the picture's height, columns to fill 21:9

local function r(n, k)
	local m = 10 ^ (k or 3)
	return math.round(n * m) / m
end

-- ---- the occluders --------------------------------------------------------------------------------

local function isCharacterPart(p)
	local model = p:FindFirstAncestorOfClass("Model")
	while model do
		if Players:GetPlayerFromCharacter(model) then
			return true
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return false
end

local function category(p)
	if p:IsA("Terrain") then
		return nil -- Terrain is a BasePart too; its Size and CFrame mean nothing
	end
	local fx = workspace:FindFirstChild("ClientFX")
	if fx and p:IsDescendantOf(fx) then
		local crowd, scene = fx:FindFirstChild("Crowd"), fx:FindFirstChild("VenueScene")
		if crowd and p:IsDescendantOf(crowd) then
			return "crowd"
		elseif scene and p:IsDescendantOf(scene) then
			return "scene"
		end
		return nil -- VFX, emitters, markers: effects, ignored
	end
	if p.Name == "HussBall" or (p.Parent and p.Parent.Name == "HussBall") then
		return nil
	end
	if workspace.CurrentCamera and p:IsDescendantOf(workspace.CurrentCamera) then
		return nil
	end
	if isCharacterPart(p) then
		return nil
	end
	return "world"
end

local function pathOf(p)
	local names = {}
	local node = p.Parent
	while node and node ~= workspace and node ~= game do
		table.insert(names, 1, node.Name)
		node = node.Parent
	end
	return table.concat(names, "/")
end

local function kindOf(p)
	if p:IsA("Part") then
		if p.Shape == Enum.PartType.Ball then
			return "ball"
		elseif p.Shape == Enum.PartType.Cylinder then
			return "cyl"
		elseif p.Shape == Enum.PartType.Block then
			return "box"
		end
		return "approx" -- wedge / corner wedge shapes of Part
	end
	return "approx" -- MeshPart, UnionOperation, WedgePart, TrussPart...: their oriented box
end

local function movingOf(p, cat)
	if cat == "crowd" or not p.Anchored then
		return true
	end
	for _, t in CS:GetTags(p) do
		if SP.MOVING_TAGS[t] then
			return true
		end
	end
	return false
end

-- Every visible part, with what the tests need. Static parts keep their CFrame; moving ones are re-read.
function SP.collect()
	local list = {}
	for _, p in workspace:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local cat = category(p)
			if cat then
				local s = p.Size
				table.insert(list, {
					inst = p, name = cat == "world" and p.Name or (cat .. ":" .. p.Name), cat = cat, kind = kindOf(p),
					moving = movingOf(p, cat), vis = p.LocalTransparencyModifier < 0.95, h = s / 2, rad = s.Magnitude / 2, cf = p.CFrame, inv = p.CFrame:Inverse(), pos = p.Position,
				})
			end
		end
	end
	SP.parts = list
	return #list
end

local function refresh(e)
	if e.moving and e.inst.Parent then
		local cf = e.inst.CFrame
		e.cf, e.inv, e.pos = cf, cf:Inverse(), cf.Position
		local s = e.inst.Size
		e.h, e.rad = s / 2, s.Magnitude / 2
		-- the crowd hides anyone near the lens with LocalTransparencyModifier (Crowd.clearCamera)
		local tr = e.inst.Transparency
		e.vis = tr + (1 - tr) * e.inst.LocalTransparencyModifier < 0.95
	end
end

local AX_BOX, AX_CYL = { "X", "Y", "Z" }, { "X" }

-- Entry parameter t (0..1 along a -> b) where the segment enters the part's shape, or nil.
-- A segment that STARTS inside the shape returns -1 (the camera is inside it: not rendered from inside).
local function enter(e, a, b)
	local p0 = e.inv * a
	local p1 = e.inv * b
	local d = p1 - p0
	local h = e.h
	local t0, t1 = 0, 1
	if e.kind == "ball" then
		local rr = math.min(h.X, h.Y, h.Z)
		local A = d:Dot(d)
		local B = p0:Dot(d)
		local C = p0:Dot(p0) - rr * rr
		if C <= 0 then
			return -1
		end
		local disc = B * B - A * C
		if disc < 0 or A < 1e-12 then
			return nil
		end
		local t = (-B - math.sqrt(disc)) / A
		if t >= 0 and t <= 1 then
			return t
		end
		return nil
	end
	-- slabs (box; for a cylinder only the X slab, then the circle in Y/Z)
	for _, ax in (e.kind == "cyl" and AX_CYL or AX_BOX) do
		local o, dd, hh = p0[ax], d[ax], h[ax]
		if math.abs(dd) < 1e-9 then
			if o < -hh or o > hh then
				return nil
			end
		else
			local ta, tb = (-hh - o) / dd, (hh - o) / dd
			if ta > tb then
				ta, tb = tb, ta
			end
			if ta > t0 then t0 = ta end
			if tb < t1 then t1 = tb end
			if t0 > t1 then
				return nil
			end
		end
	end
	if e.kind == "cyl" then
		local rr = math.min(h.Y, h.Z)
		local A = d.Y * d.Y + d.Z * d.Z
		local B = p0.Y * d.Y + p0.Z * d.Z
		local C = p0.Y * p0.Y + p0.Z * p0.Z - rr * rr
		if A < 1e-12 then
			if C > 0 then
				return nil
			end
		else
			local disc = B * B - A * C
			if disc < 0 then
				return nil
			end
			local sq = math.sqrt(disc)
			local ta, tb = (-B - sq) / A, (-B + sq) / A
			if ta > t0 then t0 = ta end
			if tb < t1 then t1 = tb end
			if t0 > t1 then
				return nil
			end
		end
	end
	if t0 <= 0 then
		-- starts inside the shape
		local inside = math.abs(p0.X) <= h.X and math.abs(p0.Y) <= h.Y and math.abs(p0.Z) <= h.Z
		if e.kind == "cyl" then
			inside = math.abs(p0.X) <= h.X and (p0.Y * p0.Y + p0.Z * p0.Z) <= math.min(h.Y, h.Z) ^ 2
		end
		return inside and -1 or 0
	end
	return t0
end

-- Distance from a point to the part's box (0 inside).
local function boxDistance(e, x)
	local p = e.inv * x
	local dx = math.max(math.abs(p.X) - e.h.X, 0)
	local dy = math.max(math.abs(p.Y) - e.h.Y, 0)
	local dz = math.max(math.abs(p.Z) - e.h.Z, 0)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Which parts the segment a -> b crosses (names, nearest first), skipping parts that contain a.
local function blockers(a, b)
	local ab = b - a
	local len2 = ab:Dot(ab)
	local hits = {}
	for _, e in SP.parts do
		if not e.vis then
			continue
		end
		-- bounding-sphere reject: distance from the part's centre to the segment
		local w = e.pos - a
		local t = len2 > 0 and math.clamp(w:Dot(ab) / len2, 0, 1) or 0
		local q = a + ab * t - e.pos
		if q:Dot(q) <= e.rad * e.rad then
			local te = enter(e, a, b)
			if te and te >= 0 and te < 0.999 then
				table.insert(hits, { te, e })
			end
		end
	end
	table.sort(hits, function(x, y) return x[1] < y[1] end)
	return hits
end

-- ---- one frame --------------------------------------------------------------------------------------

local function performer()
	local ch = Players.LocalPlayer.Character
	return ch, ch and ch:FindFirstChild("HumanoidRootPart")
end

function SP.findBall(near)
	local fx = workspace:FindFirstChild("ClientFX")
	local vfx = fx and fx:FindFirstChild("VFX")
	local best, bd = nil, math.huge
	for _, d in (vfx or workspace):GetDescendants() do
		if d.Name == "HussBall" and d:IsA("BasePart") then
			local dd = (d.Position - near).Magnitude
			if dd < bd then
				best, bd = d, dd
			end
		end
	end
	return best
end

local function ndc(camCf, k, x)
	local l = camCf:PointToObjectSpace(x)
	local depth = -l.Z
	if depth <= 1e-4 then
		return nil, nil, depth
	end
	return l.X / (depth * k), l.Y / (depth * k), depth
end

local function boxCorners(cf, s)
	local out = {}
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				table.insert(out, cf:PointToWorldSpace(Vector3.new(sx * s.X / 2, sy * s.Y / 2, sz * s.Z / 2)))
			end
		end
	end
	return out
end

-- Everything about the current frame. Points are tested against the parts' CURRENT places.
function SP.sample()
	local cam = workspace.CurrentCamera
	local ch, root = performer()
	if not ch or not root then
		return nil
	end
	for _, e in SP.parts do
		refresh(e)
	end
	local cf, fov, vp = cam.CFrame, cam.FieldOfView, cam.ViewportSize
	local k = math.tan(math.rad(fov) / 2)
	local c = cf.Position
	local s = { cam = { r(c.X), r(c.Y), r(c.Z) }, rot = { cf:GetComponents() }, fov = r(fov, 3), vp = { vp.X, vp.Y }, pts = {} }
	for i = 4, 12 do
		s.rot[i - 3] = r(s.rot[i], 5)
	end
	for i = 10, 12 do
		s.rot[i] = nil
	end
	local list = {}
	for _, pair in SP.POINTS do
		local part = ch:FindFirstChild(pair[2])
		if part then
			table.insert(list, { pair[1], part.Position })
		end
	end
	local ball = SP.findBall(root.Position)
	if ball then
		table.insert(list, { "ball", ball.Position })
	end
	for _, item in list do
		local name, x = item[1], item[2]
		local nx, ny, depth = ndc(cf, k, x)
		local sv = cam:WorldToViewportPoint(x)
		local hits = blockers(c, x)
		local hid = {}
		for i = 1, math.min(#hits, 4) do
			table.insert(hid, hits[i][2].name)
		end
		s.pts[name] = { w = { r(x.X), r(x.Y), r(x.Z) }, nx = nx and r(nx, 4), ny = ny and r(ny, 4), d = r(depth, 2),
			vp = { r(sv.X / vp.X, 4), r(sv.Y / vp.Y, 4) }, hid = hid, nhid = #hits }
	end
	-- height in frame: top of the Head part to the lowest corner of either foot
	local head, rf, lf = ch:FindFirstChild("Head"), ch:FindFirstChild("RightFoot"), ch:FindFirstChild("LeftFoot")
	if head and rf and lf then
		local top, low, ok = -math.huge, math.huge, true
		for _, x in boxCorners(head.CFrame, head.Size) do
			local _, ny = ndc(cf, k, x)
			if not ny then ok = false break end
			top = math.max(top, ny)
		end
		for _, f in { rf, lf } do
			for _, x in boxCorners(f.CFrame, f.Size) do
				local _, ny = ndc(cf, k, x)
				if not ny then ok = false break end
				low = math.min(low, ny)
			end
		end
		if ok then
			s.headTop, s.footLow, s.height = r(top, 4), r(low, 4), r((top - low) / 2, 4)
		end
	end
	-- the camera itself
	s.camIn, s.camNear = {}, {}
	for _, e in SP.parts do
		local w = e.pos - c
		if e.vis and w:Dot(w) <= (e.rad + 1) ^ 2 then
			local dist = boxDistance(e, c)
			if dist <= 0 then
				table.insert(s.camIn, e.name)
			elseif dist <= 1 then
				table.insert(s.camNear, e.name)
			end
		end
	end
	s.root = { r(root.Position.X), r(root.Position.Y), r(root.Position.Z) }
	return s
end

-- ---- coverage: the share of the picture each named part covers ---------------------------------------

local function inGroup(e, g)
	if g.names and not g.names[e.name] then
		return false
	end
	if g.near and (e.pos - g.near).Magnitude > (g.radius or 25) then
		return false
	end
	return true
end

function SP.coverage(s, groups, threshold)
	local R = SP.GRID_ROWS
	local A = SP.ASPECTS[#SP.ASPECTS][2]
	local C = math.round(A * R)
	local comps = s.rot
	local camCf = CFrame.new(s.cam[1], s.cam[2], s.cam[3], comps[1], comps[2], comps[3], comps[4], comps[5], comps[6], comps[7], comps[8], comps[9])
	local k = math.tan(math.rad(s.fov) / 2)
	local cellW = 2 * A / C
	local cellH = 2 / R
	local bins = {}
	for _, e in SP.parts do
		if not e.vis then
			continue
		end
		local cmin, cmax, rmin, rmax = 0, C - 1, 0, R - 1
		local behind, front = 0, 0
		local x0, x1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge
		for _, x in boxCorners(e.cf, e.h * 2) do
			local nx, ny, depth = ndc(camCf, k, x)
			if depth <= 0.05 then
				behind += 1
			else
				front += 1
				x0, x1, y0, y1 = math.min(x0, nx), math.max(x1, nx), math.min(y0, ny), math.max(y1, ny)
			end
		end
		if front > 0 then
			if behind == 0 then
				cmin = math.max(0, math.floor((x0 + A) / cellW))
				cmax = math.min(C - 1, math.floor((x1 + A) / cellW))
				rmin = math.max(0, math.floor((1 - y1) / cellH))
				rmax = math.min(R - 1, math.floor((1 - y0) / cellH))
			end
			for row = rmin, rmax do
				for col = cmin, cmax do
					local idx = row * C + col
					local bin = bins[idx]
					if not bin then
						bin = {}
						bins[idx] = bin
					end
					table.insert(bin, e)
				end
			end
		end
	end
	local res = {}
	for _, asp in SP.ASPECTS do
		res[asp[1]] = { n = 0, sky = 0, names = {}, groups = {} }
	end
	local band = 1 - 2 * SP.BAR
	local origin = camCf.Position
	for row = 0, R - 1 do
		local ny = 1 - (row + 0.5) * cellH
		for col = 0, C - 1 do
			local nx = -A + (col + 0.5) * cellW
			local dir = camCf:VectorToWorldSpace(Vector3.new(nx * k, ny * k, -1).Unit)
			local b = origin + dir * 2000
			local best, bt = nil, math.huge
			for _, e in bins[row * C + col] or {} do
				local te = enter(e, origin, b)
				if te and te >= 0 and te < bt then
					best, bt = e, te
				end
			end
			if math.abs(ny) <= band then
				for _, asp in SP.ASPECTS do
					if math.abs(nx) <= asp[2] then
						local acc = res[asp[1]]
						acc.n += 1
						if best then
							acc.names[best.name] = (acc.names[best.name] or 0) + 1
							for gname, g in groups or {} do
								if inGroup(best, g) then
									acc.groups[gname] = (acc.groups[gname] or 0) + 1
								end
							end
						else
							acc.sky += 1
						end
					end
				end
			end
		end
	end
	local out = {}
	for _, asp in SP.ASPECTS do
		local acc = res[asp[1]]
		local top = {}
		for name, count in acc.names do
			local share = count / acc.n
			if share >= (threshold or 0.05) then
				table.insert(top, { name, r(share, 3) })
			end
		end
		table.sort(top, function(a, b) return a[2] > b[2] end)
		local g = {}
		for gname in groups or {} do
			g[gname] = r((acc.groups[gname] or 0) / acc.n, 3)
		end
		out[asp[1]] = { sky = r(acc.sky / acc.n, 3), top = top, groups = g }
	end
	return out
end

-- ---- frames: now, or recorded through a move ----------------------------------------------------------

SP.state = "idle"

function SP.now(opts)
	opts = opts or {}
	if opts.bar then SP.BAR = opts.bar end
	if not SP.parts or opts.recollect then
		SP.collect()
	end
	local s = SP.sample()
	if s and opts.coverage ~= false then
		s.cov = SP.coverage(s, opts.groups or SP.defaultGroups(), opts.threshold)
	end
	return Http:JSONEncode(s)
end

-- The party gate as a group (WorldBuilder.buildParty); OVERTIME's ceiling, DJ booth and trusses are named
-- parts, so the per-name list covers them.
function SP.defaultGroups()
	return {
		gate = { names = { GateSign = true, SignFrame = true, GateBeam = true, GatePillar = true, GateTrim = true,
			Balloon = true, BalloonString = true }, near = Vector3.new(0, 19, -86), radius = 26 },
	}
end

local function moveDuration(id)
	local ok, Config = pcall(function()
		return require(game:GetService("ReplicatedStorage").Shared.Config)
	end)
	local move = ok and Config.Moves and Config.Moves[id]
	return move and move.duration or nil
end

-- Arms a recording: it starts when the local player's next show-off (ShowOff remote) or `client preview`
-- (Dev remote) begins, samples every rendered frame until the move's end + tail, then analyses in the
-- background. Coverage is computed live, on the frame itself (it costs ~0.1 s a frame, so a real-time
-- recording samples fewer frames: use a slow `client preview <move> true <slow>` for every 30 fps frame).
-- opts: key, seconds (give up after this long, default 20), tail (default 0.6),
-- fps (output frames per clip second, default 30), bar, groups, threshold, coverage (default true).
function SP.record(opts)
	opts = opts or {}
	local key = opts.key or "rec"
	if opts.bar then SP.BAR = opts.bar end
	SP.collect()
	SP.state = "armed " .. key
	local rec = { key = key, frames = {}, opts = opts }
	SP.rec = rec
	local function start(t0, duration, move, kind)
		if rec.t0 then return end
		rec.t0, rec.duration, rec.move, rec.kind = t0, duration, move, kind
		rec.moveDuration = moveDuration(move) or duration
		SP.state = "recording " .. key
	end
	table.insert(conns, Remotes:WaitForChild("ShowOff").OnClientEvent:Connect(function(info)
		if type(info) == "table" and info.uid == Players.LocalPlayer.UserId then
			start(info.t0, info.duration, info.move, "showoff")
		end
	end))
	local dev = Remotes:FindFirstChild("Dev")
	if dev then
		table.insert(conns, dev.OnClientEvent:Connect(function(_id, command, args)
			if command == "preview" and type(args) == "table" then
				local move = tonumber(args[1]) or 1
				local d = moveDuration(move) or 5
				start(workspace:GetServerTimeNow(), d * (tonumber(args[3]) or 1), move, "preview")
			end
		end))
	end
	local armed = os.clock()
	RunService:BindToRenderStep("SightProbeRec", Enum.RenderPriority.Last.Value + 5, function()
		local now = workspace:GetServerTimeNow()
		if not rec.t0 then
			if os.clock() - armed > (opts.seconds or 20) then
				SP.stopRecording("timed out " .. key)
			end
			return
		end
		local elapsed = now - rec.t0
		if elapsed > rec.duration + (opts.tail or 0.6) or os.clock() - armed > (opts.seconds or 20) + 15 then
			SP.stopRecording(nil)
			return
		end
		local s = SP.sample()
		if s then
			s.t = r(elapsed / rec.duration * rec.moveDuration, 4) -- clip seconds
			s.ct = workspace.CurrentCamera.CameraType.Name
			if opts.coverage ~= false then
				-- live, so moving parts and the crowd's hiding are where they are on this frame
				s.cov = SP.coverage(s, opts.groups or SP.defaultGroups(), opts.threshold)
			end
			table.insert(rec.frames, s)
		end
	end)
	return "armed " .. key .. " (" .. #SP.parts .. " parts)"
end

function SP.stopRecording(reason)
	pcall(function() RunService:UnbindFromRenderStep("SightProbeRec") end)
	for _, c in conns do
		c:Disconnect()
	end
	conns = {}
	local rec = SP.rec
	if reason or not rec then
		SP.state = reason or "idle"
		return
	end
	SP.state = "analysing " .. rec.key
	task.spawn(function()
		local fps = rec.opts.fps or 30
		local out = {}
		local frames = rec.frames
		local last = math.floor((rec.moveDuration + (rec.opts.tail or 0.6)) * fps + 1e-6)
		for f = 0, last do
			local t = f / fps
			local best, bd = nil, math.huge
			for _, s in frames do
				local d = math.abs(s.t - t)
				if d < bd then best, bd = s, d end
			end
			if best and bd <= 0.5 / fps + 0.02 then
				local row = table.clone(best)
				row.f = f
				table.insert(out, row)
			end
		end
		local ch, root = performer()
		local meta = { key = rec.key, move = rec.move, kind = rec.kind, duration = rec.duration, moveDuration = rec.moveDuration,
			rendered = #frames, fps = fps, bar = SP.BAR, parts = #SP.parts, aspects = SP.ASPECTS,
			scale = ch and ch:GetScale() or 1, root = root and { root.CFrame:GetComponents() } or nil,
			hipHeight = ch and ch:FindFirstChildOfClass("Humanoid") and ch:FindFirstChildOfClass("Humanoid").HipHeight or nil,
			rootSize = root and { root.Size.X, root.Size.Y, root.Size.Z } or nil }
		_G.SightOut[rec.key] = Http:JSONEncode({ meta = meta, frames = out })
		SP.results = SP.results or {}
		SP.results[rec.key] = { meta = meta, frames = out }
		SP.state = "done " .. rec.key .. " (" .. #out .. " frames from " .. #frames .. " rendered)"
	end)
end

function SP.status()
	return SP.state
end

-- ---- GUI that can cover the performer -------------------------------------------------------------------

local function udim2(u)
	return { r(u.X.Scale, 3), u.X.Offset, r(u.Y.Scale, 3), u.Y.Offset }
end

function SP.guis(center, radius)
	local out = {}
	local roots = { workspace, Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") }
	for _, rootNode in roots do
		for _, g in rootNode:GetDescendants() do
			if g:IsA("BillboardGui") or g:IsA("SurfaceGui") then
				local host = g.Adornee or g.Parent
				local pos
				if host and host:IsA("BasePart") then
					pos = host.Position
				elseif host and host:IsA("Attachment") then
					pos = host.WorldPosition
				end
				if pos and (pos - center).Magnitude <= radius then
					local text
					for _, d in g:GetDescendants() do
						if d:IsA("TextLabel") or d:IsA("TextButton") then
							text = d.Text
							break
						end
					end
					local row = { name = g.Name, class = g.ClassName, path = pathOf(g), host = host and (pathOf(host) .. "/" .. host.Name) or nil,
						pos = { r(pos.X), r(pos.Y), r(pos.Z) }, enabled = g.Enabled, alwaysOnTop = g.AlwaysOnTop, text = text,
						lightInfluence = r(g.LightInfluence, 2) }
					if g:IsA("BillboardGui") then
						row.size = udim2(g.Size)
						row.studsOffset = { g.StudsOffset.X, g.StudsOffset.Y, g.StudsOffset.Z }
						row.studsOffsetWorld = { g.StudsOffsetWorldSpace.X, g.StudsOffsetWorldSpace.Y, g.StudsOffsetWorldSpace.Z }
						row.extentsOffset = { g.ExtentsOffset.X, g.ExtentsOffset.Y, g.ExtentsOffset.Z }
						row.maxDistance = g.MaxDistance
					else
						row.face = g.Face.Name
						row.canvas = { g.CanvasSize.X, g.CanvasSize.Y }
						row.hostSize = host:IsA("BasePart") and { r(host.Size.X), r(host.Size.Y), r(host.Size.Z) } or nil
						row.pixelsPerStud = g.PixelsPerStud
						row.sizing = g.SizingMode.Name
					end
					table.insert(out, row)
				end
			end
		end
	end
	return out
end

-- ---- job 2: a venue as data ---------------------------------------------------------------------------------
-- opts: key, center (the stage, world), frame (CFrame: performer space -> world; default facing -Z at
-- center), radius (horizontal, default 150), up (default 150), down (default 30), chunk (parts per
-- piece, default 700). Every BasePart, visible or not, except characters, the ball and ClientFX effects.

local function hex(c)
	return string.format("%02x%02x%02x", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
end

function SP.dumpVenue(opts)
	local center = opts.center
	local frame = opts.frame or CFrame.new(center)
	local radius, up, down = opts.radius or 150, opts.up or 150, opts.down or 30
	local rows = {}
	for _, p in workspace:GetDescendants() do
		if p:IsA("BasePart") then
			local cat = category(p)
			local d = p.Position - center
			if cat and Vector3.new(d.X, 0, d.Z).Magnitude <= radius and d.Y <= up and d.Y >= -down then
				local tags = CS:GetTags(p)
				local fx = {}
				if p.Material == Enum.Material.Neon then table.insert(fx, "neon") end
				for _, t in tags do
					if SP.LIGHT_TAGS[t] then table.insert(fx, "lighttag") break end
				end
				for _, c in p:GetChildren() do
					if c:IsA("Light") then table.insert(fx, "light") break end
				end
				for _, c in p:GetDescendants() do
					if c:IsA("Beam") then table.insert(fx, "beam") break end
				end
				for _, c in p:GetDescendants() do
					if c:IsA("ParticleEmitter") then table.insert(fx, "particles") break end
				end
				if not p.CanQuery then table.insert(fx, "decor") end
				if p.Transparency >= 0.95 then table.insert(fx, "invisible") end
				local shape = p:IsA("Part") and p.Shape.Name or nil
				local w = { p.CFrame:GetComponents() }
				local l = { (frame:ToObjectSpace(p.CFrame)):GetComponents() }
				for i = 1, 12 do
					w[i] = r(w[i], i <= 3 and 3 or 5)
					l[i] = r(l[i], i <= 3 and 3 or 5)
				end
				table.insert(rows, {
					name = p.Name, class = p.ClassName, shape = shape, size = { r(p.Size.X), r(p.Size.Y), r(p.Size.Z) },
					cf = w, local_cf = l, transparency = r(p.Transparency, 3), color = hex(p.Color), material = p.Material.Name,
					canCollide = p.CanCollide, canQuery = p.CanQuery, anchored = p.Anchored, tags = tags, path = pathOf(p),
					category = cat, moving = movingOf(p, cat), fx = fx,
				})
			end
		end
	end
	local chunk = opts.chunk or 700
	local pieces = 0
	for i = 1, #rows, chunk do
		pieces += 1
		_G.SightOut[opts.key .. "_" .. pieces] = Http:JSONEncode(table.move(rows, i, math.min(i + chunk - 1, #rows), 1, {}))
	end
	-- the rest of the venue's context
	local beams = {}
	for _, p in CS:GetTagged("StageBeam") do
		if p:IsA("BasePart") and (p.Position - center).Magnitude < 250 then
			for _, b in p:GetDescendants() do
				if b:IsA("Beam") then
					local a0, a1 = b.Attachment0, b.Attachment1
					table.insert(beams, { part = pathOf(p) .. "/" .. p.Name, beam = b.Name, enabled = b.Enabled,
						from = a0 and { r(a0.WorldPosition.X), r(a0.WorldPosition.Y), r(a0.WorldPosition.Z) },
						to = a1 and { r(a1.WorldPosition.X), r(a1.WorldPosition.Y), r(a1.WorldPosition.Z) },
						width0 = b.Width0, width1 = b.Width1 })
				end
			end
		end
	end
	local moon, sun = Lighting:GetMoonDirection(), Lighting:GetSunDirection()
	_G.SightOut[opts.key .. "_meta"] = Http:JSONEncode({
		key = opts.key, center = { center.X, center.Y, center.Z }, frame = { frame:GetComponents() }, radius = radius, up = up, down = down,
		parts = #rows, pieces = pieces, guis = SP.guis(center, radius), beams = beams,
		moon = { r(moon.X, 4), r(moon.Y, 4), r(moon.Z, 4) }, sun = { r(sun.X, 4), r(sun.Y, 4), r(sun.Z, 4) }, clockTime = Lighting.ClockTime,
	})
	return string.format("%s: %d parts in %d pieces (pull sight:%s_1 .. _%d and sight:%s_meta)", opts.key, #rows, pieces, opts.key, pieces, opts.key)
end

-- ---- the pull, and cleanup ------------------------------------------------------------------------------------

local dev = Remotes:FindFirstChild("Dev")
if _G.SightPull then
	_G.SightPull:Disconnect()
end
if dev then
	_G.SightPull = dev.OnClientEvent:Connect(function(id, command, args)
		if command == "perf" and type(args) == "table" and type(args[2]) == "string" and args[2]:sub(1, 6) == "sight:" then
			local key = args[2]:sub(7)
			local v = _G.SightOut[key]
			dev:FireServer("__result", id, v ~= nil, v or ("no sight output " .. key))
		end
	end)
end

function SP.cleanup()
	pcall(function() RunService:UnbindFromRenderStep("SightProbeRec") end)
	for _, c in conns do
		c:Disconnect()
	end
	conns = {}
	if _G.SightPull then
		_G.SightPull:Disconnect()
		_G.SightPull = nil
	end
	SP.parts, SP.rec, SP.results = nil, nil, nil
	_G.SightOut = nil
	_G.SightProbe = nil
	return "sight probe removed"
end

_G.SightProbe = SP
return "installed"
