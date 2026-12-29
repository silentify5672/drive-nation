-- StuntPhysics (26 Nov, creator: "make sure that the jumps dont land awkwardly... better air time especially if
-- they have more speed"). Used by StuntClient (your own car) and by the Studio ramp test rig, so tests match play.
-- In the air in Rustvale (StuntZones):
--   * Float: part of gravity is taken away. More speed at take-off = more float (x0.62 gravity slow, x0.45 fast),
--     so fast cars fly longer and higher.
--   * Level: the car gently keeps level (nose a little down) while it flies.
--   * Soft landing: just before touching down the car turns to match the slope it will land on, and the part of
--     its speed going INTO the ground is capped, so it lands on its wheels and keeps rolling (no nose-dives, no slams).
local Zones = require(script.Parent:WaitForChild("StuntZones"))

local P = {}
P.AIR_DELAY = 0.12 -- s in the air before anything starts (not on small bumps)
-- (3 Dec, creator: "give them more air time") was 0.38 / 0.55: now about a third longer in the air
P.FLOAT_SLOW, P.FLOAT_FAST = 0.52, 0.66 -- share of gravity taken away at <= 80 and >= 200 studs/s take-off
P.LAND_SPEED = 38 -- most speed into the ground at touch-down (studs/s)
P.LOOK_AHEAD = 0.45 -- s ahead the landing is looked for

function P.new(car, ch)
	local att = Instance.new("Attachment")
	att.Name = "StuntAtt"
	att.Parent = ch
	local force = Instance.new("VectorForce")
	force.Name = "StuntFloat"
	force.Attachment0 = att
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ApplyAtCenterOfMass = true
	force.Force = Vector3.zero
	force.Parent = ch
	local align = Instance.new("AlignOrientation")
	align.Name = "StuntLevel"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.Responsiveness = 5
	align.MaxAngularVelocity = 2.5
	align.Enabled = false
	align.Parent = ch
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	return { car = car, ch = ch, att = att, force = force, align = align, rp = rp, airSince = nil, float = 0, landed = false }
end

function P.destroy(s)
	for _, x in { s.force, s.align, s.att } do if x then x:Destroy() end end
end

-- one step. ignore = extra things the rays should skip (the driver's character)
function P.step(s, ignore)
	local ch = s.ch
	if not ch.Parent then return end
	s.rp.FilterDescendantsInstances = { s.car, ignore }
	local pos = ch.Position
	local grounded = workspace:Raycast(pos, Vector3.new(0, -6.5, 0), s.rp) ~= nil
		or workspace:Raycast(pos, ch.CFrame.UpVector * -6.5, s.rp) ~= nil
	local now = os.clock()
	if grounded then
		s.airSince = nil
		s.force.Force = Vector3.zero
		s.align.Enabled = false
		return "ground"
	end
	if not s.airSince then
		s.airSince = now
		-- float set from the take-off speed
		local sp = ch.AssemblyLinearVelocity.Magnitude
		local t = math.clamp((sp - 80) / 120, 0, 1)
		s.float = P.FLOAT_SLOW + (P.FLOAT_FAST - P.FLOAT_SLOW) * t
		s.landed = false
	end
	if now - s.airSince < P.AIR_DELAY or not Zones.inStunt(pos) then
		s.force.Force = Vector3.zero
		s.align.Enabled = false
		return "air"
	end
	local mass = ch.AssemblyMass
	local g = workspace.Gravity
	s.force.Force = Vector3.new(0, mass * g * s.float, 0)
	local v = ch.AssemblyLinearVelocity
	local look = ch.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.2 then flatLook = Vector3.new(v.X, 0, v.Z) end
	if flatLook.Magnitude < 0.2 then return "air" end
	flatLook = flatLook.Unit
	-- where will it land? a ray along the flight path for the next moment, then straight down
	local ahead = v * P.LOOK_AHEAD + Vector3.new(0, -0.5 * g * (1 - s.float) * P.LOOK_AHEAD ^ 2, 0) -- (uses the new float too)
	local hit = workspace:Raycast(pos, ahead, s.rp) or workspace:Raycast(pos, Vector3.new(0, -14, 0), s.rp)
	local up, resp = Vector3.yAxis, 5
	if hit and hit.Normal.Y > 0.35 then
		-- landing soon: match the slope under the car
		up = hit.Normal
		resp = 14
		local dist = (hit.Position - pos).Magnitude
		local vn = v:Dot(hit.Normal) -- negative: moving into the ground
		if not s.landed and vn < -P.LAND_SPEED and dist < math.max(7, -vn * 0.12) then
			ch.AssemblyLinearVelocity = v - hit.Normal * (vn + P.LAND_SPEED)
			s.landed = true
		end
	end
	-- the heading stays; the nose follows the ground (or dips 4 degrees while flying)
	local fwd = (flatLook - up * flatLook:Dot(up)).Unit
	local cf = CFrame.fromMatrix(Vector3.zero, fwd:Cross(up), up, -fwd)
	if resp == 5 then cf = cf * CFrame.Angles(math.rad(-4), 0, 0) end
	s.align.CFrame = cf
	s.align.Responsiveness = resp
	s.align.MaxTorque = mass * (resp > 5 and 2500 or 900)
	s.align.MaxAngularVelocity = resp > 5 and 5 or 2.5
	s.align.Enabled = true
	return "fly"
end

return P
