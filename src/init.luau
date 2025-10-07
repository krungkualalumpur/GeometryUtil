--!strict
--services
--packages
--modules
--types
--constants
--remotes
--variables
--references
--local functions
local function v3Fn(v3: Vector3, fn: (v3: Vector3, axis: Enum.Axis) -> number)
	return Vector3.new(fn(v3, Enum.Axis.X), fn(v3, Enum.Axis.Y), fn(v3, Enum.Axis.Z))
end

local function getLongestAxis(v3: Vector3)
	local maxLength = -math.huge
	local longestAxis
	if v3.X > maxLength then
		maxLength = v3.X
		longestAxis = Enum.Axis.X
	end
	if v3.Y > maxLength then
		maxLength = v3.Y
		longestAxis = Enum.Axis.Y
	end
	if v3.Z > maxLength then
		maxLength = v3.Z
		longestAxis = Enum.Axis.Z
	end
	return longestAxis, maxLength
end

local function getShortestAxis(v3: Vector3)
	local minLength = math.huge
	local shortestAxis
	if v3.X < minLength then
		minLength = v3.X
		shortestAxis = Enum.Axis.X
	end
	if v3.Y < minLength then
		minLength = v3.Y
		shortestAxis = Enum.Axis.Y
	end
	if v3.Z < minLength then
		minLength = v3.Z
		shortestAxis = Enum.Axis.Z
	end
	return shortestAxis, minLength
end

--class
local util = {}

function isRightTriangle(endPoints: { [number]: Vector3 })
	local rightAngleIndex, minDotProduct = 1, math.huge

	for i, v3 in pairs(endPoints) do
		local pt1, pt2

		for i2, v32 in pairs(endPoints) do
			if i2 ~= i then
				if pt1 == nil then
					pt1 = v32
				elseif pt2 == nil then
					pt2 = v32
				end
			end
		end

		local dotProduct = math.abs((pt1 - v3).Unit:Dot((pt2 - v3).Unit))

		if dotProduct < minDotProduct then
			rightAngleIndex = i
			minDotProduct = dotProduct
		end
	end

	return if math.round(minDotProduct * 10000) / 10000 == 0 then true else false, rightAngleIndex, minDotProduct
end

function renderRightAngleTriangle(endPoints: { [number]: Vector3 })
	assert(#endPoints == 3, "End points has to have n of 3!")

	local cf, size

	local rightTriangle, rightAngleIndex = isRightTriangle(endPoints)
	assert(rightTriangle, "end point is not right triangle!")

	local function sort()
		endPoints[1], endPoints[rightAngleIndex] = endPoints[rightAngleIndex], endPoints[1]
	end

	sort()

	local pos = (endPoints[3] + endPoints[2]) * 0.5

	local vY = (endPoints[3] - endPoints[1]).Unit
	local vZ = (endPoints[2] - endPoints[1]).Unit
	local vX = vY.Unit:Cross(vZ.Unit)

	cf, size =
		CFrame.fromMatrix(pos, -vX, vY, -vZ),
		Vector3.new(1, (endPoints[1] - endPoints[3]).Magnitude, (endPoints[1] - endPoints[2]).Magnitude)

	local wedge = Instance.new("WedgePart")
	wedge.Anchored = true
	wedge.CFrame = cf
	wedge.Size = size
	wedge.Parent = workspace

	return wedge
end

function getRightTriangleBoundingBox(endPoints: { [number]: Vector3 })
	assert(#endPoints == 3, "End points has to have n of 3!")

	local cf, size

	local rightTriangle, rightAngleIndex = isRightTriangle(endPoints)
	assert(rightTriangle, "end point is not right triangle!")

	local function sort()
		endPoints[1], endPoints[rightAngleIndex] = endPoints[rightAngleIndex], endPoints[1]
	end

	sort()

	local pos = (endPoints[3] + endPoints[2]) * 0.5

	local vY = (endPoints[3] - endPoints[1]).Unit
	local vZ = (endPoints[2] - endPoints[1]).Unit
	local vX = vY.Unit:Cross(vZ.Unit)

	cf, size =
		CFrame.fromMatrix(pos, -vX, vY, -vZ),
		Vector3.new(1, (endPoints[1] - endPoints[3]).Magnitude, (endPoints[1] - endPoints[2]).Magnitude)

	return cf, size
end

function util.slice(part: BasePart, pos: Vector3, sliceAxis: Enum.Axis)
	local parts = {}

	for i = -1, 1, 2 do
		local _pos0 = v3Fn(part.CFrame:PointToObjectSpace(pos), function(v3: Vector3, axis: Enum.Axis)
			return math.clamp(v3[axis.Name], -part.Size[axis.Name] * 0.5, part.Size[axis.Name] * 0.5)
		end)

		local offset = (i * part.Size * 0.5 - _pos0) / 2
		local _pos = (_pos0 + offset) * Vector3.FromAxis(sliceAxis)

		local oriCf = part.CFrame - part.CFrame.Position
		local cf = CFrame.new(part.CFrame:PointToWorldSpace(_pos)) * oriCf

		local size = (part.Size - (part.Size * Vector3.FromAxis(sliceAxis)))
			+ Vector3.FromAxis(sliceAxis) * offset:Abs() * 2

		local _, shortestLength = getShortestAxis(size)

		if shortestLength <= 0 then
			continue
		end

		local _part = part:Clone()
		_part.CFrame, _part.Size = cf, size
		_part.Size = size
		_part:ClearAllChildren()

		_part.Parent = part.Parent

		table.insert(parts, _part)
	end
	return parts
end

function util.subdivide(part: BasePart, subScale: number)
	local cf0, sizeV30 = part.CFrame, part.Size

	local parts: { BasePart } = {}

	local ceiledSize = Vector3.new(
		math.ceil(part.Size.X / subScale) * subScale,
		math.ceil(part.Size.Y / subScale) * subScale,
		math.ceil(part.Size.Z / subScale) * subScale
	)

	local function subDivideByAxis(part: BasePart, axis: Enum.Axis)
		local x, y, z = -ceiledSize.X * 0.5, -ceiledSize.Y * 0.5, -ceiledSize.Z * 0.5

		local queue = { part }

		local subDividedParts = {}

		while #queue > 0 do
			local prev = queue[1]

			if axis == Enum.Axis.X then
				x += subScale
			elseif axis == Enum.Axis.Y then
				y += subScale
			elseif axis == Enum.Axis.Z then
				z += subScale
			end

			local slice = util.slice(
				queue[1],
				if axis == Enum.Axis.X
					then cf0 * Vector3.new(x, 0, 0)
					elseif axis == Enum.Axis.Y then cf0 * Vector3.new(0, y, 0)
					else cf0 * Vector3.new(0, 0, z),
				axis
			)

			table.remove(queue, 1)
			table.insert(queue, slice[2])

			table.insert(subDividedParts, slice[1])

			if prev then
				prev:Destroy()
			end
		end

		return subDividedParts
	end

	local function subdivide(subdivided: { BasePart }, axis: Enum.Axis?, output: {}?): { BasePart }
		local _output = output or {}

		local axes = Enum.Axis:GetEnumItems() :: { Enum.Axis }
		local _axis = axis or axes[1]

		local function register(part: BasePart)
			table.insert(_output, part)
		end

		local function deregister(part: BasePart)
			local existingIndex = table.find(_output, part)
			if existingIndex then
				table.remove(_output, existingIndex)
			end
		end

		for _, subdividedPart in pairs(subdivided) do
			local axisIndex = table.find(axes, _axis)
			if axisIndex then
				local nextAxis = axes[axisIndex + 1]
				local subdividedParts = subDivideByAxis(subdividedPart, _axis)

				for _, v in pairs(subdividedParts) do
					register(v)
				end

				if nextAxis then
					subdivide(subdividedParts, nextAxis, _output)
				end

				deregister(subdividedPart)
			end
		end
		return _output
	end

	return subdivide({ part })
end

function util.renderTriangle(endPoints: { [number]: Vector3 })
	assert(#endPoints == 3, "End points has to have n of 3!")

	local longestLength, pt1, pt2 = -math.huge, nil, nil
	local otherPt

	for k, v3 in pairs(endPoints) do
		for k2, v32 in pairs(endPoints) do
			if v32 ~= v3 then
				local length = (v32 - v3).Magnitude
				if longestLength < length then
					longestLength, pt1, pt2 = length, v32, v3

					for k3, v33 in pairs(endPoints) do
						if k3 ~= k and k3 ~= k2 then
							otherPt = v33
							break
						end
					end
				end
			end
		end
	end
	assert(pt1 and pt2 and otherPt, "Positions incomplete!")

	local dot = (otherPt - pt1).Unit:Dot((pt2 - pt1).Unit)
	local hypotenous = (pt1 - otherPt).Magnitude

	local p3 = pt1 + (pt2 - pt1).Unit * hypotenous * dot

	local output = {
		renderRightAngleTriangle({ pt1, otherPt, p3 }),
		renderRightAngleTriangle({ pt2, otherPt, p3 }),
	}
	return output
end

function util.getTriangleBoundingBox(endPoints: { [number]: Vector3 })
	assert(#endPoints == 3, "End points has to have n of 3!")

	local longestLength, pt1, pt2 = -math.huge, nil, nil
	local otherPt

	for k, v3 in pairs(endPoints) do
		for k2, v32 in pairs(endPoints) do
			if v32 ~= v3 then
				local length = (v32 - v3).Magnitude
				if longestLength < length then
					longestLength, pt1, pt2 = length, v32, v3

					for k3, v33 in pairs(endPoints) do
						if k3 ~= k and k3 ~= k2 then
							otherPt = v33
							break
						end
					end
				end
			end
		end
	end
	assert(pt1 and pt2 and otherPt, "Positions incomplete!")

	local dot = (otherPt - pt1).Unit:Dot((pt2 - pt1).Unit)
	local hypotenous = (pt1 - otherPt).Magnitude

	local p3 = pt1 + (pt2 - pt1).Unit * hypotenous * dot

	local cf1, size1 = getRightTriangleBoundingBox({ pt1, otherPt, p3 })
	local cf2, size2 = getRightTriangleBoundingBox({ pt2, otherPt, p3 })

	return cf1, cf2, size1, size2
end

function util.fillPolygon(endPoints: { [number]: Vector3 })
	local queue = table.clone(endPoints)
	local triangles = {}

	local function getPrevPoint(ptIndex: number)
		assert(#queue > 0, "Queue is empty")

		local prevPtIndex = (ptIndex - 2) % #queue + 1
		local prevPt = queue[prevPtIndex]
		return prevPt or getPrevPoint(prevPtIndex)
	end
	local function getNextPoint(ptIndex: number)
		assert(#queue > 0, "Queue is empty")

		local nextPtIndex = ptIndex % #queue + 1
		local nextPt = queue[nextPtIndex]
		return nextPt or getNextPoint(nextPtIndex)
	end

	local function isEar(ptIndex: number)
		local prevPoint, currentPoint, nextPoint = getPrevPoint(ptIndex), queue[ptIndex], getNextPoint(ptIndex)
		--print(ptIndex, queue)
		local isConvex = if (prevPoint - currentPoint).Unit:Cross((nextPoint - currentPoint).Unit).Y > 0
			then true
			else false --temporary, use cframe later

		local hasPointInside = false

		local theta = math.deg(math.acos((prevPoint - currentPoint).Unit:Dot((nextPoint - currentPoint).Unit)))

		for _, v3 in pairs(queue) do
			if v3 ~= prevPoint and v3 ~= currentPoint and v3 ~= nextPoint then
				local beta = math.deg(math.acos((prevPoint - currentPoint).Unit:Dot((v3 - currentPoint).Unit)))
				if beta > theta then
					hasPointInside = false
					break
				else
					hasPointInside = true
				end
			end
			if not hasPointInside then
				break
			end
		end

		return isConvex and not hasPointInside
	end

	local function dequeue(index: number)
		table.remove(queue, index)
	end

	local function pointIs180Degrees(ptIndex: number)
		local prevPoint, currentPoint, nextPoint = getPrevPoint(ptIndex), queue[ptIndex], getNextPoint(ptIndex)
		return if (prevPoint - currentPoint).Unit:Cross((nextPoint - currentPoint).Unit).Y == 0 then true else false
	end

	local function remove180DegreePoints()
		for i = 1, #queue do
			if pointIs180Degrees(i) then
				dequeue(i)
				remove180DegreePoints()
				break
			end
		end
	end

	remove180DegreePoints()

	while #queue >= 3 do
		local queueIndex = 1

		local function earClip()
			local ear = isEar(queueIndex)

			if ear then
				table.insert(triangles, { getPrevPoint(queueIndex), queue[queueIndex], getNextPoint(queueIndex) })

				dequeue(queueIndex)
			else
				queueIndex += 1
				earClip()
			end

			-- task.wait()
		end
		earClip()
	end

	return triangles
end

return util
