-- LanePave: re-surfaces terrain roads along the AI lanes inside a circle (fixes grass/dirt/rock patches, bumps and dips).
local M={}
-- centre Vector3, radius, opts {width=14, lift=1.5 (road surface above lane), clear=10, ymin, ymax}
function M.pave(centre,radius,o)
 o=o or {}
 local W=o.width or 14 local lift=o.lift or 1.5 local clear=o.clear or 10
 local G=require(game.ReplicatedStorage.Traffic.RoadGraph)
 local T=workspace.Terrain
 local rpP=RaycastParams.new() rpP.FilterType=Enum.RaycastFilterType.Exclude rpP.FilterDescendantsInstances={T}
 local n=0 local seen={}
 for i,a in G.pos do
  if (Vector3.new(a.X,0,a.Z)-Vector3.new(centre.X,0,centre.Z)).Magnitude<radius+20 and (not o.ymin or a.Y>o.ymin) and (not o.ymax or a.Y<o.ymax) then
   for _,j in (G.nxt[i] or {}) do
    local b=G.pos[j]
    if b and (b-a).Magnitude>0.5 and (b-a).Magnitude<80 then
     local k=math.max(1,math.floor((b-a).Magnitude/3))
     for s=0,k-1 do
      local p=a:Lerp(b,s/k)
      if (Vector3.new(p.X,0,p.Z)-Vector3.new(centre.X,0,centre.Z)).Magnitude<radius then
       local key=math.floor(p.X/1.5)..","..math.floor(p.Z/1.5)
       if not seen[key] then seen[key]=true
        -- skip where a part road carries this lane
        local hit=workspace:Raycast(p+Vector3.new(0,3,0),Vector3.new(0,-5,0),rpP)
        if not (hit and hit.Instance.Name~="Baseplate" and not string.find(hit.Instance.Name,"GroundTile")) then
         local dir=(b-a).Unit
         local cf=CFrame.lookAt(p,p+dir)
         local top=lift-2
         T:FillBlock(cf*CFrame.new(0,top+clear/2,0),Vector3.new(W,clear,3.5),Enum.Material.Air)
         T:FillBlock(cf*CFrame.new(0,top-3,0),Vector3.new(W,6,3.5),Enum.Material.Asphalt)
         n+=1 if n%50==0 then task.wait() end
        end
       end
      end
     end
    end
   end
  end
 end
 return n
end
return M
