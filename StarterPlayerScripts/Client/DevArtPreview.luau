--!native
-- The dev-only art preview: shows the collection art in a Studio playtest before its atlases are
-- uploaded. tools/ui/art_preview.py writes the pictures as data into devart/ (git-ignored); only the
-- dev build carries it (dev.project.json: StarterPlayerScripts.DevArt, optional). This decodes each
-- picture (base64, then deflate) into an EditableImage and hands it to Art.override, a few
-- milliseconds a frame so nothing hitches. Studio only; without the data it does nothing.
-- The Glaze icon atlas comes the same way (kind `icons`) and goes to Icons.override.
-- UI lab: `art preview on|off|status`.

local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")

local Art = require(script.Parent.UI.Art)
local Icons = require(script.Parent.UI.Icons)

local DevArtPreview = {}

local BUDGET = 0.006 -- seconds of decoding per frame
local images = {} -- "kind:index" -> EditableImage
DevArtPreview.status = "off"
DevArtPreview.seconds = 0
DevArtPreview.loaded = Instance.new("BindableEvent") -- fires when every picture is in

local sliceStart = 0
local function yieldIfDue()
	if os.clock() - sliceStart > BUDGET then
		task.wait()
		sliceStart = os.clock()
	end
end

-- ---- base64 ------------------------------------------------------------------------------------------
local B64 = {}
do
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do
		B64[string.byte(alphabet, i)] = i - 1
	end
end

local function unbase64(text: string): buffer
	local n = #text
	local pad = 0
	if string.sub(text, -2) == "==" then
		pad = 2
	elseif string.sub(text, -1) == "=" then
		pad = 1
	end
	local out = buffer.create(n // 4 * 3 - pad)
	local o = 0
	local length = buffer.len(out)
	for i = 1, n - 3, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local v = B64[a] * 262144 + B64[b] * 4096 + (B64[c] or 0) * 64 + (B64[d] or 0)
		buffer.writeu8(out, o, v // 65536)
		if o + 1 < length then
			buffer.writeu8(out, o + 1, (v // 256) % 256)
		end
		if o + 2 < length then
			buffer.writeu8(out, o + 2, v % 256)
		end
		o += 3
		if i % 16384 == 1 then
			yieldIfDue()
		end
	end
	return out
end

-- ---- inflate (RFC 1951), with lookup tables ---------------------------------------------------------
local LBASE = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 }
local LEXT = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
local DBASE = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577 }
local DEXT = { 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13 }
local ORDER = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }

-- A decoding table indexed by the next `bits` bits (codes are read bit-reversed): each entry is
-- symbol * 16 + length.
local function huffman(lengths, n: number)
	local maxLen = 0
	for s = 0, n - 1 do
		if lengths[s] > maxLen then
			maxLen = lengths[s]
		end
	end
	local count = {}
	for l = 0, 15 do
		count[l] = 0
	end
	for s = 0, n - 1 do
		count[lengths[s]] += 1
	end
	count[0] = 0
	local nextCode = {}
	local code = 0
	for l = 1, 15 do
		code = (code + count[l - 1]) * 2
		nextCode[l] = code
	end
	local size = bit32.lshift(1, maxLen)
	local lookup = buffer.create(size * 4)
	for s = 0, n - 1 do
		local l = lengths[s]
		if l > 0 then
			local c = nextCode[l]
			nextCode[l] += 1
			-- reverse the code's bits
			local r = 0
			for _ = 1, l do
				r = r * 2 + c % 2
				c = c // 2
			end
			local step = bit32.lshift(1, l)
			local entry = s * 16 + l
			for i = r, size - 1, step do
				buffer.writeu32(lookup, i * 4, entry)
			end
		end
	end
	return lookup, maxLen
end

local function inflate(src: buffer, outSize: number): buffer
	local out = buffer.create(outSize)
	local op = 0
	local pos = 2 -- skip the zlib header
	local len = buffer.len(src)
	local bitbuf, bitcnt = 0, 0

	local function need(n: number)
		while bitcnt < n do
			local byte = 0
			if pos < len then
				byte = buffer.readu8(src, pos)
			end
			pos += 1
			bitbuf += bit32.lshift(byte, bitcnt)
			bitcnt += 8
		end
	end
	local function bits(n: number): number
		if n == 0 then
			return 0
		end
		need(n)
		local v = bit32.band(bitbuf, bit32.lshift(1, n) - 1)
		bitbuf = bit32.rshift(bitbuf, n)
		bitcnt -= n
		return v
	end
	local function decode(lookup: buffer, maxLen: number): number
		need(maxLen)
		local entry = buffer.readu32(lookup, bit32.band(bitbuf, bit32.lshift(1, maxLen) - 1) * 4)
		local l = entry % 16
		bitbuf = bit32.rshift(bitbuf, l)
		bitcnt -= l
		return entry // 16
	end

	local fixedL, fixedLMax, fixedD, fixedDMax
	repeat
		local last = bits(1)
		local kind = bits(2)
		if kind == 0 then
			-- A stored block starts on a byte: drop the partial byte, and give back whole bytes the bit
			-- reader had already taken.
			pos -= bitcnt // 8
			bitbuf, bitcnt = 0, 0
			local n = buffer.readu16(src, pos)
			pos += 4
			buffer.copy(out, op, src, pos, n)
			pos += n
			op += n
		else
			local lcode, lmax, dcode, dmax
			if kind == 1 then
				if not fixedL then
					local l = {}
					for s = 0, 287 do
						l[s] = s < 144 and 8 or s < 256 and 9 or s < 280 and 7 or 8
					end
					fixedL, fixedLMax = huffman(l, 288)
					local d = {}
					for s = 0, 29 do
						d[s] = 5
					end
					fixedD, fixedDMax = huffman(d, 30)
				end
				lcode, lmax, dcode, dmax = fixedL, fixedLMax, fixedD, fixedDMax
			elseif kind == 2 then
				local nlen, ndist, ncode = bits(5) + 257, bits(5) + 1, bits(4) + 4
				local cl = {}
				for i = 0, 18 do
					cl[i] = 0
				end
				for i = 1, ncode do
					cl[ORDER[i]] = bits(3)
				end
				local clcode, clmax = huffman(cl, 19)
				local lengths, idx = {}, 0
				while idx < nlen + ndist do
					local sym = decode(clcode, clmax)
					if sym < 16 then
						lengths[idx] = sym
						idx += 1
					else
						local v, rep = 0, 0
						if sym == 16 then
							v, rep = lengths[idx - 1], 3 + bits(2)
						elseif sym == 17 then
							rep = 3 + bits(3)
						else
							rep = 11 + bits(7)
						end
						for _ = 1, rep do
							lengths[idx] = v
							idx += 1
						end
					end
				end
				local ll, dl = {}, {}
				for i = 0, nlen - 1 do
					ll[i] = lengths[i]
				end
				for i = 0, ndist - 1 do
					dl[i] = lengths[nlen + i]
				end
				lcode, lmax = huffman(ll, nlen)
				dcode, dmax = huffman(dl, ndist)
			else
				error("inflate: bad block type")
			end
			local counter = 0
			while true do
				local sym = decode(lcode, lmax)
				if sym < 256 then
					buffer.writeu8(out, op, sym)
					op += 1
				elseif sym == 256 then
					break
				else
					sym -= 257
					local length = LBASE[sym + 1] + bits(LEXT[sym + 1])
					local ds = decode(dcode, dmax)
					local dist = DBASE[ds + 1] + bits(DEXT[ds + 1])
					if dist >= length then
						buffer.copy(out, op, out, op - dist, length)
						op += length
					else
						for _ = 1, length do
							buffer.writeu8(out, op, buffer.readu8(out, op - dist))
							op += 1
						end
					end
				end
				counter += 1
				if counter >= 8192 then
					counter = 0
					yieldIfDue()
				end
			end
		end
	until last == 1
	assert(op == outSize, "inflate: got " .. op .. " of " .. outSize .. " bytes")
	return out
end

-- ---- loading ----------------------------------------------------------------------------------------

local function dataFolder(): Instance?
	return script.Parent.Parent:FindFirstChild("DevArt")
end

function DevArtPreview.available(): boolean
	return RunService:IsStudio() and dataFolder() ~= nil
end

-- Whether a picture of the data already has an uploaded atlas, which the game then draws instead.
local function uploaded(kind: string, index: number): boolean
	if kind == "icons" then
		return Icons.GLAZE ~= ""
	end
	local pictures = Art.pictures[kind]
	local picture = pictures and pictures[index]
	return picture ~= nil and (Art.ATLASES[picture.atlas] or "") ~= ""
end

-- True when some picture the game can draw has no uploaded atlas yet, so the preview has work to do.
function DevArtPreview.needed(): boolean
	if Icons.GLAZE == "" then
		return true
	end
	for kind, pictures in Art.pictures do
		for index in pictures do
			if not uploaded(kind, index) then
				return true
			end
		end
	end
	return false
end

-- Decodes the pictures in the data and points Art at them. Runs in its own thread; `done(count)`.
-- Only pictures whose atlas has no uploaded id are shown, so a playtest draws the uploaded atlases
-- wherever they exist; `force` shows every picture in the data (for art changed since its upload).
function DevArtPreview.load(done, force: boolean?)
	if DevArtPreview.status == "loading" then
		return
	end
	local folder = dataFolder()
	if not RunService:IsStudio() or not folder then
		DevArtPreview.status = "no data"
		return
	end
	if not force and not DevArtPreview.needed() then
		DevArtPreview.status = "not needed: every atlas is uploaded"
		return
	end
	DevArtPreview.status = "loading"
	task.spawn(function()
		local started = os.clock()
		sliceStart = os.clock()
		-- Gather the parts of each picture. A data module that will not load stops the preview with
		-- the reason (the status says so) rather than leaving it "loading".
		local pictures = {}
		local gathered, problem = pcall(function()
			for _, module in folder:GetChildren() do
				if module:IsA("ModuleScript") then
					local part = require(module)
					assert(type(part) == "table" and part.kind and part.index and part.part and part.parts and part.size and part.data, module.Name .. " is not preview data")
					local key = part.kind .. ":" .. part.index
					pictures[key] = pictures[key] or { kind = part.kind, index = part.index, size = part.size, total = part.parts, parts = {} }
					pictures[key].parts[part.part] = part.data
					yieldIfDue()
				end
			end
		end)
		if not gathered then
			DevArtPreview.status = "failed: " .. tostring(problem)
			warn("[DevArtPreview] " .. DevArtPreview.status)
			return
		end
		local count = 0
		local keys = {}
		for key in pictures do
			table.insert(keys, key)
		end
		table.sort(keys)
		for _, key in keys do
			local picture = pictures[key]
			if not force and uploaded(picture.kind, picture.index) then
				continue
			end
			local ok, problem = pcall(function()
				for number = 1, picture.total do
					assert(picture.parts[number], "part " .. number .. " of " .. picture.total .. " is missing")
				end
				local pixels = inflate(unbase64(table.concat(picture.parts)), picture.size * picture.size * 4)
				local size = Vector2.new(picture.size, picture.size)
				local image = images[key]
				if not image then
					image = AssetService:CreateEditableImage({ Size = size })
					images[key] = image
				end
				image:WritePixelsBuffer(Vector2.zero, size, pixels)
				if picture.kind == "icons" then
					-- The Glaze icon atlas (art_preview.py `icons`): while it has no uploaded id, or forced.
					Icons.override(Content.fromObject(image))
				else
					Art.override(picture.kind, picture.index, Content.fromObject(image))
				end
			end)
			if ok then
				count += 1
			else
				warn("[DevArtPreview] " .. key .. ": " .. tostring(problem))
			end
			yieldIfDue()
		end
		DevArtPreview.seconds = os.clock() - started
		DevArtPreview.status = string.format("on: %d pictures in %.2f s", count, DevArtPreview.seconds)
		DevArtPreview.loaded:Fire(count)
		if done then
			done(count)
		end
	end)
end

-- Takes the pictures away again (Art falls back to the atlases, or the stand-in icons).
function DevArtPreview.unload()
	for key, image in images do
		local kind, index = string.match(key, "^(%a+):(%d+)$")
		if kind == "icons" then
			Icons.override(nil)
		else
			Art.override(kind, tonumber(index), nil)
		end
		image:Destroy()
	end
	table.clear(images)
	DevArtPreview.status = "off"
end

return DevArtPreview
