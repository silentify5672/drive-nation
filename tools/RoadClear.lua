-- RoadClear: finds terrain that grows onto part roads (grass blades, hills over the road) and fixes it.
local MC=require(game.ServerStorage.DevTools.MapCheck:Clone())
local T=workspace.Terrain
local M={}
local SKIP={"Line","Dash","Marking","Stripe","Arrow","Zebra","Box","Stop","GiveWay","Kerb","Wall"}
function M.isSurface(p)
 if not p:IsA("BasePart") or p.Transparency>0.5 or not p.CanCollide then return false end
 if p:IsDescendantOf(T) or p.Parent==nil then return false end
 for _,s in SKIP do if string.find(p.Name,s) then return false end end
 if p.CFrame.UpVector.Y<0.85 then return false end
 if p.Size.X*p.Size.Z<30 or p.Size.X<3 or p.Size.Z<3 then return false end
 if p.Size.X>600 or p.Size.Z>600 then return false end
 return MC.isRoad(p)
end
local function cellOf(v,minV) return math.floor((v.X-minV.X)/4)+1, math.floor((v.Y-minV.Y)/4)+1, math.floor((v.Z-minV.Z)/4)+1 end
-- returns list of {p=Vector3 top point, kind="grass"/"buried", part=}
function M.scanPart(part)
 local out={}
 local cf=part.CFrame local s=part.Size
 local top=cf*CFrame.new(0,s.Y/2,0)
 local corners={}
 for _,dx in {-1,1} do for _,dz in {-1,1} do table.insert(corners,(top*CFrame.new(dx*s.X/2,0,dz*s.Z/2)).Position) end end
 local mn=Vector3.new(math.huge,math.huge,math.huge) local mx=-mn
 for _,c in corners do mn=mn:Min(c) mx=mx:Max(c) end
 local r=Region3.new(Vector3.new(mn.X-2,mn.Y-4,mn.Z-2),Vector3.new(mx.X+2,mx.Y+8,mx.Z+2)):ExpandToGrid(4)
 local ok,mat,occ=pcall(function() return T:ReadVoxels(r,4) end)
 if not ok then return out end
 local rmin=r.CFrame.Position-r.Size/2
 local sz=mat.Size
 local nx=math.max(1,math.floor((s.X-1)/3)) local nz=math.max(1,math.floor((s.Z-1)/3))
 for i=0,nx do for k=0,nz do
  local lx=-s.X/2+0.5+(s.X-1)*i/nx local lz=-s.Z/2+0.5+(s.Z-1)*k/nz
  local w=(top*CFrame.new(lx,0,lz)).Position
  local cx,_,cz=cellOf(w,rmin)
  if cx>=1 and cx<=sz.X and cz>=1 and cz<=sz.Z then
   local kind=nil
   for cy=1,sz.Y do
    local o=occ[cx][cy][cz]
    if o>0.02 then
     local bottom=rmin.Y+(cy-1)*4
     local surf=bottom+o*4
     local m=mat[cx][cy][cz]
     -- solid terrain reaching well above the road top
     if bottom>=w.Y-1 and o>0.35 then kind="buried" break end
     if m==Enum.Material.Grass and surf>w.Y-2.5 and bottom<w.Y+2 then kind="grass" end
     if m==Enum.Material.LeafyGrass and surf>w.Y-2.5 and bottom<w.Y+2 then kind="grass" end
    end
   end
   if kind then table.insert(out,{p=w,kind=kind,part=part}) end
  end
 end end
 return out
end
function M.scanAll(root)
 local res={} local n=0
 for _,d in (root or workspace):GetDescendants() do
  if M.isSurface(d) then
   n+=1
   for _,e in M.scanPart(d) do table.insert(res,e) end
   if n%150==0 then task.wait() end
  end
 end
 M.last=res M.count=n
 return res,n
end
local rpT=RaycastParams.new() rpT.FilterType=Enum.RaycastFilterType.Include rpT.FilterDescendantsInstances={T}
function M.fix(list)
 local g,b=0,0
 for i,e in list do
  if e.kind=="grass" then
   local p=e.p
   T:ReplaceMaterial(Region3.new(p-Vector3.new(2.5,6,2.5),p+Vector3.new(2.5,4,2.5)):ExpandToGrid(4),4,Enum.Material.Grass,Enum.Material.Ground)
   T:ReplaceMaterial(Region3.new(p-Vector3.new(2.5,6,2.5),p+Vector3.new(2.5,4,2.5)):ExpandToGrid(4),4,Enum.Material.LeafyGrass,Enum.Material.Ground)
   g+=1
  else
   local p=e.p
   local hi=workspace:Raycast(p+Vector3.new(0,400,0),Vector3.new(0,-399,0),rpT)
   local H=math.clamp((hi and hi.Position.Y or p.Y+10)-p.Y+3,6,120)
   local cf=CFrame.new(p)*e.part.CFrame.Rotation
   T:FillBlock(cf*CFrame.new(0,0.15+H/2,0),Vector3.new(4,H,4),Enum.Material.Air)
   b+=1
  end
  if i%80==0 then task.wait() end
 end
 return g,b
end
return M
