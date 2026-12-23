local tags=game:GetService("CollectionService")
local function connect(seat)
	local prompt=seat:FindFirstChildOfClass("ProximityPrompt")
	if not prompt then return end
	local busy=false
	local function refresh() prompt.Enabled=not busy and not seat.Occupant end
	seat:GetPropertyChangedSignal("Occupant"):Connect(refresh)
	prompt.Triggered:Connect(function(p)
		if busy or seat.Occupant or not seat:IsDescendantOf(workspace) then return end
		local char=p.Character
		local hum=char and char:FindFirstChildOfClass("Humanoid")
		local root=char and char:FindFirstChild("HumanoidRootPart")
		if not hum or not root or hum.Health<=0 or hum.SeatPart or hum.Sit or (root.Position-seat.Position).Magnitude>6.8 then return end
		busy=true refresh()
		seat:Sit(hum)
		task.delay(.42,function() busy=false if seat.Parent then refresh() end end)
	end)
	refresh()
end
for _,seat in tags:GetTagged("MeridianSeat") do connect(seat) end
tags:GetInstanceAddedSignal("MeridianSeat"):Connect(connect)