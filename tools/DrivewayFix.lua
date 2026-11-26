-- DrivewayFix: joins each driveway to its road: fills the grass gap and cuts a dropped kerb through the pavement.
local MC=require(game.ServerStorage.DevTools.MapCheck:Clone())
local M={}
local function isPave(i) local n=i.Name return i:IsA("BasePart") and (n:find("Pavement") or n:find("Footpath") or n:find("Kerb") or n:find("Verge")) end
local function cls(h)
 if not h then return "?" end local i=h.Instance
 if i:IsA("Terrain") then return (h.Material==Enum.Material.Asphalt) and "R" or "g" end
 local n=i.Name
 if isPave(i) then return "P" end
 if n:find("Drive") then return "D" end
 if n:find("Plinth") or n:find("Floor") or n:find("Patio") or n:find("Walls") or n:find("Hedge") or n:find("Picket") then return "x" end
 if n=="Baseplate" or n:find("GroundTile") or n:find("Grass") or n:find("Lawn") then return "g" end
 if MC.isRoad(i) then return "R" end
 return "x"
end
local function splitAlong(p,boxCF,boxSize,bk)
 -- cut the part p where the box crosses it, along p's long axis
 local longX=p.Size.X>=p.Size.Z
 local L=longX and p.Size.X or p.Size.Z
 local lo,hi=math.huge,-math.huge
 for _,dx in {-1,1} do for _,dz in {-1,1} do
  local w=(boxCF*CFrame.new(dx*boxSize.X/2,0,dz*boxSize.Z/2)).Position
  local l=p.CFrame:PointToObjectSpace(w)
  local v=longX and l.X or l.Z lo=math.min(lo,v) hi=math.max(hi,v)
 end end
 lo=math.max(lo,-L/2) hi=math.min(hi,L/2)
 if hi<=lo then return 0 end
 p:Clone().Parent=bk
 local made=0
 for _,seg in {{-L/2,lo},{hi,L/2}} do
  local a,b=seg[1],seg[2]
  if b-a>0.15 then
   local q=p:Clone() q.Name=p.Name
   local mid=(a+b)/2
   if longX then q.Size=Vector3.new(b-a,p.Size.Y,p.Size.Z) q.CFrame=p.CFrame*CFrame.new(mid,0,0)
   else q.Size=Vector3.new(p.Size.X,p.Size.Y,b-a) q.CFrame=p.CFrame*CFrame.new(0,0,mid) end
   q.Parent=p.Parent made+=1
  end
 end
 p:Destroy()
 return made
end
function M.fix(d,bk,dry)
 local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Exclude
 local ex={} for _,n in {"TrafficCars","TrafficPool","Cars"} do local f=workspace:FindFirstChild(n) if f then table.insert(ex,f) end end
 rp.FilterDescendantsInstances=ex
 local cf=d.CFrame local s=d.Size local topY=cf.Position.Y+s.Y/2
 local best
 for _,sd in {{1,0},{-1,0},{0,1},{0,-1}} do
  local half=(sd[1]~=0) and s.X/2 or s.Z/2
  local w=(sd[1]~=0) and s.Z or s.X
  local dir=cf.Rotation*Vector3.new(sd[1],0,sd[2])
  local start=cf.Position+dir*half
  local tG,tR,hR,bad=nil,nil,nil,false
  local t=0.1
  while t<30 do
   local p=start+dir*t
   local h=workspace:Raycast(Vector3.new(p.X,topY+4,p.Z),Vector3.new(0,-8,0),rp)
   local c=cls(h)
   if c=="x" or c=="?" or c=="D" then if t>0.6 then bad=true break end end
   if (c=="P" or c=="R") and not tG then tG=t end
   if c=="R" then tR=t hR=h.Position.Y break end
   t+=0.25
  end
  if tR and not bad and (not best or tR<best.tR) then best={tR=tR,tG=tG,hR=hR,dir=dir,start=start,w=w,sd=sd} end
 end
 if not best then return "noroad" end
 if best.tR<0.6 then return "ok" end
 if dry then return string.format("g %.1f p %.1f",best.tG,best.tR-best.tG) end
 local made={}
 local look=CFrame.lookAt(best.start,best.start+best.dir)
 -- grass part
 if best.tG>0.4 then
  local e=d:Clone() e.Name="DrivewayExt"
  for _,c in e:GetChildren() do c:Destroy() end
  local L=best.tG+0.1
  e.Size=Vector3.new(best.w,s.Y,L)
  e.CFrame=CFrame.lookAt(best.start,best.start+best.dir)*CFrame.new(0,0,-(L/2-0.05))
  e.Parent=d.Parent table.insert(made,"ext")
 end
 -- dropped kerb through pavement
 local pLen=best.tR-best.tG
 if pLen>0.3 then
  local a=best.start+best.dir*best.tG local b=best.start+best.dir*(best.tR+0.4)
  local mid=(a+b)/2 local len=(b-a).Magnitude
  local boxCF=CFrame.lookAt(mid,mid+best.dir)
  local op=OverlapParams.new() op.FilterType=Enum.RaycastFilterType.Exclude op.FilterDescendantsInstances={workspace.Terrain}
  local cut=0
  for _,p in workspace:GetPartBoundsInBox(boxCF+Vector3.new(0,topY-mid.Y+0.3,0),Vector3.new(best.w-0.3,2,len-0.5),op) do
   if isPave(p) and p.Parent then cut+=splitAlong(p,boxCF,Vector3.new(best.w,2,len-0.45),bk) end
  end
  local x=d:Clone() x.Name="DrivewayCrossing"
  for _,c in x:GetChildren() do c:Destroy() end
  local y1=topY local y2=best.hR
  local thick=s.Y
  local p1=Vector3.new(a.X,y1,a.Z) local p2=Vector3.new(b.X,y2,b.Z)
  local cc=CFrame.lookAt((p1+p2)/2,p2)
  x.Size=Vector3.new(best.w,thick,(p2-p1).Magnitude)
  x.CFrame=cc*CFrame.new(0,-thick/2,0)
  x.Parent=d.Parent table.insert(made,"cross(cut "..cut..")")
 end
 return table.concat(made,"+")
end
return M
