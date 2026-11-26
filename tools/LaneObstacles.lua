-- LaneObstacles: finds solid things standing in a lane (lamps, kerbs, walls, signs, props).
local MC=require(game.ServerStorage.DevTools.MapCheck:Clone())
local M={}
local IGN={"Traffic","TrafficCars","TrafficPool","Cars","_Inspect","MapCheckMarkers","Baseplate"}
function M.run(step,half)
 step=step or 3 half=half or 1.6
 local G=require(game.ReplicatedStorage.Traffic.RoadGraph)
 local op=OverlapParams.new() op.FilterType=Enum.RaycastFilterType.Exclude
 local ex={workspace.Terrain}
 for _,n in IGN do local f=workspace:FindFirstChild(n) if f then table.insert(ex,f) end end
 for _,c in game:GetService("CollectionService"):GetTagged("Car") do table.insert(ex,c) end
 op.FilterDescendantsInstances=ex
 local res={} local seen={} local n=0
 for i,a in G.pos do
  n+=1 if n%1500==0 then task.wait() end
  for _,j in (G.nxt[i] or {}) do
   local b=G.pos[j]
   if b and (b-a).Magnitude>0.5 and (b-a).Magnitude<400 then
    local len=(b-a).Magnitude local k=math.max(1,math.floor(len/step))
    for s=0,k-1 do
     local p=a:Lerp(b,s/k)
     local cf=CFrame.lookAt(p,p+(b-a).Unit)*CFrame.new(0,3.6,0)
     for _,x in workspace:GetPartBoundsInBox(cf,Vector3.new(half*2,4,step),op) do
      if x.CanCollide and x.Transparency<0.95 and not MC.isRoad(x) and not seen[x] then
       local top=x.Position.Y+x.Size.Y/2
       if top>p.Y+1.7 then
        seen[x]=true table.insert(res,{p=p,part=x})
       end
      end
     end
    end
   end
  end
 end
 M.last=res
 return res
end
return M
