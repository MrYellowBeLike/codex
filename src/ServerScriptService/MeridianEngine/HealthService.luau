local A=require(script.Parent.Architecture)
local H={}
function H.setup(run,s)
	local p=s.player
	local character=p.Character
	local hum=character and character:FindFirstChildOfClass("Humanoid")
	local root=A.root(p)
	if not (root and hum) then return false end
	s.hum=hum s.root=root s.hp=100 s.stamina=100 s.status="ok" s.sprint=false
	hum.MaxHealth=100 hum.Health=100 hum.WalkSpeed=12.5
	hum.JumpPower=0 hum.JumpHeight=0
	hum.Died:Connect(function()
		if run.members[p]==s and s.hum==hum and s.status~="out" then H.out(run,s) end
	end)
	return true
end
local function swing(h,open)
	for _,door in h.doors or {} do
		if door.part.Parent then A.slide(door.part,open and door.open or door.closed,.38) end
	end
end
function H.leaveHide(s,animate)
	local h=s.hide
	if not h then return end
	s.hide=nil
	local root=s.root
	if h.motion then h.motion:Cancel() end
	local function release()
		if h.user~=s then return end
		h.user=nil
		if h.track then h.track:Stop(.23) h.track:Destroy() h.track=nil end
		if root and root.Parent and s.status=="ok" and not s.hide then
			root.CFrame=h.exit
			root.Anchored=false
		end
		s.exiting=nil
		swing(h,false)
	end
	if not animate or not root.Parent then release() return end
	s.exiting=true
	swing(h,true)
	task.delay(h.bed and 0 or .38,function()
		if not root.Parent or not h.part.Parent then release() return end
		A.slide(root,h.exit,.63)
		task.delay(.65,release)
	end)
end
function H.hide(run,s,h)
	if s.hide==h then H.leaveHide(s,true) return end
	if h.user or s.hide or s.exiting or s.status~="ok" then return end
	h.user=s s.hide=h
	s.hideAt=os.clock()
	s.sprint=false s.inv.lit=false
	local root=s.root
	root.Anchored=true
	swing(h,true)
	local animator=s.hum:FindFirstChildOfClass("Animator")
	if animator then
		local clip=Instance.new("Animation")
		local r15=s.hum.RigType==Enum.HumanoidRigType.R15
		clip.AnimationId="rbxassetid://"..(h.bed and (r15 and "507784897" or "180436148") or (r15 and "507777826" or "180426354"))
		local ok,track=pcall(function() return animator:LoadAnimation(clip) end)
		if ok then
			h.track=track track.Priority=Enum.AnimationPriority.Action track:Play(.2)
			task.delay(.84,function() if h.track==track then track:Stop(.2) end end)
		end
	end
	local function slide(goal,duration)
		h.motion=game:GetService("TweenService"):Create(root,TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{CFrame=goal})
		h.motion:Play()
	end
	slide(h.bed and h.exit*CFrame.new(0,-1.47,0)*CFrame.Angles(.63,0,0) or h.exit,.34)
	task.delay(.36,function()
		if s.hide~=h or not root.Parent then return end
		slide(h.inside,.56)
		task.delay(.58,function() if s.hide==h then swing(h,false) end end)
	end)
end
function H.out(run,s)
	if s.status=="out" then return end
	H.leaveHide(s)
	s.status="out" s.hp=0 s.inv.lit=false
	if s.revive then s.revive:Destroy() s.revive=nil end
	if s.root and s.root.Parent then s.root.Anchored=true end
	run.drop(s)
	run.signal(s.player,"shock","Связь потеряна")
end
function H.damage(run,s,amount)
	if s.status~="ok" or os.clock()<(s.invulnerable or 0) then return end
	s.hp=math.max(0,s.hp-amount) s.invulnerable=os.clock()+1.15
	if s.hp>0 then
		if s.hum then s.hum.Health=s.hp end
		run.signal(s.player,"hurt","")
		return
	end
	H.leaveHide(s)
	s.status="down" s.downAt=os.clock()+24 s.inv.lit=false s.sprint=false
	s.hum.Health=1 s.hum.WalkSpeed=0 s.root.Anchored=true
	run.signal(s.player,"shock","Вы ранены. Дождитесь помощи")
	s.revive=A.prompt(s.root,"Поднять",s.player.DisplayName,2,function(helper)
		local other=run.members[helper]
		if not other or other==s or other.status~="ok" or other.hide or s.status~="down" then return end
		s.status="ok" s.hp=42 s.hum.Health=42 s.root.Anchored=false
		s.invulnerable=os.clock()+3
		if s.revive then s.revive:Destroy() s.revive=nil end
		run.signal(s.player,"notice","Товарищ поднял вас")
	end,7)
end
function H.step(run,s,dt)
	local now=os.clock()
	if s.status=="down" and now>=s.downAt then H.out(run,s) end
	if s.status~="ok" then return end
	if s.hide and now-s.hideAt>=15 then
		H.leaveHide(s,true) run.signal(s.player,"notice","В укрытии стало слишком тесно")
	end
	if not (s.hum and s.hum.Parent) then H.out(run,s) return end
	local moving=s.root and s.root.AssemblyLinearVelocity.Magnitude>2
	if s.stamina<=0 then s.sprint=false end
	local sprint=s.sprint and moving and not s.hide
	s.stamina=math.clamp(s.stamina+(sprint and -17 or 11)*dt,0,100)
	s.hum.WalkSpeed=s.sprint and 19.5 or 12.5
	if s.inv.lit then
		s.inv.charge=math.max(0,s.inv.charge-dt*(s.inv.light=="pro" and .46 or .73))
		if s.inv.charge==0 then s.inv.lit=false end
	end
end
return H