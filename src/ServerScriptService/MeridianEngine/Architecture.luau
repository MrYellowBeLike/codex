local TweenService=game:GetService("TweenService")
local A={}
A.brass=Color3.fromRGB(154,115,66)
A.teal=Color3.fromRGB(99,210,184)
A.red=Color3.fromRGB(190,66,54)
A.coal=Color3.fromRGB(25,27,26)
A.ivory=Color3.fromRGB(235,220,186)
A.wood=Color3.fromRGB(64,43,33)
A.ink=Color3.fromRGB(15,21,21)
local V=Vector3.new
function A.part(parent,name,size,at,color,material,solid)
	local p=Instance.new("Part")
	p.Name=name
	p.Size=size
	p.CFrame=typeof(at)=="CFrame" and at or CFrame.new(at)
	p.Color=color or A.coal
	p.Material=name=="Partition" and Enum.Material.Plaster or material or Enum.Material.Metal
	if name=="Floor slab" and p.Material==Enum.Material.Marble then p.Reflectance=.04 end
	if name=="Ceiling slab" then p.Material=Enum.Material.Concrete p.Color=p.Color:Lerp(A.coal,.24) end
	if name=="Oak" or name=="Writing desk" or name=="Front" then
		if p.Material==Enum.Material.WoodPlanks then p.Material=Enum.Material.Wood end
		p.Reflectance=.016
	end
	p.Anchored=true
	p.CanCollide=solid~=false
	p.CanTouch=false
	p.CanQuery=p.CanCollide
	p.CastShadow=p.CanCollide
	p.Parent=parent
	return p
end
function A.sign(parent,name,message,size,at,tint)
	local p=A.part(parent,name,size,at,A.ink,Enum.Material.Metal,false)
	local g=Instance.new("SurfaceGui")
	g.Face=Enum.NormalId.Front
	g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud=45
	g.LightInfluence=.1
	g.Parent=p
	local t=Instance.new("TextLabel")
	t.Name="Inscription"
	t.BackgroundTransparency=1
	t.Size=UDim2.fromScale(1,1)
	t.Font=Enum.Font.GothamBold
	t.TextColor3=tint or A.ivory
	t.TextScaled=true
	t.Text=message
	t.Parent=g
	return p,t
end
function A.light(parent,at,tint,range,power)
	local p=A.part(parent,"Lamp / opal glass",V(2.6,.18,.65),at,tint,Enum.Material.Neon,false)
	local l=Instance.new("PointLight")
	l.Color=tint
	l.Range=range or 17
	l.Brightness=power or 1.25
	l.Shadows=false
	l.Parent=p
	return l
end
function A.dust(parent,position,tint,dense)
	local node=A.part(parent,"Air particles",dense and V(6,2,6) or V(8,3,8),position,tint,nil,false)
	node.Transparency=1
	local dust=Instance.new("ParticleEmitter")
	dust.Name="Dust"
	dust.Texture="rbxasset://textures/particles/smoke_main.dds"
	dust.Color=ColorSequence.new(tint)
	dust.LightInfluence=.25
	dust.Lifetime=NumberRange.new(2.4,4.2)
	dust.Speed=NumberRange.new(.2,.8)
	dust.SpreadAngle=Vector2.new(180,180)
	dust.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.24,dense and .74 or .88),NumberSequenceKeypoint.new(1,1)})
	dust.Size=NumberSequence.new(dense and 3.8 or .18)
	dust.Rate=dense and 12 or 4
	dust.Parent=node
	return node
end
function A.root(player)
	local character=player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end
function A.near(player, p, radius)
	local r=A.root(player)
	if not (r and p and p:IsDescendantOf(workspace)) then return false end
	if (r.Position-p.Position).Magnitude>radius then return false end
	local ray=RaycastParams.new()
	ray.FilterType=Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances={player.Character}
	local hit=workspace:Raycast(r.Position,p.Position-r.Position,ray)
	return not hit or hit.Instance==p or (hit.Position-p.Position).Magnitude<1.6
end
function A.prompt(p,action,object,hold,callback,radius)
	local q=Instance.new("ProximityPrompt")
	q.Name="Interact"
	q.ActionText=action
	q.ObjectText=object
	q.HoldDuration=hold or 0
	q.MaxActivationDistance=radius or 9
	q.KeyboardKeyCode=Enum.KeyCode.E
	q.GamepadKeyCode=Enum.KeyCode.ButtonX
	q.RequiresLineOfSight=false
	q.Parent=p
	local attempts={}
	q.Triggered:Connect(function(player)
		local now=os.clock()
		if not q.Enabled or now < (attempts[player.UserId] or 0) or not A.near(player,p,q.MaxActivationDistance+1.5) then return end
		attempts[player.UserId]=now+.25
		callback(player,q)
	end)
	return q
end
function A.slide(p,goal,duration)
	TweenService:Create(p,TweenInfo.new(duration or .55,Enum.EasingStyle.Quad,Enum.EasingDirection.InOut),{CFrame=goal}):Play()
end
function A.cab(parent,c,label)
	local model=Instance.new("Model")
	model.Name="Lift 07"
	model.Parent=parent
	local function p(n,x,y,z,sx,sy,sz,col,mat,solid)
		return A.part(model,n,V(sx,sy,sz),c+V(x,y,z),col,mat,solid)
	end
	p("Diamond plate",0,.14,0,13,.28,10,A.coal,Enum.Material.DiamondPlate)
	p("Back",0,5,4.9,13,10,.35,A.wood,Enum.Material.WoodPlanks)
	for _,s in {-1,1} do
		p("Side",s*6.4,5,0,.35,10,10,A.wood,Enum.Material.WoodPlanks)
		p("Brass handrail",s*6.17,3.8,0,.16,.18,8,A.brass,nil,false)
		p("Jamb",s*6.05,5,-4.75,.65,10,.5,A.brass)
	end
	p("Overhead",0,9.7,0,13,.6,10,A.coal)
	p("Lintel",0,8.35,-4.77,12,2.4,.4,A.brass)
	local left=p("Door L",-2.99,3.72,-4.8,5.98,7.44,.32,Color3.fromRGB(57,62,57),Enum.Material.DiamondPlate)
	local right=p("Door R",2.99,3.72,-4.8,5.98,7.44,.32,Color3.fromRGB(57,62,57),Enum.Material.DiamondPlate)
	A.sign(model,"Indicator",label,V(5,1.08,.12),c+V(0,8.36,-5.06),A.teal)
	A.light(model,c+V(0,9.3,.5),A.ivory,16,2)
	local panel=p("Dispatch",5.92,4.1,2.8,.24,1.35,1,A.teal,Enum.Material.Neon,false)
	local closedL,closedR=left.CFrame,right.CFrame
	local function doors(open)
		if open then
			A.slide(left,closedL+V(-6.1,0,0))
			A.slide(right,closedR+V(6.1,0,0))
			left.CanCollide=false right.CanCollide=false left.CanQuery=false right.CanQuery=false
		else
			left.CanCollide=true right.CanCollide=true left.CanQuery=true right.CanQuery=true
			A.slide(left,closedL) A.slide(right,closedR)
		end
	end
	local _,digits=A.sign(model,"Inside indicator",label,V(3.2,.96,.08),CFrame.new(c+V(0,8.35,-4.48))*CFrame.Angles(0,math.pi,0),A.ivory)
	local _,screen=A.sign(model,"Itinerary","",V(4.5,2.52,.1),CFrame.new(c+V(-6.12,5.46,0))*CFrame.Angles(0,-math.pi/2,0),A.ivory)
	screen.TextWrapped=true
	screen.TextScaled=false
	screen.TextSize=15
	screen.Size=UDim2.fromScale(.94,.94)
	screen.Position=UDim2.fromScale(.03,.03)
	p("Mirror surround",0,4.92,4.65,10.48,3.98,.12,A.brass,nil,false)
	local glass=p("Lift mirror",0,4.92,4.56,10.25,3.76,.08,A.ink,Enum.Material.Glass,false)
	glass.Reflectance=.16
	glass:AddTag("CabinGlass")
	local function travel(nextFloor)
		TweenService:Create(digits,TweenInfo.new(.55),{TextTransparency=1}):Play()
		task.delay(.6,function()
			if not digits.Parent then return end
			digits.Text=string.format("%02d",nextFloor)
			TweenService:Create(digits,TweenInfo.new(.55),{TextTransparency=0}):Play()
		end)
	end
	return {center=c,panel=panel,doors=doors,screen=screen,travel=travel}
end
function A.lighting()
	local L=game:GetService("Lighting")
	L.ClockTime=0
	local defaultBloom=L:FindFirstChild("Bloom")
	if defaultBloom and defaultBloom:IsA("BloomEffect") then defaultBloom.Enabled=false end
	L.Brightness=.88
	L.ExposureCompensation=-.19
	L.EnvironmentDiffuseScale=.27 L.EnvironmentSpecularScale=.73 L.ShadowSoftness=.27
	L.Ambient=Color3.fromRGB(72,73,71)
	L.OutdoorAmbient=Color3.fromRGB(45,50,53)
	L.GlobalShadows=true
	L.FogStart=34 L.FogEnd=145 L.FogColor=Color3.fromRGB(21,27,27)
	for name,class in {LiftColor="ColorCorrectionEffect",LiftBloom="BloomEffect"} do
		if not L:FindFirstChild(name) then
			local f=Instance.new(class) f.Name=name f.Parent=L
			if name=="LiftColor" then
				f.Contrast=.086 f.Saturation=-.23 f.TintColor=Color3.fromRGB(241,246,249)
			else
				f.Intensity=.085 f.Size=15 f.Threshold=1.65
			end
		end
	end
end
return A