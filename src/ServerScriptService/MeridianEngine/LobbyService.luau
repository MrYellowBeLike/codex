local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local TeleportService=game:GetService("TeleportService")
local HttpService=game:GetService("HttpService")
local A=require(script.Parent.Architecture)
local D=require(script.Parent.DifficultyService)
local Data=require(script.Parent.DataService)
local L={}
local function list(slot)
	local t={} for _,p in slot.members do table.insert(t,p) end
	return t
end
function L.create(blocks,spawn,remote,start,free)
	local self={slots={},membership={},spawn=spawn}
	for i,block in blocks do
		local slot={id=i,block=block,members={},difficulty="Normal",private=false}
		self.slots[i]=slot
		slot.invited={}
		slot.open=false
		slot.untilOpen=0
		slot.monitor=block.model['Cabin monitor'].Glass.Dashboard
		slot.windows={}
		for _,door in {block.model.West,block.model.East} do
			table.insert(slot.windows,{door=door,home=door.CFrame,dx=door.Name=="West" and -4.08 or 4.08})
		end
		local gate=A.part(block.model,"Threshold guard",Vector3.new(8,8,.22),(block.model.West.Position+block.model.East.Position)*.5)
		gate.Transparency=1
		slot.gate=gate
	end
	local function signal(p,m) if p.Parent then remote:FireClient(p,"signal","notice",m) end end
	function self.leave(p)
		local slot=self.membership[p]
		if not slot then return end
		self.membership[p]=nil
		local index=table.find(slot.members,p)
		if index then table.remove(slot.members,index) end
		if slot.host==p then slot.host=slot.members[1] end
		if not slot.host then
			slot.difficulty="Normal" slot.private=false slot.deadline=nil slot.launching=nil slot.ticket=nil slot.invited={}
		end
	end
	function self.join(p,slot,invite)
		if not free(p) or slot.launching or #slot.members>=4 then return end
		if self.membership[p]==slot then return end
		if slot.private and not invite then signal(p,"Нужно приглашение владельца") return end
		self.leave(p)
		if not slot.host then slot.host=p slot.deadline=os.clock()+30 slot.ticket=HttpService:GenerateGUID(false) end
		self.membership[p]=slot
		table.insert(slot.members,p)
		if #slot.members==4 then slot.deadline=math.min(slot.deadline,os.clock()+5) end
	end
	function self.accept(p)
		for _=1,7 do
			if not p.Parent or not free(p) then return end
			local data=p:GetJoinData().LaunchData
			if type(data)=="string" and #data>0 and #data<=200 then
				local ok,value=pcall(function() return HttpService:JSONDecode(data) end)
				if ok and type(value)=="table" and type(value.room)=="number" then
					local slot=self.slots[value.room]
					if slot and slot.host and slot.ticket==value.token and slot.host.UserId==value.owner then
						local friend=false
						pcall(function() friend=p:IsFriendsWithAsync(slot.host.UserId) end)
						if friend and slot.ticket==value.token then slot.invited[p]=true signal(p,"Войдите в лифт 0"..slot.id) end
					end
				end
				return
			end
			task.wait(1)
		end
	end
	function self.action(p,cmd,value)
		if not free(p) then return end
		local slot=self.membership[p]
		if cmd=="leave" and slot and not slot.launching then
			slot.untilOpen=os.clock()+5
			signal(p,"Двери открываются. Выйдите в холл")
		elseif cmd=="cosmetic" and typeof(value)=="string" then
			signal(p,Data.buy(p,value) and "Скин открыт" or "Недостаточно жетонов или профиль недоступен")
		elseif slot and slot.host==p and not slot.launching then
			if cmd=="invite" then
				remote:FireClient(p,"invite",HttpService:JSONEncode({room=slot.id,owner=p.UserId,token=slot.ticket}))
			elseif cmd=="difficulty" and typeof(value)=="string" and D.Modes[value] then slot.difficulty=value
			elseif cmd=="privacy" then slot.private=not slot.private end
		end
	end
	local function launch(slot)
		if slot.launching or #slot.members==0 then return end
		local group=list(slot)
		local mode=slot.difficulty
		slot.launching=true slot.deadline=nil
		if RunService:IsStudio() then
			local ok=start(group,mode,slot.id)
			if ok then for _,p in group do self.leave(p) end
			else for _,p in group do signal(p,"Лифт занят другим забегом") end end
			slot.launching=nil
			return
		end
		local options=Instance.new("TeleportOptions")
		options.ShouldReserveServer=true
		local ids={} for _,p in group do table.insert(ids,p.UserId) end
		options:SetTeleportData({stage="MeridianRun",mode=mode,ids=ids,nonce=slot.ticket})
		local ok=pcall(function() TeleportService:TeleportAsync(game.PlaceId,group,options) end)
		if not ok then
			slot.launching=nil
			for _,p in group do signal(p,"Пересадка не удалась. Попробуйте снова") end
		else
			task.delay(18,function()
				if slot.launching then
					slot.launching=nil
					for _,p in slot.members do signal(p,"Попробуйте запустить лифт снова") end
				end
			end)
		end
	end
	TeleportService.TeleportInitFailed:Connect(function(player,_result,_message,place)
		local slot=self.membership[player]
		if slot and slot.launching and place==game.PlaceId then
			slot.launching=nil
			signal(player,"Roblox не удалось перенести игрока")
		end
	end)
	local TweenService=game:GetService("TweenService")
	local function doors(slot,open,now)
		if open~=slot.open then
			slot.open=open
			local duration=.74
			slot.settled=now+duration
			for _,leaf in slot.windows do
				if leaf.motion then leaf.motion:Cancel() end
				leaf.door.CanCollide=false
				leaf.door.CanQuery=false
				local goal=leaf.home+Vector3.new(open and leaf.dx or 0,0,0)
				leaf.motion=TweenService:Create(leaf.door,TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{CFrame=goal})
				leaf.motion:Play()
			end
		end
		slot.gate.CanCollide=not open or now<(slot.settled or 0)-.26 and slot.gate.CanCollide
	end
	function self.tick()
		local now=os.clock()
		for _,slot in self.slots do
			local x=slot.block.x
			local occupied,approach=false,false
			if not slot.launching then
				for _,p in Players:GetPlayers() do
					if not free(p) then continue end
					local root=A.root(p)
					local hum=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
					if not root or not hum or hum.Health<=0 then
						if self.membership[p]==slot then self.leave(p) end
						continue
					end
					local pos=root.Position
					local dx=math.abs(pos.X-x)
					local z=pos.Z-slot.gate.Position.Z
					local y=pos.Y-slot.gate.Position.Y+4.1
					local member=self.membership[p]==slot
					if member and (z>1 or dx>6.4 or z< -11 or y>10) then
						self.leave(p)
						member=false
					end
					if dx>6 or y>10 or y<0 then continue end
					local allowed=member or (#slot.members<4 and (not slot.private or slot.invited[p]))
					if dx<5.2 and math.abs(z)<2.15 then occupied=true end
					if z>=0 and z<=5.2 and dx<4.8 and allowed then approach=true end
					if z< -1.15 and z> -11 then
						if not member then
							if allowed and p:GetAttribute("ProfileReady") and (not slot.deadline or now<slot.deadline) then
								self.join(p,slot,slot.invited[p])
							else
								p.Character:PivotTo(CFrame.new(x,pos.Y,slot.gate.Position.Z+6.14))
							end
						elseif z> -3.4 and root.AssemblyLinearVelocity.Z>1 then
							slot.untilOpen=now+2.2
						end
					end
				end
			end
			local count=#slot.members
			if count>0 and not slot.deadline and not slot.launching then slot.deadline=now+30 end
			local left=slot.deadline and math.max(0,math.ceil(slot.deadline-now))
			local open=occupied or (left~=0 and not slot.launching and (approach or now<slot.untilOpen))
			doors(slot,open,now)
			local caption=slot.launching and "ОТПРАВЛЕНИЕ" or left and (left.." СЕК") or "СВОБОДНО"
			local status=string.format("%d / 4    ·    %s",count,caption)
			if status~=slot.block.display.Text then slot.block.display.Text=status end
			if status~=slot.lastDisplay then
				slot.lastDisplay=status
				local ui=slot.monitor
				ui.Count.Text=count.." / 4"
				ui.Time.Text=slot.launching and "00:00" or left and string.format("00:%02d",left) or "--:--"
				ui.Heading.Text=slot.launching and "В ПУТИ" or "ДО СТАРТА"
				ui.Time.TextColor3=left and left<=5 and A.teal or A.ivory
				ui.Fill.Size=UDim2.fromOffset(315*(left or 0)/30,9)
				for k=1,4 do ui["Slot"..k].BackgroundColor3=k<=count and A.teal or Color3.fromRGB(58,67,61) end
			end
			if left==0 and not open and now>=(slot.settled or 0) then task.spawn(launch,slot) end
		end
	end
	function self.state(p)
		local rooms={}
		for i,slot in self.slots do
			local members={}
			for _,member in slot.members do table.insert(members,member.DisplayName) end
			rooms[i]={count=#members,people=members,mode=slot.difficulty,private=slot.private,
				host=slot.host==p,countdown=slot.deadline and math.max(0,math.ceil(slot.deadline-os.clock())),
				launching=slot.launching==true}
		end
		return {view="lobby",room=self.membership[p] and self.membership[p].id,rooms=rooms,profile=Data.profile(p)}
	end
	return self
end
return L