-- TerrainLevel: sets the terrain surface to an exact height inside a circle (cells: full below, partial top cell, air above).
local T=workspace.Terrain
local M={}
function M.disc(c,y,R,mat,clear,feather)
 clear=clear or 12 feather=feather or 0
 local r=Region3.new(Vector3.new(c.X-R-4,y-12,c.Z-R-4),Vector3.new(c.X+R+4,y+clear,c.Z+R+4)):ExpandToGrid(4)
 local m,o=T:ReadVoxels(r,4)
 local base=r.CFrame.Position-r.Size/2
 for x=1,m.Size.X do for z=1,m.Size.Z do
  local cx=base.X+(x-1)*4+2 local cz=base.Z+(z-1)*4+2
  local d=math.sqrt((cx-c.X)^2+(cz-c.Z)^2)
  if d<=R then
   for yy=1,m.Size.Y do
    local cy=base.Y+(yy-1)*4+2
    if cy<y-4 then m[x][yy][z]=mat o[x][yy][z]=1
    elseif cy<y then m[x][yy][z]=mat o[x][yy][z]=math.clamp((y-cy)/4,0.02,1)
    else m[x][yy][z]=Enum.Material.Air o[x][yy][z]=0 end
   end
  end
 end end
 T:WriteVoxels(r,4,m,o)
end
return M
