local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local TeleportService=game:GetService("TeleportService")
local root=script.Parent
local A=require(root.Architecture)
local Data=require(root.DataService)
local Diff=require(root.DifficultyService)
local Lobby=require(root.LobbyService)
local Elevator=require(root.ElevatorService)
local remote=Instance.new("RemoteEvent") remote.Name="MeridianBus" remote.Parent=ReplicatedStorage
local world=workspace:FindFirstChild("Meridian") or Instance.new("Folder")
world.Name="Meridian" world.Parent=workspace
A.lighting()
local room=world:WaitForChild("Meridian Hotel")
local blocks={}
local spawn=room["Hotel Arrival"]
for i=1,3 do
	local model=room["Hotel Lift 0"..i]
	blocks[i]={model=model,x=model.Back.Position.X,display=model["Room annunciator"].SurfaceGui.Inscription}
end
for _,obj in workspace:GetChildren() do
	if obj:IsA("SpawnLocation") then obj.Enabled=false end
	if obj:IsA("BasePart") and obj.Name=="Baseplate" then obj.CanCollide=false obj.Transparency=1 end
end
local dedicated=game.PrivateServerId~="" and game.PrivateServerOwnerId==0 and not RunService:IsStudio()
local sessions={}
if not dedicated then
	task.spawn(function()
		local chart=room["Meridian Salon"].Records.Chart
		local names={}
		while room.Parent do
			local ok,rows=pcall(Data.top)
			if ok then
				for i=1,10 do
					local row=rows[i]
					local title="—"
					if row then
						if not names[row.key] then
							local found,name=pcall(Players.GetNameFromUserIdAsync,Players,tonumber(row.key))
							if found then names[row.key]=name end
						end
						title=names[row.key] or ("ID "..row.key)
					end
					chart["Row"..i].Text=string.format("  %02d   %s",i,title)
					chart["Best"..i].Text=row and tostring(row.value) or ""
				end
				chart.Status.Text=(RunService:IsStudio() and "STUDIO   /   ЛОКАЛЬНЫЕ РЕЗУЛЬТАТЫ" or "МИРОВОЙ ТОП 10").."     •     ПРОЙДЕНО ЭТАЖЕЙ"
				chart:SetAttribute("Refresh",os.time())
			else chart.Status.Text="ОБНОВЛЕНИЕ ОТЛОЖЕНО" end
			task.wait(RunService:IsStudio() and 15 or 90)
		end
	end)
end
local function session(p)
	for active in sessions do
		if active.members[p] then return active end
	end
end
local lobby
local handshake
local throttles={}
local function free(p) return not session(p) and not dedicated end
local function returnRun(active)
	if not sessions[active] or active.closed then return end
	if dedicated and next(active.members) then
		if active.returning then return end
		active.returning=true
		local group={}
		for p in active.members do if p.Parent==Players then table.insert(group,p) end end
		if #group>0 then
			local ok=pcall(function() TeleportService:TeleportAsync(game.PlaceId,group) end)
			if not ok then active.signal(nil,"notice","Повторите возврат в холл") end
			task.delay(9,function() active.returning=false end)
			return
		end
	end
	active.closed=true
	for p,s in active.members do
		if p.Parent==Players then
			if s.root and s.root.Parent then s.root.Anchored=false end
			p.RespawnLocation=spawn
			task.spawn(function() p:LoadCharacterAsync() end)
			remote:FireClient(p,"signal","lobby","")
		end
	end
	if active.level then active.level.model:Destroy() end
	sessions[active]=nil
end
local function start(group,mode)
	if #group==0 then return false end
	local index=0
	local used={}
	for active in sessions do used[active.lane]=true end
	while used[index] do index+=1 end
	local active=Elevator.create(world,remote,group,mode,returnRun,index)
	if active then sessions[active]=true end
	return active~=nil
end
lobby=Lobby.create(blocks,spawn,remote,start,free)
Players.CharacterAutoLoads=false
local function add(p)
	p.RespawnLocation=spawn
	task.spawn(Data.load,p)
	p:LoadCharacterAsync()
	if not dedicated then task.spawn(lobby.accept,p) return end
	local join=p:GetJoinData()
	local ticket=join.TeleportData
	if join.SourcePlaceId~=game.PlaceId or typeof(ticket)~="table" or ticket.stage~="MeridianRun"
		or typeof(ticket.mode)~="string" or not Diff.Modes[ticket.mode] or typeof(ticket.ids)~="table"
		or #ticket.ids>4 or not table.find(ticket.ids,p.UserId) or typeof(ticket.nonce)~="string" then
		remote:FireClient(p,"signal","notice","Билет на забег недействителен")
		task.delay(1,function() if p.Parent then pcall(function() TeleportService:TeleportAsync(game.PlaceId,{p}) end) end end)
		return
	end
	if next(sessions) then
		pcall(function() TeleportService:TeleportAsync(game.PlaceId,{p}) end)
		return
	end
	if not handshake then handshake={mode=ticket.mode,ids=ticket.ids,nonce=ticket.nonce,deadline=os.clock()+24,players={}} end
	if handshake.nonce==ticket.nonce and table.find(handshake.ids,p.UserId) then handshake.players[p.UserId]=p end
end
local commands={preferences=true,join=true,leave=true,start=true,cancel=true,difficulty=true,privacy=true,invite=true,cosmetic=true,
	sprint=true,flash=true,look=true,use=true,buy=true,unhide=true,["return"]=true,skin=true}
remote.OnServerEvent:Connect(function(p,cmd,value)
	if typeof(cmd)~="string" or not commands[cmd] or (typeof(value)=="string" and #value>64) then return end
	local now=os.clock()
	local times=throttles[p] or {} throttles[p]=times
	local bucket=cmd=="preferences" and "prefs" or cmd=="look" and "look" or "game"
	local cd=cmd=="look" and .115 or .085
	if now<(times[bucket] or 0) then return end
	times[bucket]=now+cd
	if cmd=="preferences" then Data.preferences(p,value) return end
	local run=session(p)
	if run then Elevator.action(run,p,cmd,value)
	elseif free(p) then lobby.action(p,cmd,value) end
end)
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(p)
	lobby.leave(p)
	throttles[p]=nil
	local run=session(p)
	if run then Elevator.playerLeft(run,p) end
	task.spawn(Data.remove,p)
end)
for _,p in Players:GetPlayers() do task.spawn(add,p) end
task.spawn(function()
	while task.wait(60) do for _,p in Players:GetPlayers() do task.spawn(Data.save,p) end end
end)
game:BindToClose(function()
	if RunService:IsStudio() then return end
	local n=0
	for _,p in Players:GetPlayers() do
		n+=1 task.spawn(function() Data.remove(p) n-=1 end)
	end
	local deadline=os.clock()+24
	while n>0 and os.clock()<deadline do task.wait(.1) end
end)
local lobbyAt,stateAt=0,0
while true do
	local dt=math.min(task.wait(.09),.2)
	local now=os.clock()
	if dedicated and handshake and not next(sessions) then
		local ready={}
		for _,p in handshake.players do
			if p.Parent==Players and p:GetAttribute("ProfileReady") and A.root(p) then table.insert(ready,p) end
		end
		if #ready==#handshake.ids or (now>=handshake.deadline and #ready>0) then
			if start(ready,handshake.mode) then handshake=nil end
		end
	end
	for run in sessions do Elevator.tick(run,dt) end
	if not dedicated then lobby.tick() end
	local lobbyPulse=now>=lobbyAt
	if lobbyPulse then
		lobbyAt=now+1
		if not dedicated then
			for _,p in Players:GetPlayers() do if free(p) then remote:FireClient(p,"state",lobby.state(p)) end end
		end
	end
	if now>=stateAt then
		stateAt=now+.25
		for _,p in Players:GetPlayers() do
			local run=session(p)
			if run then remote:FireClient(p,"state",Elevator.state(run,p))
			elseif dedicated then remote:FireClient(p,"state",{view="waiting"}) end
		end
	end
end