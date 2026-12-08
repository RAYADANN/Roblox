local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local Logger = require(Shared.Util.Logger)

local VoxelPalette = {}

local log = Logger.new("VoxelPalette")
local entries = {}
local lookup = {}
local count = 0
local overflowed = false
local tint = nil

-- a colour transform applied to every entry as it is registered, or nil for none.
--
-- this is how a map gets a skin without a second copy of it existing. set before
-- voxelising and every colour the map produces comes out transformed; the geometry,
-- the materials and the dedup are all untouched.
--
-- the palette is NOT part of the snapshot, so a skin change needs a rebuild rather
-- than a restore. whoever sets this owns knowing that.
function VoxelPalette.SetTint(transform: ((Color3) -> Color3)?)
	tint = transform
end

function VoxelPalette.Tinted(): boolean
	return tint ~= nil
end

-- transparency, reflectance and the material variant are part of the key, not
-- decoration on top of it. two parts of the same colour and material but different
-- transparency are different materials as far as the mesher is concerned: merging a
-- window into the wall around it would make the window opaque, which is the bug this
-- fixes. a variant is the same story -- two walls sharing a base material but carrying
-- different variants would merge and one of them would come out wearing the other's
-- texture.
--
-- quantised to whole percent so authored values that differ by a rounding error do
-- not each claim a palette entry.
local function faceValue(value: Enum.SurfaceType?): number
	return if typeof(value) == "EnumItem" then value.Value else Enum.SurfaceType.Smooth.Value
end

local function keyFor(
	color: Color3,
	material: Enum.Material,
	transparency: number,
	reflectance: number,
	variant: string,
	top: Enum.SurfaceType,
	bottom: Enum.SurfaceType,
	left: Enum.SurfaceType,
	right: Enum.SurfaceType,
	front: Enum.SurfaceType,
	back: Enum.SurfaceType
): string
	return `{math.round(color.R * 255)},{math.round(color.G * 255)},{math.round(color.B * 255)}`
		.. `,{material.Value},{math.round(transparency * 100)},{math.round(reflectance * 100)},{variant}`
		.. `,{faceValue(top)},{faceValue(bottom)},{faceValue(left)},{faceValue(right)},{faceValue(front)},{faceValue(back)}`
end

function VoxelPalette.Register(
	color: Color3,
	material: Enum.Material,
	name: string?,
	transparency: number?,
	reflectance: number?,
	variant: string?,
	top: Enum.SurfaceType?,
	bottom: Enum.SurfaceType?,
	left: Enum.SurfaceType?,
	right: Enum.SurfaceType?,
	front: Enum.SurfaceType?,
	back: Enum.SurfaceType?
): number
	local clear = math.clamp(transparency or 0, 0, 1)
	local shine = math.clamp(reflectance or 0, 0, 1)
	local skin = variant or ""
	local topFace = top or Enum.SurfaceType.Smooth
	local bottomFace = bottom or Enum.SurfaceType.Smooth
	local leftFace = left or Enum.SurfaceType.Smooth
	local rightFace = right or Enum.SurfaceType.Smooth
	local frontFace = front or Enum.SurfaceType.Smooth
	local backFace = back or Enum.SurfaceType.Smooth

	local key = keyFor(color, material, clear, shine, skin, topFace, bottomFace, leftFace, rightFace, frontFace, backFace)
	local existing = lookup[key]
	if existing then
		return existing
	end

	-- past the cap everything falls back to the default entry, which means a map that
	-- overflows quietly renders large parts of itself in the wrong colour and material.
	-- once, not per part: this runs for every source part in the map.
	if count >= VoxelConfig.MaxPaletteEntries then
		if not overflowed then
			overflowed = true
			log:Warn(
				`palette is full at {VoxelConfig.MaxPaletteEntries} entries.`,
				`everything past this renders as {VoxelConfig.DefaultMaterial} --`,
				`the map has more unique colour/material/transparency combinations than the cap allows`
			)
		end
		return 1
	end

	-- keyed on the ORIGINAL colour, stored as the tinted one.
	--
	-- keying on the tint would let two different source materials that happen to
	-- land on the same gold collapse into one entry -- and they would then share a
	-- transparency and a variant they were never authored with. the map keeps every
	-- distinction it was built with; only what is drawn changes.
	count += 1
	lookup[key] = count
	entries[count] = {
		Id = count,
		Color = if tint then tint(color) else color,
		Material = material,
		Transparency = clear,
		Reflectance = shine,
		Variant = skin,
		Name = name or `Voxel{count}`,
		TopSurface = topFace,
		BottomSurface = bottomFace,
		LeftSurface = leftFace,
		RightSurface = rightFace,
		FrontSurface = frontFace,
		BackSurface = backFace,
	}

	return count
end

function VoxelPalette.Get(id: number)
	return entries[id] or entries[1]
end

function VoxelPalette.Count(): number
	return count
end

function VoxelPalette.Clear()
	table.clear(entries)
	table.clear(lookup)
	count = 0
	overflowed = false

	local fallback = VoxelConfig.Materials[VoxelConfig.DefaultMaterial]
	VoxelPalette.Register(fallback.Color, fallback.Material, VoxelConfig.DefaultMaterial)
end

VoxelPalette.Clear()

return VoxelPalette
