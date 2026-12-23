local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local self=game.Players.LocalPlayer
local black=rgb(25,28,30)
local metal=rgb(64,70,69)
local brass=rgb(171,129,73)
local function build(hand,first)
	local model=Instance.new("Model") model.Name="Meridian torch"
	local function piece(n,size,cf,color,mat)
		local part=Instance.new("Part") part.Name=n part.CanQuery=false part.CanCollide=false part.CanTouch=false part.Anchored=true part.CastShadow=false
		part.Size=size part.Color=color part.CFrame=cf part.Material=mat or Enum.Material.Metal part.Parent=model
		return part
	end
	local function ring(name,z,len,d,col,mat)
		local p=piece(name,V(len,d,d),C(0,0,z)*R(0,math.pi/2,0),col,mat)
		p.Shape=Enum.PartType.Cylinder return p
	end
	local barrel=ring("Anodized barrel",0,1.08,.245,black,Enum.Material.DiamondPlate)
	ring("Cap",.535,.105,.282,metal)
	ring("Heel",.591,.018,.213,black)
	ring("Contact",.604,.026,.097,brass)
	for i=1,5 do ring("Cooling fin",-.27-i*.042,.026,.278+i*.014,metal) end
	ring("Housing",-.555,.17,.399,black)
	local trim=ring("Band",-.504,.03,.407,brass)
	ring("Bezel",-.64,.056,.43,metal)
	local lens=ring("Lens",-.673,.015,.362,rgb(176,197,196),Enum.Material.Glass)
	piece("Switch",V(.107,.058,.151),C(0,.121,-.211),black,Enum.Material.Rubber)
	local lamp=piece("Charge",V(.038,.018,.064),C(0,.149,-.221),brass,Enum.Material.Neon)
	model.PrimaryPart=barrel
	if first then
		local skin=hand.Color
		local function rounded(n,size,cf,col)
			local part=piece(n,size,cf,col,Enum.Material.SmoothPlastic)
			local mesh=Instance.new("SpecialMesh") mesh.MeshType=Enum.MeshType.Sphere mesh.Parent=part
		end
		rounded("Palm",V(.365,.36,.52),C(.102,-.115,.12),skin)
		piece("Cuff",V(.34,.32,.54),C(.22,-.237,.415)*R(.41,.44,0),rgb(38,42,41),Enum.Material.Fabric)
		piece("Sleeve",V(.426,.392,.89),C(.49,-.504,.87)*R(.49,.57,0),rgb(26,31,34),Enum.Material.Fabric)
		for i=1,4 do
			local z=-.158+i*.106
			rounded("Knuckle",V(.3,.126,.118),C(-.029,-.126,z)*R(0,0,-.17),skin)
			rounded("Finger",V(.13,.225,.113),C(-.142,-.036,z)*R(0,0,-.18),skin)
		end
		rounded("Thumb",V(.154,.176,.39),C(.136,.071,-.035)*R(.3,-.25,.25),skin)
	end
	return {model=model,hand=hand,trim=trim,lamp=lamp,lens=lens}
end
local others={}
local function updateOthers()
	for _,p in game.Players:GetPlayers() do
		if p==self then continue end
		local char=p.Character
		local root=char and char:FindFirstChild("HumanoidRootPart")
		local flash=root and root:FindFirstChild("SharedFlash")
		local hand=char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
		local visible=hand and flash and flash.Enabled and (root.Position-workspace.CurrentCamera.CFrame.Position).Magnitude<65
		local old=others[p]
		if old and (not visible or old.hand~=hand) then old.model:Destroy() others[p]=nil end
		if visible and not others[p] then
			local t=build(hand,false)
			t.lens.Color=flash.Color t.lens.Material=Enum.Material.Neon
			t.model:ScaleTo(1.38)
			t.model:PivotTo(CFrame.lookAt(hand.Position,hand.Position+root.CFrame.LookVector))
			for _,obj in t.model:GetChildren() do
				obj.Massless=true obj.Anchored=false
				local w=Instance.new("WeldConstraint") w.Part0=hand w.Part1=obj w.Parent=obj
			end
			t.model.Parent=char others[p]=t
		end
	end
end
game.Players.PlayerRemoving:Connect(function(p) if others[p] then others[p].model:Destroy() others[p]=nil end end)
local cast=RaycastParams.new() cast.RespectCanCollide=true
local view,blend,check=nil,0,0
return function(cam,state,show,light,cone,dt,lag)
	local now=os.clock()
	if now>check then check=now+.2 updateOthers() end
	local char=self.Character
	local hand=char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	local visible=show and hand and now>(self:GetAttribute("HandsBusyUntil") or 0) and cam.CameraType==Enum.CameraType.Custom
	if view and view.hand~=hand then view.model:Destroy() view=nil end
	if not hand or not show then
		if view then view.model.Parent=nil end
		blend=0 return
	end
	if not view then view=build(hand,true) end
	blend+=((visible and 1 or 0)-blend)*(1-math.exp(-dt*15))
	if blend<.015 then view.model.Parent=nil return end
	local lit=cone.Enabled
	local factor=math.clamp(cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y),.55,1)
	local y=-.424-.061*math.sin(now*1.86)*.17-(1-blend)*.9-(lit and 0 or .063)
	local at=V(.57*factor+math.clamp(lag*.014,-.075,.075),y,-1.15)
	local frame=cam.CFrame*CFrame.lookAt(at,V(0,lit and 0 or -1.32,-5.7))*R(0,0,-.13)
	view.model:PivotTo(frame*R(0,math.pi/2,0))
	view.model.Parent=cam
	view.lens.Material=lit and Enum.Material.Neon or Enum.Material.Glass
	view.lens.Color=cone.Color view.trim.Color=state.beam=="pro" and brass or metal
	view.lamp.Color=(state.charge or 0)<15 and rgb(252,74,45) or lit and rgb(102,229,169) or rgb(88,93,85)
	if lit and blend>.78 then
		local origin=frame:PointToWorldSpace(V(0,0,-.72))
		cast.FilterDescendantsInstances={char}
		if workspace:Raycast(cam.CFrame.Position,origin-cam.CFrame.Position,cast) then origin=cam.CFrame.Position end
		light.CFrame=CFrame.lookAt(origin,cam.CFrame:PointToWorldSpace(V(0,0,-13)))
	end
end