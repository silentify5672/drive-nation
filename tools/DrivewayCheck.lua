-- DrivewayCheck: every driveway must touch a road/pavement on at least one side, with no gap and no big step.
local MC=require(game.ServerStorage.DevTools.MapCheck:Clone())
local M={}
local function isDrive(p) return p:IsA("BasePart") and p.Transparency<0.5 and (p.Name:find("Driveway") or p.Name=="Drive" or p.Name:find("DriveSurface")) end
function M.run()
 local res={}
 local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Exclude
 local ex={} for _,n in {"TrafficCars","TrafficPool","Cars","MapCheckMarkers"} do local f=workspace:FindFirstChild(n) if f then table.insert(ex,f) end end
 rp.FilterDescendantsInstances=ex
 local n=0
 for _,d in workspace:GetDescendants() do if isDrive(d) then
  n+=1 if n%100==0 then task.wait() end
  local cf=d.CFrame local s=d.Size local top=cf*CFrame.new(0,s.Y/2,0)
  local sides={{1,0},{-1,0},{0,1},{0,-1}}
  local best=nil
  for _,sd in sides do
   local along=(sd[1]~=0) and s.Z or s.X
   local cnt,ok,maxStep,gapSeen=0,0,0,false
   for k=-2,2 do
    local t=k/2*(along/2-0.8)
    local lx=(sd[1]~=0) and sd[1]*(s.X/2) or t
    local lz=(sd[2]~=0) and sd[2]*(s.Z/2) or t
    local edge=(top*CFrame.new(lx,0,lz)).Position
    local outDir=(top.Rotation*Vector3.new(sd[1],0,sd[2]))
    local probe=edge+outDir*0.6
    local h=workspace:Raycast(probe+Vector3.new(0,3,0),Vector3.new(0,-8,0),rp)
    cnt+=1
    if h and h.Instance~=d then
     local inst=h.Instance
     local roadish=(inst:IsA("BasePart") and (MC.isRoad(inst) or inst.Name:find("Pavement") or inst.Name:find("Kerb") or inst.Name:find("Footpath") or inst.Name:find("Drive"))) or (inst:IsA("Terrain") and (h.Material==Enum.Material.Asphalt or h.Material==Enum.Material.Pavement or h.Material==Enum.Material.Concrete))
     if roadish then ok+=1 maxStep=math.max(maxStep,math.abs(h.Position.Y-edge.Y)) end
    end
   end
   local score=ok/cnt
   if not best or score>best.score or (score==best.score and maxStep<best.step) then best={score=score,step=maxStep,side=sd} end
  end
  if best.score<0.6 or best.step>0.9 then table.insert(res,{part=d,score=best.score,step=best.step}) end
 end end
 M.last=res M.n=n
 return res,n
end
return M
