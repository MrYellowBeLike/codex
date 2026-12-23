local players=game:GetService("Players")
local player=players.LocalPlayer
local tags=game:GetService("CollectionService")
local tween=game:GetService("TweenService")
local lighting=game:GetService("Lighting")
local bus=game.ReplicatedStorage:WaitForChild("MeridianBus")
local function audio(p,id,level,looped)
	local speaker=Instance.new("AudioEmitter")
	speaker:SetDistanceAttenuation({[0]=1,[6]=.78,[22]=0})
	speaker.Parent=p
	local track=Instance.new("AudioPlayer")
	track.Asset="rbxassetid://"..id
	track.Looping=looped or false
	track.Volume=level*(player:GetAttribute("MeridianVolume") or .7)
	track.Parent=speaker
	local wire=Instance.new("Wire")
	wire.SourceInstance=track wire.TargetInstance=speaker wire.Parent=track
	return track
end
local function listen(tag,callback)
	tags:GetInstanceAddedSignal(tag):Connect(callback)
	for _,p in tags:GetTagged(tag) do callback(p) end
end
listen("RollingBasket",function(p)
	local track=audio(p,9120264350,.14,true)
	local function roll()
		if p:GetAttribute("Rolling") then
			track.Volume=.14*(player:GetAttribute("MeridianVolume") or .7)
			track:Play()
		else track:Stop() end
	end
	p:GetAttributeChangedSignal("Rolling"):Connect(roll)
	roll()
end)
listen("HotelPassage",function(p)
	local creak,click
	p:GetAttributeChangedSignal("Swing"):Connect(function()
		local phase=p:GetAttribute("Swing")
		if not creak then
			creak=audio(p,86729575543801,.24)
			click=audio(p,9113658569,.17)
		end
		local moving=phase=="Opening" or phase=="Closing"
		local track=moving and creak or click
		track.Volume=(moving and .24 or .11)*(player:GetAttribute("MeridianVolume") or .7)
		track.PlaybackSpeed=phase=="Opening" and .73 or phase=="Closing" and .88 or 1.31
		track.TimePosition=0 track:Play()
	end)
end)
listen("HotelDrawer",function(p)
	local track
	p:GetAttributeChangedSignal("Open"):Connect(function()
		if not track then track=audio(p,p.Parent.Name=="Шкафчик" and 86729575543801 or 9113658569,.17) end
		track.Volume=.17*(player:GetAttribute("MeridianVolume") or .7)
		track.PlaybackSpeed=p:GetAttribute("Open") and 1 or 1.28
		track.TimePosition=0 track:Play()
	end)
end)
local function reach(owner,at)
	local char=owner.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	local arm=char and char:FindFirstChild("RightUpperArm")
	local hand=char and char:FindFirstChild("RightHand")
	if not hum or not arm or not hand then return end
	local focus=Instance.new("Attachment")
	focus.Parent=workspace.Terrain
	focus.WorldPosition=at
	local ik=Instance.new("IKControl")
	ik.Type=Enum.IKControlType.Position
	ik.ChainRoot=arm ik.EndEffector=hand ik.Target=focus
	ik.Weight=0 ik.SmoothTime=.06
	ik.Parent=hum
	tween:Create(ik,TweenInfo.new(.21),{Weight=1}):Play()
	task.delay(.27,function()
		if ik.Parent then tween:Create(ik,TweenInfo.new(.29),{Weight=0}):Play() end
	end)
	task.delay(.62,function() ik:Destroy() focus:Destroy() end)
end
bus.OnClientEvent:Connect(function(event,owner,at)
	if event~="reach" or not owner then return end
	reach(owner,at)
	if player~=owner then return end
	local cam=workspace.CurrentCamera
	local char=player.Character
	local hand=char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	if not hand then return end
	player:SetAttribute("HandsBusyUntil",os.clock()+.55)
	local model=Instance.new("Model")
	model.Name="Reaching hand"
	local function limb(name,size,color)
		local part=Instance.new("Part")
		part.Name=name part.Size=size part.Color=color
		part.CanCollide=false part.CanQuery=false part.CanTouch=false
		part.Anchored=true part.CastShadow=false part.Parent=model
		return part
	end
	local sleeve=limb("Cuff",Vector3.new(.34,.34,.92),Color3.fromRGB(39,44,41))
	local palm=limb("Palm",Vector3.new(.29,.23,.37),hand.Color)
	local fingers={}
	for i=1,4 do fingers[i]=limb("Finger",Vector3.new(.059,.086,.2),hand.Color) end
	model.Parent=cam
	local start=os.clock()
	local connection
	connection=game:GetService("RunService").RenderStepped:Connect(function()
		local u=math.min(1,(os.clock()-start)/.56)
		local t=math.sin(math.pi*u)^2
		local aim=cam.CFrame:PointToObjectSpace(at)
		local endPos=Vector3.new(math.clamp(aim.X,-.6,.6),math.clamp(aim.Y,-.58,.5),math.min(-1.35,aim.Z))
		local a=Vector3.new(.63,-1.28,-.45)
		local tip=a:Lerp(endPos.Unit*1.78,t)
		local cf=cam.CFrame*CFrame.lookAt(tip,tip+(endPos-a))
		palm.CFrame=cf
		sleeve.CFrame=cf*CFrame.new(0,0,.61)
		for i,finger in fingers do finger.CFrame=cf*CFrame.new((i-2.5)*.069,-.04,-.23)*CFrame.Angles(-t*.73,0,0) end
		if u==1 then connection:Disconnect() model:Destroy() end
	end)
end)
-- Static floor contact shading. Build only for nearby rooms, in slab-local coordinates.
local contacts={}
local compactMode
local weights={Baseboard=.6,Plinth=.57,Settee=.51,Bedstead=.39,["Writing desk"]=.25,
	["Fallen wardrobe"]=.52,["Overturned chair"]=.35,Switchgear=.53,Console=.44,
	["Wardrobe back"]=.48,["Spare motor"]=.41,Pedestal=.42,Luggage=.35}
local function makeContacts(slab,compact)
	local room=slab.Parent
	local V=Vector3
	local plane=Instance.new("Part")
	plane.Name="Contact shading"
	plane.Anchored=true plane.CastShadow=false plane.CanTouch=false plane.CanCollide=false
	plane.CanQuery=false plane.Transparency=1
	plane.Size=V.new(slab.Size.X,slab.Size.Z,.02)
	plane.CFrame=slab.CFrame*CFrame.fromMatrix(V.new(0,slab.Size.Y*.5-.004,0),-V.xAxis,-V.zAxis,-V.yAxis)
	local gui=Instance.new("SurfaceGui")
	gui.Name="Contact map" gui.Face=Enum.NormalId.Front gui.LightInfluence=1
	gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize gui.CanvasSize=compact and Vector2.new(256,256) or Vector2.new(512,512)
	gui.MaxDistance=48 gui.ClipsDescendants=true gui.Parent=plane
	local function rect(x,y,w,h,opacity,angle)
		local f=Instance.new("Frame")
		f.Position=UDim2.fromScale(x/32+.5,y/32+.5)
		f.Size=UDim2.fromScale(w/32,h/32)
		f.AnchorPoint=Vector2.new(.5,.5)
		f.BorderSizePixel=0 f.BackgroundColor3=Color3.fromRGB(3,3,4)
		f.BackgroundTransparency=1-opacity
		if angle then
			local g=Instance.new("UIGradient")
			g.Rotation=angle
			g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.36,.64),NumberSequenceKeypoint.new(1,1)})
			g.Parent=f
		end
		f.Parent=gui
		return f
	end
	for _,p in room:GetDescendants() do
		local opacity=weights[p.Name]
		if not opacity or not p:IsA("BasePart") then continue end
		local v=slab.CFrame:PointToObjectSpace(p.Position)
		local x,z=v.X,v.Z
		local w,d=p.Size.X,p.Size.Z
		if p.Name=="Baseboard" then
			if w>d then rect(x,z-math.sign(z)*.79,w,1.66,opacity,z>0 and -90 or 90)
			else rect(x-math.sign(x)*.79,z,1.66,d,opacity,x>0 and 180 or 0) end
		else
			if p.Name=="Wardrobe back" then d=3.55 z-=1.65 end
			local spread=math.clamp(math.min(w,d)*.38,.29,.98)
			local inset=math.min(w,d)*.16
			w-=inset d-=inset
			if compact then
				local patch=rect(x,z,w+spread,d+spread,opacity*.84)
				local edge=Instance.new("UIGradient")
				edge.Rotation=w>d and 90 or 0
				edge.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.26,0),NumberSequenceKeypoint.new(.74,0),NumberSequenceKeypoint.new(1,1)})
				edge.Parent=patch
				continue
			end
			rect(x,z,w,d,opacity)
			for _,s in {-1,1} do
				rect(x+s*(w+spread)*.5,z,spread,d,opacity,s==1 and 0 or 180)
				rect(x,z+s*(d+spread)*.5,w,spread,opacity,s==1 and 90 or -90)
			end
		end
	end
	plane.Parent=slab
	return plane
end
local function contactStep(root)
	local radius=player:GetAttribute("ContactRange") or 0
	local visible={}
	local compact=radius<=23
	if compactMode~=compact then
		for slab,plane in contacts do plane:Destroy() contacts[slab]=nil end
		compactMode=compact
	end
	if root and radius>0 then
		local added=false
		for _,slab in tags:GetTagged("HotelZone") do
			local delta=slab.Position-root.Position
			if (compact and math.abs(delta.X)<=16 and math.abs(delta.Z)<=16 and math.abs(delta.Y)<=12) or (not compact and delta.Magnitude<=radius) then
				visible[slab]=true
				if not contacts[slab] and not added and slab.Parent then
					contacts[slab]=makeContacts(slab,compact)
					added=true
				end
			end
		end
	end
	for slab,plane in contacts do
		if not visible[slab] or not plane.Parent then plane:Destroy() contacts[slab]=nil end
	end
end
local normal={Ambient=lighting.Ambient,OutdoorAmbient=lighting.OutdoorAmbient,FogEnd=lighting.FogEnd,FogStart=lighting.FogStart,ExposureCompensation=lighting.ExposureCompensation}
local current
local ambience
local dtSum=0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	dtSum+=dt
	if dtSum<.17 then return end
	dtSum=0
	local char=player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	contactStep(root)
	local zone
	if root then
		for _,slab in tags:GetTagged("HotelZone") do
			local delta=root.Position-slab.Position
			if math.abs(delta.X)<=16 and math.abs(delta.Z)<=16 and math.abs(delta.Y)<12 then zone=slab break end
		end
	end
	if zone==current then return end
	current=zone
	if ambience then ambience:Destroy() ambience=nil end
	local state=zone and zone:GetAttribute("Condition")
	local config=table.clone(normal)
	if state=="Dark" or state=="Ruined" then
		config.Ambient=Color3.fromRGB(4,5,7)
		config.OutdoorAmbient=config.Ambient
		config.FogStart=6 config.FogEnd=48
		config.ExposureCompensation=-.88
	elseif state=="Abandoned" then
		config.FogStart=9 config.FogEnd=68
	end
	tween:Create(lighting,TweenInfo.new(.49),config):Play()
	if zone and state~="Normal" then
		local source=Instance.new("Attachment")
		source.Position=Vector3.new(9,4,-8)
		source.Parent=zone
		ambience=source
		local wind=audio(source,9125440141,.055,true)
		wind.PlaybackSpeed=state=="Empty" and .7 or .51
		wind:Play()
	end
end)
local function chart(v)
	if v.Name~="Chart" or not v:IsA("SurfaceGui") then return end
	local function reveal()
		for i=1,10 do
			local label=v:FindFirstChild("Row"..i)
			if label then
				label.TextTransparency=.8
				tween:Create(label,TweenInfo.new(.48,Enum.EasingStyle.Sine,Enum.EasingDirection.Out,0,false,(i-1)*.055),{TextTransparency=0}):Play()
			end
		end
	end
	v:GetAttributeChangedSignal("Refresh"):Connect(reveal)
	reveal()
end
local hotel=workspace.Meridian:WaitForChild("Meridian Hotel")
hotel.DescendantAdded:Connect(chart)
for _,v in hotel:GetDescendants() do chart(v) end
bus.OnClientEvent:Connect(function(event,owner,fuse,final)
	if event~="seatFuse" or typeof(fuse)~="Instance" or not fuse.PrimaryPart then return end
	local cam=workspace.CurrentCamera
	local dest=fuse:GetPivot()*CFrame.Angles(0,0,-math.pi/2)
	if (cam.CFrame.Position-dest.Position).Magnitude>50 then return end
	local char=owner.Character
	local hand=char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	local copy=fuse:Clone()
	for _,part in copy:GetChildren() do part.Transparency=0 end
	copy.Name="Inserting cartridge"
	copy.Parent=workspace
	local own=player==owner
	local start=own and cam.CFrame*CFrame.new(.51,-.66,-1.24) or hand and hand.CFrame or dest*CFrame.new(0,-.8,-1)
	if own then player:SetAttribute("HandsBusyUntil",os.clock()+.85) end
	reach(owner,dest.Position)
	local grip=Instance.new("Model") grip.Name="Service grip"
	local function make(name,size,col,offset)
		local part=Instance.new("Part") part.Name=name part.Size=size part.Color=col part.CFrame=offset
		part.CanQuery=false part.CanTouch=false part.CanCollide=false part.Anchored=true part.CastShadow=false part.Parent=grip
		return part
	end
	if own then
		local C,V=CFrame.new,Vector3.new
		local skin=hand and hand.Color or Color3.fromRGB(180,147,122)
		grip.PrimaryPart=make("Palm",V(.26,.32,.19),skin,C())
		make("Sleeve",V(.33,.35,1.08),Color3.fromRGB(37,44,43),C(-.18,-.21,-.57)*CFrame.Angles(-.31,.28,0))
		for j=1,4 do make("Finger",V(.22,.067,.115),skin,C(.138,.18-.074*j,.085)*CFrame.Angles(0,-.26,0)) end
		make("Thumb",V(.15,.102,.25),skin,C(-.045,.136,.136)*CFrame.Angles(.42,-.22,0))
		grip.Parent=workspace
	end
	local socket=fuse.PrimaryPart
	local click=audio(socket,9113658569,.28) click.PlaybackSpeed=1.28
	local relay=audio(socket,9113658569,.21) relay.PlaybackSpeed=final and .58 or .81
	local t0=os.clock()
	local function ease(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
	local conn
	conn=game:GetService("RunService").RenderStepped:Connect(function()
		local t=os.clock()-t0
		if t>.86 or not socket.Parent then conn:Disconnect() copy:Destroy() grip:Destroy() return end
		local move=ease(t/.45)
		local fit=ease((t-.45)/.155)
		local retreat=ease((t-.61)/.25)
		local current=(start*CFrame.Angles(.26,0,-.69)):Lerp(dest*CFrame.new(0,0,-.43),move):Lerp(dest,fit)
		if copy.Parent then copy:PivotTo(current*CFrame.Angles(0,0,math.pi/2)) end
		if own then grip:PivotTo((current*CFrame.new(-.18,-.035,-.192)):Lerp(cam.CFrame*CFrame.new(.72,-1.4,-.54),retreat)) end
		if t>=.57 and not click:GetAttribute("Fired") then
			click:SetAttribute("Fired",true)
			click:Play()
			task.delay(.13,function() if relay.Parent then relay:Play() end end)
			local lamp=Instance.new("PointLight") lamp.Color=Color3.fromRGB(162,226,255) lamp.Range=4 lamp.Brightness=1.5 lamp.Parent=socket
			tween:Create(lamp,TweenInfo.new(.21),{Brightness=0}):Play()
			game:GetService("Debris"):AddItem(lamp,.28)
			for i=1,8 do
				local spark=Instance.new("Part") spark.Material=Enum.Material.Neon spark.Size=Vector3.new(.022,.022,.13)
				spark.Color=i%2==0 and lamp.Color or Color3.fromRGB(255,209,122)
				spark.CanCollide=false spark.CanQuery=false spark.CanTouch=false spark.Anchored=true spark.CastShadow=false
				local at=dest:PointToWorldSpace(Vector3.new(0,.41,-.09))
				local goal=dest:PointToWorldSpace(Vector3.new(math.sin(i*2.4)*.43,.34+math.cos(i*2.4)*.49,-.25-.05*i))
				spark.CFrame=CFrame.lookAt(at,goal) spark.Parent=workspace
				tween:Create(spark,TweenInfo.new(.09+i*.017),{CFrame=spark.CFrame+(goal-at),Transparency=1}):Play()
				game:GetService("Debris"):AddItem(spark,.28)
			end
		end
		if t>=.63 and copy.Parent then copy:Destroy() end
	end)
end)
