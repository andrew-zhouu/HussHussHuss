-- Moments: the dice for optional, expressive layers (a cheer on top of the cheer, a guest's
-- drawn-out HUUUSS!, a chorus of whistles), so a repeated event never sounds quite the same.
-- Never for what must be dependable: the HUSS's contact, a show-off's impact, the chant itself and
-- the achievement cues always play; moments only add to them.
--
-- A moment is data (SoundBank.moments): how likely, how often at most, whether it is one of the
-- biggest, how many of the optional layers it takes and for how long, and its variants, weighted.
-- The rules that keep the randomness coherent:
--   cooldown          a moment does not come again within its cooldown
--   big               the biggest reactions are never within BIG_GAP of each other
--   MAX_LAYERS        never more optional layers sounding at once than this; a moment counts only
--                     those of its own `priority` or higher (default 2), so a chant's chatter
--                     (priority 1) never crowds out a show-off's extras (3)
--   no repeats        a variant is never chosen twice running (with four or more, nor the one
--                     before); `when` keeps a variant to the contexts it suits
-- `roll` decides and remembers; the caller (CrowdReact) performs the variant it returns.

local SoundBank = require(script.Parent.SoundBank)

local Moments = {}

Moments.scale = 1 -- the sound lab: 0 (never), 1, 2, or math.huge (always, cooldowns too)
Moments.MAX_LAYERS = 3
Moments.BIG_GAP = 25 -- seconds
Moments.log = {} -- the last decisions, newest last (the sound lab shows them)

local function newWorld()
	return { last = {}, recent = {}, busy = {}, lastBig = -math.huge }
end
local live = newWorld()

-- Whether `name` plays now and as what: the variant's name, or nil and why not. `scale` is the
-- chance's multiplier (Moments.scale unless given).
local function decide(world, name: string, spec, ctx, clock: number, scale: number?): (string?, string)
	scale = scale or Moments.scale
	local always = scale == math.huge
	if not always then
		local last = world.last[name]
		if last and clock - last < (spec.cooldown or 0) then
			return nil, "cooldown"
		end
		if spec.big and clock - world.lastBig < Moments.BIG_GAP then
			return nil, "too soon after a big one"
		end
	end
	local priority = spec.priority or 2
	local busy = 0
	for index = #world.busy, 1, -1 do
		local layer = world.busy[index]
		if layer.untilClock <= clock then
			table.remove(world.busy, index)
		elseif layer.priority >= priority then
			busy += 1
		end
	end
	if busy + (spec.layers or 1) > Moments.MAX_LAYERS then
		return nil, "enough at once"
	end
	local chance = spec.chance
	if type(chance) == "function" then
		chance = chance(ctx)
	end
	chance = math.clamp((chance or 1) * scale, 0, 1)
	if not always and math.random() >= chance then
		return nil, string.format("dice (%d%%)", math.floor(chance * 100 + 0.5))
	end
	-- Which variant: weighted, leaving out the recent ones and those not for this context.
	local recent = world.recent[name] or {}
	local function poolOf(skipRecent: boolean)
		local pool, total = {}, 0
		for _, variant in spec.variants do
			local ok = not variant.when or variant.when(ctx)
			if ok and skipRecent and #spec.variants > 1 and table.find(recent, variant.name) then
				ok = false
			end
			if ok then
				table.insert(pool, variant)
				total += variant.weight or 1
			end
		end
		return pool, total
	end
	local pool, total = poolOf(true)
	if #pool == 0 then
		pool, total = poolOf(false)
	end
	if #pool == 0 then
		return nil, "nothing suits"
	end
	local pick = math.random() * total
	local chosen = pool[#pool]
	for _, variant in pool do
		pick -= variant.weight or 1
		if pick <= 0 then
			chosen = variant
			break
		end
	end
	world.last[name] = clock
	if spec.big then
		world.lastBig = clock
	end
	for _ = 1, spec.layers or 1 do
		table.insert(world.busy, { untilClock = clock + (spec.length or 1.5), priority = priority })
	end
	table.insert(recent, chosen.name)
	while #recent > (#spec.variants >= 4 and 2 or 1) do
		table.remove(recent, 1)
	end
	world.recent[name] = recent
	return chosen.name, "plays"
end

-- Rolls moment `name` in a context ({ hype, fraction, ... }). Returns the variant to perform, or nil.
function Moments.roll(name: string, ctx): string?
	local spec = SoundBank.moments[name]
	if not spec then
		return nil
	end
	local variant, why = decide(live, name, spec, ctx or {}, os.clock())
	table.insert(Moments.log, name .. ": " .. (variant or why))
	while #Moments.log > 8 do
		table.remove(Moments.log, 1)
	end
	return variant
end

-- Rolls a moment whose spec is given rather than in SoundBank.moments (the places' ambience, the
-- DJs: MusicBank), with the same rules and the same memory, so at priority 0 it waits while the
-- crowd celebrates and never takes a celebration's place. options: scale (the chance's multiplier,
-- default Moments.scale), quiet (left out of the log).
function Moments.rollWith(name: string, spec, ctx, options): string?
	local variant, why = decide(live, name, spec, ctx or {}, os.clock(), options and options.scale)
	if not (options and options.quiet) then
		table.insert(Moments.log, name .. ": " .. (variant or why))
		while #Moments.log > 8 do
			table.remove(Moments.log, 1)
		end
	end
	return variant
end

-- Forgets every cooldown and what played (the sound lab, before comparing).
function Moments.reset()
	live = newWorld()
	table.clear(Moments.log)
end

-- A dry run: `count` of moment `name`, `spacing` seconds apart, with fresh memory and no sound.
-- Returns how often each variant played and why the rest did not.
function Moments.simulate(name: string, count: number, spacing: number, ctx): { [string]: number }
	local spec = SoundBank.moments[name]
	local tally = {}
	if not spec then
		return tally
	end
	local world = newWorld()
	for index = 1, count do
		local variant, why = decide(world, name, spec, ctx or {}, index * spacing)
		local key = variant or why
		tally[key] = (tally[key] or 0) + 1
	end
	return tally
end

return Moments
