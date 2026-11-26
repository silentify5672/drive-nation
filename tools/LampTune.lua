return function(id, def)
	local tmp = game.ServerStorage:FindFirstChild("TmpTools")
	if tmp then tmp:Destroy() end
	tmp = game.ServerStorage.DevTools:Clone(); tmp.Name = "TmpTools"; tmp.Parent = game.ServerStorage
	local RB = require(tmp.ReadyBodyKit)
	local L = require(tmp.LampPreview)
	local car = workspace.CarStyleTrial.CreatorCars[id]
	local a, b = RB.lampsV2(car, def)
	L.set(car, true)
	tmp:Destroy()
	return a, b
end
