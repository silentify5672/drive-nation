-- CarPreviewLoader (25 Nov 2026): gets the 3D picture model of a car when a screen needs it (see
-- ServerScriptService.CarPreviewServer). ReplicatedStorage.CarPreviews still has a stand-in per car with the
-- attributes (stats, gearbox, engine, ViewCFrame), so reading those needs no waiting.
--   L.model(id) -> the full picture model (waits for it, at most ~8 s; nil if it can't be had)
--   L.prefetch({ids}) -> asks for several at once (no waiting)
-- Requests made in the same moment are sent to the server together.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local L = {}
local asked, queue, flushing = {}, {}, false

local function request(id)
	if asked[id] then return end
	asked[id] = true
	table.insert(queue, id)
	if flushing then return end
	flushing = true
	task.defer(function()
		local list = queue
		queue = {}
		flushing = false
		local remote = ReplicatedStorage:WaitForChild("GetCarPreviews", 10)
		local ok = remote and pcall(function() return remote:InvokeServer(list) end)
		if not ok then for _, id in list do asked[id] = nil end end -- try again next time
	end)
end

function L.prefetch(ids)
	for _, id in ids do request(id) end
end

function L.model(id)
	local pg = player:WaitForChild("PlayerGui")
	local h = pg:FindFirstChild("CarPreviewModels")
	local m = h and h:FindFirstChild(id)
	if m then return m end
	request(id)
	h = h or pg:WaitForChild("CarPreviewModels", 8)
	return h and h:WaitForChild(id, 8)
end

return L
