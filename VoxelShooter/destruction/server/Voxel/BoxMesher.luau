local BoxMesher = {}

export type Box = {
	Id: number,
	X: number,
	Y: number,
	Z: number,
	SizeX: number,
	SizeY: number,
	SizeZ: number,
}

function BoxMesher.Build(sizeX: number, sizeY: number, sizeZ: number, get: (number, number, number) -> number?): { Box }
	local boxes = {}
	local consumed = {}

	local function key(x: number, y: number, z: number): number
		return 1 + x + y * sizeX + z * sizeX * sizeY
	end

	local function matches(x: number, y: number, z: number, id: number): boolean
		return get(x, y, z) == id and not consumed[key(x, y, z)]
	end

	for z = 0, sizeZ - 1 do
		for y = 0, sizeY - 1 do
			for x = 0, sizeX - 1 do
				local id = get(x, y, z)

				if id and not consumed[key(x, y, z)] then
					local spanX = 1
					while x + spanX < sizeX and matches(x + spanX, y, z, id) do
						spanX += 1
					end

					local spanY = 1
					while y + spanY < sizeY do
						local rowMatches = true
						for offsetX = 0, spanX - 1 do
							if not matches(x + offsetX, y + spanY, z, id) then
								rowMatches = false
								break
							end
						end
						if not rowMatches then
							break
						end
						spanY += 1
					end

					local spanZ = 1
					while z + spanZ < sizeZ do
						local planeMatches = true
						for offsetY = 0, spanY - 1 do
							for offsetX = 0, spanX - 1 do
								if not matches(x + offsetX, y + offsetY, z + spanZ, id) then
									planeMatches = false
									break
								end
							end
							if not planeMatches then
								break
							end
						end
						if not planeMatches then
							break
						end
						spanZ += 1
					end

					for offsetZ = 0, spanZ - 1 do
						for offsetY = 0, spanY - 1 do
							for offsetX = 0, spanX - 1 do
								consumed[key(x + offsetX, y + offsetY, z + offsetZ)] = true
							end
						end
					end

					table.insert(boxes, {
						Id = id,
						X = x,
						Y = y,
						Z = z,
						SizeX = spanX,
						SizeY = spanY,
						SizeZ = spanZ,
					})
				end
			end
		end
	end

	return boxes
end

return BoxMesher
