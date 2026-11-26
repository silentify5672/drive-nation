-- VoxelFlatten: makes terrain sit just under a road part's top at a point (so terrain never pokes through).
local T=workspace.Terrain
local M={}
function M.under(p,top,half,extra,CAP)
 CAP=CAP or 0.3
 half=half or 2 extra=extra or 8
 local r=Region3.new(Vector3.new(p.X-half,top-6,p.Z-half),Vector3.new(p.X+half,top+extra,p.Z+half)):ExpandToGrid(4)
 local mat,occ=T:ReadVoxels(r,4)
 local base=r.CFrame.Position-r.Size/2
 local sz=mat.Size local changed=false
 for x=1,sz.X do for y=1,sz.Y do for z=1,sz.Z do
  local c=base.Y+(y-1)*4+2
  local o=occ[x][y][z]
  if c>top-1 then if o>0 then occ[x][y][z]=0 mat[x][y][z]=Enum.Material.Air changed=true end
  elseif c>top-3.01 then if o>CAP then occ[x][y][z]=CAP changed=true end end
 end end end
 if changed then T:WriteVoxels(r,4,mat,occ) end
 return changed
end
return M
