-- The space behind the rear wall is outside the procedural floor grid.
local tags=game:GetService("CollectionService")
local players=game:GetService("Players")
local views={}
local function create(glass)
	local cab=glass.Parent
	if not cab or not cab:FindFirstChild("Back") or not cab:FindFirstChild("Mirror surround") then return end
	local floor=cab.Parent
	local origin=glass.Position
	local group=Instance.new("Model")
	group.Name="Silvering"
	local hidden,copies={},{}
	local function reflect(v) return Vector3.new(v.X,v.Y,-v.Z) end
	local function transform(cf)
		return CFrame.fromMatrix(origin+reflect(cf.Position-origin),-reflect(cf.RightVector),reflect(cf.UpVector))
	end
	local function add(part,dynamic)
		if not part:IsA("BasePart") or part.Transparency>=1 or copies[part] then return end
		local copy=part:Clone()
		if not copy then return end
		for _,x in copy:GetChildren() do
			if not (x:IsA("DataModelMesh") or x:IsA("Decal") or x:IsA("SurfaceAppearance")) then x:Destroy() end
		end
		copy.Anchored=true
		copy.CanCollide=false
		copy.CanQuery=false
		copy.CanTouch=false
		copy.CastShadow=false
		copy.LocalTransparencyModifier=0
		copy.Color=copy.Color:Lerp(Color3.fromRGB(28,36,37),.29)
		copy.CFrame=transform(part.CFrame)
		copy.Parent=group
		if dynamic then copies[part]=copy end
	end
	local function strip(x,y,z,w,h,source)
		local part=Instance.new("Part")
		part.Anchored=true
		part.CanCollide=false part.CanQuery=false part.CanTouch=false
		part.Color=source.Color part.Material=source.Material
		part.Size=Vector3.new(w,h,.09)
		part.Position=origin+Vector3.new(x,y,z)
		part.Parent=group
	end
	local back=cab.Back
	local rim=cab["Mirror surround"]
	for _,p in cab:GetChildren() do
		if p==back or p==rim or p==glass then hidden[p]=p.LocalTransparencyModifier
		else add(p,p.Name=="Door L" or p.Name=="Door R") end
	end
	for _,s in {-1,1} do
		strip(0,s*1.94,.04,10.48,.13,rim)
		strip(s*5.18,0,.04,.12,3.8,rim)
		strip(s*5.91,0,.17,1.38,4,back)
	end
	strip(0,3.35,.17,13,2.77,back)
	strip(0,-3.48,.17,13,3.02,back)
	local room=floor:FindFirstChildWhichIsA("Model")
	if room and room~=cab then
		for _,p in room:GetChildren() do
			if p:IsA("BasePart") then
				if p.Position.Z>origin.Z then hidden[p]=p.LocalTransparencyModifier
				elseif p.Name~="Floor slab" and p.Name~="Ceiling slab" then add(p,false) end
			end
		end
	end
	local dept=floor:FindFirstChild("Department")
	if dept then hidden[dept]=dept.LocalTransparencyModifier end
	local function plane(y)
		local slab=Instance.new("Part")
		slab.Size=Vector3.new(32,.1,24)
		slab.Position=origin+Vector3.new(0,y,21.6)
		slab.Anchored=true slab.CanCollide=false slab.CanQuery=false slab.CanTouch=false
		slab.Color=Color3.fromRGB(36,43,41)
		slab.Parent=group
	end
	plane(-4.93) plane(5.1)
	strip(0,0,31,32,12,back)
	local function update()
		for _,player in players:GetPlayers() do
			local char=player.Character
			if char and (char:GetPivot().Position-origin).Magnitude<16 then
				for _,part in char:GetDescendants() do add(part,true) end
			end
		end
		for part,copy in copies do
			if not part:IsDescendantOf(workspace) or (part.Position-origin).Magnitude>18 then
				copies[part]=nil copy:Destroy()
			else copy.CFrame=transform(part.CFrame) end
		end
	end
	local function enable(on)
		if on==(group.Parent~=nil) then return end
		for part,value in hidden do
			if part.Parent then part.LocalTransparencyModifier=on and 1 or value end
		end
		group.Parent=on and workspace or nil
	end
	return {update=update,enable=enable,group=group}
end
tags:GetInstanceRemovedSignal("CabinGlass"):Connect(function(glass)
	local view=views[glass]
	if view then view.enable(false) view.group:Destroy() views[glass]=nil end
end)
local elapsed=0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	elapsed+=dt
	local low=players.LocalPlayer:GetAttribute("SimpleMirror")
	if elapsed<(low and .12 or .045) then return end
	elapsed=0
	local camera=workspace.CurrentCamera
	if not camera then return end
	for _,glass in tags:GetTagged("CabinGlass") do
		local offset=camera.CFrame.Position-glass.Position
		local near=math.abs(offset.X)<7 and offset.Z> -12 and offset.Z<0
		if near and not views[glass] then views[glass]=create(glass) end
		local view=views[glass]
		if view then
			view.enable(near)
			if near and camera.CFrame.LookVector.Z>-.1 then view.update() end
		end
	end
end)