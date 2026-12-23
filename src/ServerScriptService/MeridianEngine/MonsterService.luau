local A=require(script.Parent.Architecture)
local D=require(script.Parent.DataService)
local H=require(script.Parent.HealthService)
local PathfindingService=game:GetService("PathfindingService")
local M={}
local V=Vector3.new
local specs={
	["The Warden"]={6.7,42,"warden"},
	["The Runner"]={15.3,18,"runner"},
	["Bell Porter"]={11.3,25,"bell"},
	["The Veil"]={9.8,24,"veil"},
	Listener={7.8,27,"hearing"},
	Reflection={10.9,22,"glass"},
	Watcher={13.7,30,"statue"},
	Shadow={12.1,23,"shadow"},
	Mimic={10.0,19,"copy"},
	["Shy One"]={13.4,29,"gaze"},
	Crawler={10.8,32,"ceiling"},
	Spider={13.5,26,"spider"},
	Janitor={9.6,22,"patrol"},
	Collector={12.4,32,"anomaly"},
}
local builds={
	-- scale, swept width, standing height, minimum passage height, reach delay
	["The Warden"]={1.44,4.72,9.42,6.99,.64},
	["The Runner"]={1.35,3.04,7.88,5.84,.22},
	["Bell Porter"]={1.41,4.34,9.1,6.91,.54},
	["The Veil"]={1.36,3.15,8.94,6.73,.65},
	Listener={1.31,3.38,8.46,6.32,.42},
	Reflection={1.29,3.33,8.25,6.37,.28},
	Watcher={1.38,3.56,9.04,6.77,.5},
	Shadow={1.32,3.78,8.44,6.51,.27},
	Mimic={1.25,3.12,8.15,6.12,.39},
	["Shy One"]={1.35,3.22,8.85,6.3,.46},
	Crawler={1.53,5.1,6.25,4.8,.33},
	Spider={1.6,5.28,6.34,4.6,.29},
	Janitor={1.36,3.99,8.86,6.47,.38},
	Collector={1.39,3.87,9.07,6.63,.43}
}
local Passage=require(script.Parent.Passage)
local function duck(m,level)
	local root=m.model.PrimaryPart
	local wanted=false
	for _,port in level.ports or {} do
		local rel=port.cf:PointToObjectSpace(m.pos)
		if math.abs(rel.X)<5.4 and math.abs(rel.Z)<7.8 then wanted=true break end
	end
	if wanted~=m.low then
		m.low=wanted m.bendUntil=os.clock()+.33
		root:SetAttribute("Low",wanted)
		if wanted and m.disguise then
			m.disguise:Destroy() m.disguise=nil root:AddTag("MeridianCreature")
		end
	end
end
local function stepThrough(run,m,direction,amount,ignore,now)
	local root=m.model.PrimaryPart
	local info=m.build
	local waitAtDoor=false
	local push=false
	for _,port in run.level.ports or {} do
		local rel=port.cf:PointToObjectSpace(m.pos)
		local dz=port.cf:VectorToObjectSpace(direction).Z
		if math.abs(rel.X)>5.2 or math.abs(rel.Z)>5.25 or dz*rel.Z>=0 or math.abs(dz)<.12 then continue end
		if info[4]>7.54 or info[2]>6.72 then
			m.patrolIndex=m.patrolIndex%math.max(1,#run.level.points)+1 m.path=nil m.memoryAt=0
			m.avoidUntil=now+3 m.retreat=m.pos-direction*6
			return false
		end
		if port.model and (not port.open or port.busy) then
			if math.abs(rel.Z)<3.52 and not port.busy then m.retreat=m.pos-direction*2.7 m.avoidUntil=now+1.15 return false end
			if m.atDoor~=port then m.atDoor=port m.touchAt=now+info[5] end
			m.look=port.cf.LookVector*(rel.Z>0 and 1 or -1)
			push=true waitAtDoor=true
			if now>=m.touchAt and not port.busy then Passage.toggle(port,true,rel.Z) end
			break
		end
	end
	if root:GetAttribute("Push")~=push then root:SetAttribute("Push",push) end
	if waitAtDoor then return false end
	m.atDoor=nil
	if m.low and now<m.bendUntil then return false end
	local height=m.low and info[4] or info[3]
	local width=info[2]
	local box=V(width,height-.24,width)
	local center=m.pos+V(0,height*.5-2.85,0)
	local params=m.cast
	params.FilterDescendantsInstances=ignore
	local hit=workspace:Blockcast(CFrame.new(center),box,direction*amount,params)
	if hit then
		local slide=direction-hit.Normal*direction:Dot(hit.Normal)
		if math.abs(hit.Normal.Y)<.15 and slide.Magnitude>.16 then
			local along=slide.Unit*amount*.83
			if not workspace:Blockcast(CFrame.new(center),box,along,params) then
				m.pos+=along m.look=slide.Unit m.blockedSince=nil
				return true
			end
		end
		m.stuckUntil=now+1.25
		m.blockedSince=m.blockedSince or now
		if now-m.blockedSince>1.8 then
			m.path=nil m.blockedSince=nil
			m.avoidUntil=now+1.6 m.retreat=m.pos-direction*4
			m.patrolIndex=m.patrolIndex%math.max(1,#run.level.points)+1
		end
		return false
	end
	m.blockedSince=nil
	m.pos+=direction*amount m.look=direction
	return true
end
local function ray(run,a,b,ignore)
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances=ignore or {}
	params.RespectCanCollide=true
	return workspace:Raycast(a,b-a,params)
end
local function see(run,s,pos,radius)
	local offset=pos-(s.root.Position+V(0,.8,0))
	if offset.Magnitude>radius or offset.Magnitude<.01 then return false end
	local look=s.look or s.root.CFrame.LookVector
	return look:Dot(offset.Unit)>.63 and not ray(run,s.root.Position+V(0,.8,0),pos,{s.player.Character})
end
local function getTarget(run,m)
	local result,score,observed=nil,math.huge,false
	for p,s in run.members do
		if s.root and s.status=="ok" and not s.hide and not run.inCab(s) then
			local dist=(s.root.Position-m.pos).Magnitude
			local looked=see(run,s,m.pos+V(0,.8,0),37)
			if looked then
				observed=true
				if not m.seen[p] then m.seen[p]=true D.record(p,"seen",m.name) end
			end
			local mode=m.spec[3]
			local loud=s.sprint and s.root.AssemblyLinearVelocity.Magnitude>3
			local LOS=not ray(run,m.pos+V(0,.3,0),s.root.Position,{s.player.Character})
			local detect
			if mode=="warden" then
				detect=LOS and (dist<13 or (s.inv.lit and dist<36) or (loud and dist<25))
			elseif mode=="runner" then
				detect=LOS and (dist<10 or loud and dist<38 or (m.target==s and dist<29))
			elseif mode=="bell" then
				detect=(s.inv.carried>0 and dist<46) or (LOS and dist<9)
			elseif mode=="veil" then
				detect=LOS and not looked and not s.inv.lit and dist<33
			elseif mode=="hearing" then detect=(dist<12 and LOS) or (loud and dist<43)
			elseif mode=="glass" then detect=(looked or dist<9) and LOS
			elseif mode=="gaze" then detect=looked or (m.anger and m.anger>os.clock() and dist<38)
			elseif mode=="shadow" then detect=(s.inv.lit and dist<41 and LOS) or (dist<7 and LOS)
			elseif mode=="anomaly" then detect=(dist<35 and LOS) or (s.markUntil or 0)>os.clock()
			elseif mode=="copy" then detect=(dist<18 and LOS) or (m.target==s and dist<28)
			else detect=(dist<(mode=="patrol" and 24 or 30) and LOS) or (dist<8) end
			if not detect and loud and dist<32 and not result and mode~="statue" and mode~="veil" and mode~="gaze" and mode~="shadow" and (m.hearAt or 0)<os.clock() then
				m.noise=s.root.Position+V(run.rng:NextNumber(-2,2),0,run.rng:NextNumber(-2,2))
				m.hearAt=os.clock()+1.3
				m.listenUntil=os.clock()+3.6
			end
			if detect and (s.smoke or 0)<os.clock() and dist<score then result,score=s,dist end
			if mode=="gaze" and looked then m.anger=os.clock()+9 end
		end
	end
	return result,score,observed
end
function M.spawn(run,name,point)
	local spec=specs[name]
	if not spec or #run.monsters>=3 or not run.level or run.phase~="floor" then return end
	local level=run.level
	local model=Instance.new("Model")
	model.Name=name
	local root=A.part(model,"Presence",V(.2,.2,.2),point+V(0,2.9,0),A.ink,nil,false)
	root.Transparency=1
	root:SetAttribute("Species",name)
	root:SetAttribute("SizeFactor",builds[name][1])
	model.PrimaryPart=root
	model.Parent=level.model
	local monster={model=model,name=name,spec=spec,pos=point+V(0,2.9,0),lastPath=0,seen={},look=V(0,0,-1),patrolIndex=1}
	monster.build=builds[name]
	monster.cast=RaycastParams.new() monster.cast.RespectCanCollide=true
	run.level.occupants=run.monsters
	if name=="Mimic" then
		local player=next(run.members)
		local character=player and player.Character
		if character then
			local old=character.Archivable
			character.Archivable=true
			local clone=character:Clone()
			character.Archivable=old
			if clone then
				clone.Name="Borrowed appearance"
				for _,d in clone:GetDescendants() do
					if d:IsA("BaseScript") or d:IsA("ModuleScript") or d:IsA("Sound") or d:IsA("Light") or d:IsA("ProximityPrompt") then
						d:Destroy()
					elseif d:IsA("BasePart") then
						d.Anchored=d.Name=="HumanoidRootPart" d.Massless=true d.CanCollide=false d.CanTouch=false d.CanQuery=false
					end
				end
				local hum=clone:FindFirstChildOfClass("Humanoid")
				if hum then hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end
				clone:ScaleTo(1.23)
				clone.Parent=model
				monster.disguise=clone
				if hum then
					local animator=hum:FindFirstChildOfClass("Animator") or Instance.new("Animator",hum)
					local clip=Instance.new("Animation")
					clip.AnimationId=hum.RigType==Enum.HumanoidRigType.R15 and "rbxassetid://507777826" or "rbxassetid://180426354"
					local ok,track=pcall(function() return animator:LoadAnimation(clip) end)
					if ok then monster.walk=track track.Looped=true track:Play(.25) end
				end
			end
		end
	end
	if not monster.disguise then root:AddTag("MeridianCreature") end
	table.insert(run.monsters,monster)
	return monster
end
local function plan(run,m,goal)
	local now=os.clock()
	if m.planning or now-m.lastPath<.8 then return end
	m.lastPath=now m.planning=true
	local from=m.pos
	task.spawn(function()
		local path=PathfindingService:CreatePath({AgentRadius=m.build[2]*.5+.32,AgentHeight=m.build[4],AgentCanJump=false,WaypointSpacing=5})
		local ok=pcall(function() path:ComputeAsync(from,goal) end)
		if ok and path.Status==Enum.PathStatus.Success and m.model.Parent then
			m.failed=0 m.path=path:GetWaypoints() m.waypoint=2
		else
			m.path=nil m.waypoint=nil
			if m.model.Parent and (m.avoidUntil or 0)<os.clock() then
				m.failed=(m.failed or 0)+1
				if m.failed>=2 then
					m.failed=0 m.avoidUntil=os.clock()+2
					m.retreat=m.pos-m.look*4
					m.patrolIndex=m.patrolIndex%math.max(1,#run.level.points)+1
				end
			end
		end
		path:Destroy() m.planning=false
	end)
end
local function pose(m,moving,now)
	local mode=m.spec[3]
	if m.disguise then
		local close=m.target and (m.target.root.Position-m.pos).Magnitude<8.5
		if close then
			m.disguise:Destroy() m.disguise=nil
			m.model.PrimaryPart:AddTag("MeridianCreature")
		else
			if m.walk then m.walk:AdjustSpeed(moving and 1 or 0) end
			local body=m.pos+V(0,moving and math.sin(now*10)*.13 or 0,0)
			m.disguise:PivotTo(CFrame.lookAt(body,body+m.look))
		end
	end
	local y,flip=0,0
	if mode=="ceiling" then
		local down=m.low or m.target and (m.target.root.Position-m.pos).Magnitude<7
		y=down and -1.7 or 5.53
		flip=down and 0 or math.pi
	elseif mode=="spider" then y=-1.7 end
	local base=m.pos+V(0,y,0)
	local root=m.model.PrimaryPart
	root.CFrame=CFrame.lookAt(base,base+m.look)*CFrame.Angles(0,0,flip)
	local state="Idle"
	if now<(m.strikeUntil or 0) then state="Strike"
	elseif now<(m.detectUntil or 0) then state="Detect"
	elseif moving then state=m.target and "Hunt" or "Patrol" end
	if root:GetAttribute("Motion")~=state then root:SetAttribute("Motion",state) end
end
function M.step(run,dt)
	local now=os.clock()
	for i,m in run.monsters do
		if not m.model.Parent then continue end
		duck(m,run.level)
		local target,dist,observed=getTarget(run,m)
		if target and not m.target and now>(m.memoryAt or 0) then
			m.detectUntil=now+.58
			local delta=(target.root.Position-m.pos)*V(1,0,1)
			if delta.Magnitude>.01 then m.look=delta.Unit end
		end
		m.target=target
		if target then
			m.noise=nil
			m.memory=target.root.Position
			m.memoryAt=now+(m.name=="Listener" and 8 or 5)
			m.searchAt=m.memoryAt+3
			m.searchPoint=nil
		elseif m.memory and not m.searchPoint and now<m.searchAt and (m.pos-m.memory).Magnitude<4 then
			local best=math.huge
			for _,point in run.level.points do
				local distance=(point-m.memory).Magnitude
				if distance>4 and distance<best then best=distance m.searchPoint=point+V(0,2.9,0) end
			end
		end
		local distracted=run.lure and run.lure.expires>now and (m.name~="Shadow" or run.lure.kind=="flare")
		local destination
		if distracted then destination=run.lure.pos
		elseif target then destination=target.root.Position
		elseif m.noise and now<m.listenUntil then destination=m.noise
		elseif m.searchPoint and now<m.searchAt then destination=m.searchPoint
		elseif (m.memoryAt or 0)>now then destination=m.memory
		elseif #run.level.points>0 then
			local patrol=run.level.points[m.patrolIndex]+V(0,2.9,0)
			if (patrol-m.pos).Magnitude<3 then m.patrolIndex=m.patrolIndex%#run.level.points+1 end
			destination=run.level.points[m.patrolIndex]+V(0,2.9,0)
		end
		local state=target and (now<(m.detectUntil or 0) and "Suspicious" or "Chase")
			or m.noise and now<m.listenUntil and "Suspicious"
			or m.memory and now<m.searchAt and "Search"
			or m.memory and now<m.searchAt+1.5 and "Lost" or "Patrol"
		local presence=m.model.PrimaryPart
		if presence:GetAttribute("Awareness")~=state then presence:SetAttribute("Awareness",state) end
		if state=="Lost" then destination=nil end
		if destination and (m.build[4]>7.54 or m.build[2]>6.72) and now>(m.avoidUntil or 0) then
			for _,port in run.level.ports or {} do
				local rel=port.cf:PointToObjectSpace(m.pos)
				local goal=port.cf:PointToObjectSpace(destination)
				if math.abs(rel.Z)<11 and math.abs(rel.X)<6 and rel.Z*goal.Z<0 then
					m.patrolIndex=m.patrolIndex%math.max(1,#run.level.points)+1
					m.path=nil m.memoryAt=0 m.avoidUntil=now+3
					m.retreat=m.pos+port.cf.ZVector*(rel.Z>0 and 5 or -5)
					presence:SetAttribute("Awareness","Retreat")
					break
				end
			end
		end
		local speed=m.spec[1]*run.difficulty.speed*(target and 1 or .59)
		if m.name=="The Runner" and target then
			m.burst=m.burst or now
			if (now-m.burst)%4.4>2.65 then speed*=.36 end
		elseif not target then m.burst=nil end
		m.speed=(m.speed or 0)+(speed-(m.speed or 0))*(1-math.exp(-dt*4.2))
		if now<(m.avoidUntil or 0) then destination=m.retreat end
		local moved=false
		if destination and not (m.name=="The Veil" and observed and not distracted) and now>(m.detectUntil or 0) and now>(m.strikeUntil or 0) and (not observed or m.name~="Watcher") and now>(m.stunned or 0) then
			local goal=V(destination.X,m.pos.Y,destination.Z)
			local exclusions={m.model}
			for p in run.members do if p.Character then table.insert(exclusions,p.Character) end end
			local function blocked(a,b)
				if (b-a).Magnitude<.05 then return false end
				m.cast.FilterDescendantsInstances=exclusions
				local w=m.build[2]
				local h=m.build[4]
				return workspace:Blockcast(CFrame.new(a+V(0,h*.5-2.85,0)),V(w,h-.24,w),b-a,m.cast)
			end
			if blocked(m.pos,goal) or (m.stuckUntil or 0)>now then
				plan(run,m,goal)
				local waypoint=m.path and m.path[m.waypoint or 2]
				if waypoint then
					goal=V(waypoint.Position.X,m.pos.Y,waypoint.Position.Z)
					if (goal-m.pos).Magnitude<.79 then m.waypoint+=1 end
				else goal=m.pos end
			end
			local offset=goal-m.pos
			if offset.Magnitude>.55 then
				local direction=offset.Unit
				moved=stepThrough(run,m,direction,math.min(offset.Magnitude,dt*m.speed,1.1),exclusions,now)
			end
		end
		if target and dist<3.8 and not (m.name=="The Veil" and observed) and now>(m.detectUntil or 0) and not ray(run,m.pos,target.root.Position,{target.player.Character}) and not distracted and not (m.name=="Watcher" and observed) and now>(m.stunned or 0) and now>(m.attackAt or 0) then
			m.attackAt=now+1.9
			m.strikeUntil=now+.43
			H.damage(run,target,math.floor(m.spec[2]*run.difficulty.harm))
			run.signal(target.player,"cue",m.name)
		end
		if not moved then m.speed=0 end
		if m.atDoor and (m.atDoor.open or not destination or now>m.touchAt+2.5) then m.atDoor=nil presence:SetAttribute("Push",false) end
		pose(m,moved,now)
		if not target and (m.inspectAt or 0)<now and (m.name=="Collector" or m.name=="Janitor" or m.name=="The Warden") then
			m.inspectAt=now+5
			for _,h in run.hides do
				local s=h.user
				if s and (m.pos-h.part.Position).Magnitude<5 and not ray(run,m.pos,h.part.Position,{s.player.Character}) and run.rng:NextNumber()<.39 then
					H.leaveHide(s) H.damage(run,s,15) break
				end
			end
		end
	end
end
return M