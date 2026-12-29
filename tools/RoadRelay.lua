-- RoadRelay (3 Dec 2026): re-lays terrain road surfaces exactly onto the hidden Seg_ parts of Workspace.Roads.Mountains in a box,
-- blends 10-stud shoulders into the ground, skips tunnels and bridges, protects building footprints.
-- require(ServerStorage.DevTools.RoadRelay)(minX, minZ, maxX, maxZ, minY, maxY, dryRun, {buildingFolders}, {RoadName=true}|nil)
local T = workspace.Terrain
return function(mnX, mnZ, mxX, mxZ, y0, y1, dry, bldFolders, roadFilter)
  local region = Region3.new(Vector3.new(mnX, y0, mnZ), Vector3.new(mxX, y1, mxZ)):ExpandToGrid(4)
  local rmin = region.CFrame.Position - region.Size / 2
  local mats, occ = T:ReadVoxels(region, 4)
  local S = mats.Size
  local function colTop(xi, zi, below)
    for yi = S.Y, 1, -1 do
      local c = rmin.Y + (yi - 1) * 4
      if (not below or c < below) and occ[xi][yi][zi] > 0.02 and mats[xi][yi][zi] ~= Enum.Material.Water then return c + 2 + occ[xi][yi][zi] * 4 end
    end
  end
  local function colAt(p) return math.floor((p.X - rmin.X) / 4) + 1, math.floor((p.Z - rmin.Z) / 4) + 1 end
  local segs, tunnels = {}, 0
  for _, road in workspace.Roads.Mountains:GetChildren() do
    if not roadFilter or roadFilter[road.Name] then
    local lane = road:GetAttribute("RoadKind") == "Lane"
    for _, s in road:GetChildren() do
      if s:IsA("BasePart") and s.Name:find("^Seg_") then
        local p = s.Position
        if p.X > mnX - 30 and p.X < mxX + 30 and p.Z > mnZ - 30 and p.Z < mxZ + 30 and p.Y > y0 and p.Y < y1 then
          local topCF = s.CFrame * CFrame.new(0, s.Size.Y / 2, 0)
          local xi, zi = colAt(topCF.Position)
          local tunnel = false
          if xi >= 1 and xi <= S.X and zi >= 1 and zi <= S.Z then
            local ty = topCF.Position.Y
            local airLow, solidHigh = false, false
            for yi = 1, S.Y do
              local cy = rmin.Y + (yi - 0.5) * 4
              if cy > ty + 2 and cy < ty + 6 and occ[xi][yi][zi] < 0.3 then airLow = true end
              if cy > ty + 10 and occ[xi][yi][zi] > 0.5 then solidHigh = true end
            end
            tunnel = airLow and solidHigh
          end
          if tunnel then tunnels += 1 else table.insert(segs, {cf = topCF, w = s.Size.X, l = s.Size.Z, lane = lane}) end
        end
      end
    end
    end
  end
  local blds = {}
  for _, f in bldFolders do
    for _, m in f:GetChildren() do if m:IsA("Model") or m:IsA("Folder") then local ok, cf, sz = pcall(function() return m:GetBoundingBox() end); if ok then table.insert(blds, {cf = cf, hx = sz.X / 2 + 2, hz = sz.Z / 2 + 2}) end end end
  end
  local function inBld(p) for _, b in blds do local l = b.cf:PointToObjectSpace(p); if math.abs(l.X) < b.hx and math.abs(l.Z) < b.hz then return true end end return false end
  local SH = 10
  local roadCols, shoulderCols = 0, 0
  for xi = 1, S.X do
    for zi = 1, S.Z do
      local cx, cz = rmin.X + (xi - 0.5) * 4, rmin.Z + (zi - 0.5) * 4
      local best, bestScore, nearD, nearY = nil, math.huge, math.huge, nil
      for _, sg in segs do
        local l = sg.cf:PointToObjectSpace(Vector3.new(cx, sg.cf.Y, cz))
        local hw, hl = sg.w / 2 + 1, sg.l / 2 + 1
        local ax, az = math.abs(l.X), math.abs(l.Z)
        if ax <= hw and az <= hl then
          local score = ax / hw
          if score < bestScore then
            bestScore = score
            local wp = sg.cf:PointToWorldSpace(Vector3.new(l.X, 0, l.Z))
            local l2 = sg.cf:PointToObjectSpace(Vector3.new(cx, wp.Y, cz))
            best = {y = sg.cf:PointToWorldSpace(Vector3.new(l2.X, 0, l2.Z)).Y, lane = sg.lane}
          end
        else
          local dx, dz = math.max(ax - hw, 0), math.max(az - hl, 0)
          local d = math.sqrt(dx * dx + dz * dz)
          if d < nearD and d < SH then nearD = d; nearY = sg.cf:PointToWorldSpace(Vector3.new(math.clamp(l.X, -hw, hw), 0, math.clamp(l.Z, -hl, hl))).Y end
        end
      end
      local h, isRoad, nat
      if best then
        nat = colTop(xi, zi, best.y + 14)
        h = best.y; isRoad = true
        if nat and nat < h - 6 then h = nil end
      elseif nearY then
        nat = colTop(xi, zi, nearY + 14)
        if nat and not inBld(Vector3.new(cx, nearY, cz)) and nat - nearY < 8 and nearY - nat < 8 then
          local t = nearD / SH; t = t * t * (3 - 2 * t)
          h = nearY * (1 - t) + nat * t
          if math.abs(h - nat) < 0.6 then h = nil end
        end
      end
      if h then
        if isRoad then roadCols += 1 else shoulderCols += 1 end
        if not dry then
          local hh = h - 2
          for yi = 1, S.Y do
            local c = rmin.Y + (yi - 1) * 4
            if c < h + 14 then
              local o
              if hh >= c + 4 then o = 1 elseif hh <= c then o = 0 else o = (hh - c) / 4 end
              if o < 0.04 then
                if mats[xi][yi][zi] ~= Enum.Material.Water then mats[xi][yi][zi] = Enum.Material.Air; occ[xi][yi][zi] = 0 end
              else
                if isRoad and c + 8 > hh then mats[xi][yi][zi] = best.lane and Enum.Material.Ground or Enum.Material.Asphalt
                elseif mats[xi][yi][zi] == Enum.Material.Air or mats[xi][yi][zi] == Enum.Material.Water then mats[xi][yi][zi] = Enum.Material.Ground end
                occ[xi][yi][zi] = o
              end
            end
          end
        end
      end
    end
  end
  if not dry then T:WriteVoxels(region, 4, mats, occ) end
  return string.format("segs %d (tunnels %d) road cols %d shoulder cols %d", #segs, tunnels, roadCols, shoulderCols)
end
