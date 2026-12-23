local A=require(script.Parent.Architecture)
local D=require(script.Parent.DataService)
local Difficulty=require(script.Parent.DifficultyService)
local F=require(script.Parent.FloorGenerator)
local H=require(script.Parent.HealthService)
local I=require(script.Parent.InventoryService)
local L=require(script.Parent.LootService)
local M=require(script.Parent.MonsterService)
local O=require(script.Parent.ObjectiveService)
local Q=require(script.Parent.AnomalyService)
local S=require(script.Parent.ShopService)
local E={}
local V=Vector3.new
local function resetFloor(run)
	for _,s in run.members do H.leaveHide(s) end
	if run.level then run.level.model:Destroy() end
	run.hides={} run.traps={} run.monsters={} run.rule=nil run.ruleFired=false
	run.lure=nil run.darkUntil=0 run.object=nil run.displays={} run.stock=nil
	run.follow=nil run.anomalyDecoy=nil run.counter=nil run.damageCue=nil
end
local furnish=require(script.Parent.Suite)
local function decorHide(run)
	for i,room in run.level.rooms do
		if i>1 then furnish(run,room,i) end
	end
end
local function notify(run,p,kind,message)
	if p then
		if p.Parent then run.remote:FireClient(p,"signal",kind,message or "") end
	else
		for member in run.members do
			if member.Parent then run.remote:FireClient(member,"signal",kind,message or "") end
		end
	end
end
local function placePlayers(run)
	local i=0
	for p,s in run.members do
		if s.root and s.root.Parent and p.Character and s.status~="out" then
			i+=1
			s.root.Anchored=s.status=="down"
			p.Character:PivotTo(CFrame.new(run.level.cab.center+V((i-2.5)*1.95,3.1,1.08)))
			s.root.AssemblyLinearVelocity=V(0,0,0)
		end
	end
end
local function board(run)
	local alive=0
	for _,s in run.members do
		if s.status~="out" then
			if not run.inCab(s) or s.status=="down" then return false end
			alive+=1
		end
	end
	return alive>0
end
function E.finish(run,ending)
	if run.phase=="results" then return end
	run.phase="results"
	local cleared=run.cleared
	for p,s in run.members do
		H.leaveHide(s)
		s.inv.lit=false
		local flash=s.root and s.root:FindFirstChild("SharedFlash") if flash then flash.Enabled=false end
		if s.revive then s.revive:Destroy() s.revive=nil end
		if s.root and s.root.Parent then s.root.Anchored=true end
		D.finish(p,cleared,ending)
		run.remote:FireClient(p,"result",{ending=ending,floors=cleared,difficulty=run.mode})
	end
	task.delay(50,function() if run.phase=="results" and not run.closed then run.returnAll() end end)
end
local function event(run)
	local level=run.level
	local eventType=run.rng:NextInteger(1,8)
	if eventType==1 then
		run.darkUntil=os.clock()+4 run.signal(nil,"notice","Лампы теряют питание")
	elseif eventType==2 then
		local c=level.points[1]+V(6,0,7)
		local p=A.part(level.model,"False exit",V(2.8,5.7,.3),c+V(0,2.85,0),A.red,Enum.Material.Metal,false)
		A.prompt(p,"Открыть","АВАРИЙНЫЙ ВЫХОД",.25,function(player,q)
			local s=run.active(player,"floor")
			if not s then return end
			q.Enabled=false p.Transparency=1
			run.signal(player,"shock","За дверью оказалась стена")
		end)
	elseif eventType==3 then
		local pieces={}
		for _,room in level.rooms do
			local mask=room:FindFirstChild("Mannequin head") or room:FindFirstChild("Dark reflection")
			if mask then table.insert(pieces,mask) end
		end
		if #pieces>0 then
			for i,p in pieces do A.slide(p,p.CFrame+V(.34,0,i%2==0 and 1.8 or -1.8),.9) end
			run.signal(nil,"cue","Watcher")
		else run.signal(nil,"cue","Listener") end
	elseif eventType==4 then
		local c=level.points[#level.points]+V(5,0,8)
		local slab=A.part(level.model,"Moving partition",V(.72,7.6,4.6),c+V(0,3.8,0),A.wood,Enum.Material.Concrete,false)
		A.slide(slab,slab.CFrame+V(0,0,3.5),4)
		run.signal(nil,"notice","Перегородка сдвинулась")
	elseif eventType==5 then
		run.signal(nil,"voice","«Оставьте лифт открытым. Я почти дошёл».")
	elseif eventType==6 then
		if #level.mirrors>0 then
			local glass=level.mirrors[1]
			local apparition=A.part(level.model,"Glass apparition",V(.16,3.4,.85),glass.Position+V(0,-.8,1.75),A.ink,Enum.Material.Glass,false)
			task.delay(3,function() if apparition.Parent then apparition:Destroy() end end)
		else run.darkUntil=os.clock()+2.1 end
	elseif eventType==7 then
		run.secretNext=not run.visitedSecret and run.floor>=4
		if run.secretNext then run.signal(nil,"notice","В памяти лифта найден скрытый этаж") end
	else
		local c=level.points[1]+V(6,0,8)
		local decoy=A.part(level.model,"Sliding door",V(.29,6,3),c+V(0,3,0),A.wood,Enum.Material.Metal,false)
		A.slide(decoy,decoy.CFrame+V(0,0,-4),2)
	end
end
local function repair(run,depart)
	run.phase="repair" run.repaired=true
	run.level.cab.doors(false)
	run.signal(nil,"shock","Лифт застрял. Проверьте два щитка")
	local done=0
	for side=-1,1,2 do
		local part=A.part(run.level.model,"Service breaker",V(.3,.9,.85),run.level.cab.center+V(side*5.87,3.1,-1.7),A.red,Enum.Material.Neon,false)
		A.prompt(part,"Восстановить","Щиток лифта",1.15,function(p,q)
			local s=run.active(p,"repair")
			if not s then return end
			q.Enabled=false done+=1 part.Color=A.teal
			if done==2 then depart(true) end
		end)
	end
end
function E.load(run,shop)
	resetFloor(run)
	run.phase=shop and "shop" or "floor"
	if not shop then run.floor+=1 end
	run.repaired=false
	run.difficulty=Difficulty.stats(run.mode,run.floor)
	local index=1
	if not shop then
		if run.secretNext or (not run.visitedSecret and run.floor==run.secretAt) then
			index=15 run.visitedSecret=true run.secretNext=false
		else
			if #run.deck==0 then run.deck=F.deck(run.rng) end
			index=table.remove(run.deck,1)
		end
	end
	local level=F.build(run.parent,V(run.lane*1100,0,480),run.floor,index,run.difficulty,run.rng,shop)
	run.level=level
	placePlayers(run)
	if shop then S.build(run,level)
	else
		run.storage={}
		decorHide(run)
		O.setup(run)
		L.place(run,level)
		Q.apply(run)
		local enemyPoint=level.points[#level.points]
		task.delay(9,function()
			if run.level~=level or run.phase~="floor" then return end
			local enemy=level.enemy
			if run.floor%10==3 then enemy="The Runner"
			elseif run.floor%10==6 then enemy="The Warden"
			elseif run.floor>1 and run.floor%5==2 then enemy="Bell Porter"
			elseif run.floor>1 and run.floor%5==4 then enemy="The Veil" end
			M.spawn(run,enemy,enemyPoint)
			if run.difficulty.task>=1 and run.floor>=5 then
				task.delay(20,function()
					if run.level==level and run.phase=="floor" then M.spawn(run,"Janitor",level.points[math.max(1,#level.points-2)]) end
				end)
			end
		end)
		if run.floor>=2 then
			task.delay(run.rng:NextNumber(13,25),function() if run.level==level and run.phase=="floor" then event(run) end end)
		end
	end
	local function depart(fromRepair)
		if run.phase=="transit" or run.phase=="results" then return end
		if not shop and run.floor>1 and not run.repaired and not fromRepair and run.rng:NextNumber()<.15 then
			repair(run,depart) return
		end
		run.phase="transit"
		level.cab.travel((not shop and Difficulty.shop(run.mode,run.floor)) and run.floor or run.floor+1)
		level.cab.doors(false)
		run.signal(nil,"door","Лифт отправляется")
		task.delay(1.65,function()
			if run.closed or run.phase~="transit" then return end
			if not shop then
				run.cleared=run.floor
				for p,s in run.members do if s.status~="out" then s.inv.coins+=6 D.checkpoint(p,run.floor) end end
				if run.floor>=run.difficulty.limit then
					E.finish(run,run.secret and "Память освобождена" or "Выход на рассвете") return
				end
			end
			E.load(run,not shop and Difficulty.shop(run.mode,run.floor))
		end)
	end
	A.prompt(level.cab.panel,"Отправиться","Пульт лифта",.45,function(p)
		local s=run.active(p,shop and "shop" or "floor")
		if not s then return end
		if not shop and not run.object.done then run.signal(p,"notice","Сначала выполните задание") return end
		if not board(run) then run.signal(p,"notice","Все выжившие должны собраться в кабине") return end
		depart(false)
	end,6.2)
	run.signal(nil,"door",level.name)
end
function E.create(parent,remote,players,mode,onReturn,lane)
	local rng=Random.new()
	local run={lane=lane or 0,floor=0,cleared=0,mode=mode,phase="starting",members={},parent=parent,remote=remote,rng=rng,deck=F.deck(rng),secretAt=rng:NextInteger(7,12)}
	run.signal=function(p,k,m) notify(run,p,k,m) end
	run.inCab=function(s)
		if not (run.level and s.root) then return false end
		local delta=s.root.Position-run.level.cab.center
		return math.abs(delta.X)<6.13 and math.abs(delta.Z)<4.65 and delta.Y<8 and delta.Y>0
	end
	run.active=function(p,phase)
		local s=run.members[p]
		if run.phase==phase and s and s.status=="ok" and not s.hide then return s end
	end
	run.drop=function(s) O.drop(run,s) end
	run.returnAll=function() onReturn(run) end
	for _,p in players do
		local s={player=p,inv=I.new()}
		if H.setup(run,s) then run.members[p]=s end
	end
	if not next(run.members) then return nil end
	E.load(run,false)
	return run
end
function E.playerLeft(run,p)
	local s=run.members[p]
	if not s then return end
	H.leaveHide(s) O.drop(run,s)
	if s.revive then s.revive:Destroy() end
	run.members[p]=nil
end
function E.action(run,p,command,value)
	local s=run.members[p]
	if not s then return end
	if command=="return" and run.phase=="results" then run.returnAll() return end
	if s.status~="ok" then return end
	if command=="unhide" then H.leaveHide(s,true) return end
	if command=="look" and typeof(value)=="Vector3" and value.Magnitude>.98 and value.Magnitude<1.02 then s.look=value return end
	if s.hide or (run.phase~="floor" and run.phase~="shop") then return end
	local inv=s.inv
	if command=="sprint" then s.sprint=value==true and s.stamina>5
	elseif command=="flash" then inv.lit=not inv.lit and inv.charge>0
	elseif command=="buy" and typeof(value)=="string" then S.buy(run,p,value)
	elseif command=="skin" and typeof(value)=="string" then
		if value=="default" or D.profile(p).skins[value] then inv.skin=value end
	elseif command=="use" and typeof(value)=="string" and inv.items[value] then
		if value=="battery" and inv.charge<99 and I.take(inv,value) then inv.charge=math.min(100,inv.charge+48)
		elseif value=="med" and s.hp<100 and I.take(inv,value) then s.hp=math.min(100,s.hp+45) s.hum.Health=s.hp
		elseif run.phase=="floor" and value=="smoke" and I.take(inv,value) then
			s.smoke=os.clock()+8 run.signal(p,"notice","След потерян на 8 секунд")
			local cloud=A.dust(run.level.model,s.root.Position,A.ivory,true)
			task.delay(5,function() if cloud.Parent then cloud.Dust.Enabled=false end end)
			task.delay(9,function() if cloud.Parent then cloud:Destroy() end end)
		elseif run.phase=="floor" and (value=="flare" or value=="chime") and I.take(inv,value) then
			run.lure={pos=s.root.Position,kind=value,expires=os.clock()+10}
			local mark=A.part(run.level.model,"Decoy",V(.38,.38,.38),s.root.Position+V(0,-2.36,0),value=="flare" and A.red or A.teal,Enum.Material.Neon,false)
			task.delay(10,function() if mark.Parent then mark:Destroy() end end)
		elseif run.phase=="floor" and value=="stun" and I.take(inv,value) then
			for _,m in run.monsters do if (m.pos-s.root.Position).Magnitude<=15 then m.stunned=os.clock()+3 end end
			run.signal(p,"cue","Shadow")
		elseif value=="sensor" and I.take(inv,value) then
			local distance=math.huge
			for _,m in run.monsters do distance=math.min(distance,(m.pos-s.root.Position).Magnitude) end
			run.signal(p,"notice",distance<math.huge and ("Ближайшая угроза · "..math.floor(distance).." м") or "Ближайшие комнаты пусты")
		elseif value=="analyzer" and I.take(inv,value) then run.signal(p,"notice",run.rule and run.rule[3] or "Правило не обнаружено") end
	end
end
function E.tick(run,dt)
	if run.closed or run.phase=="results" then return end
	if not next(run.members) then run.returnAll() return end
	local living=0
	for _,s in run.members do
		H.step(run,s,dt)
		if s.status=="ok" then living+=1 end
		if s.root and s.root.Parent then
			local light=s.root:FindFirstChild("SharedFlash")
			if not light then
				light=Instance.new("SpotLight") light.Name="SharedFlash" light.Angle=52 light.Face=Enum.NormalId.Front
				light.Brightness=1.35 light.Shadows=false light.Parent=s.root
			end
			light.Enabled=s.inv.lit light.Range=s.inv.light=="pro" and 36 or 26
			light.Color=s.inv.skin=="amber" and A.brass or s.inv.skin=="ice" and A.teal or Color3.fromRGB(247,237,204)
		end
	end
	if living==0 then E.finish(run,"Лифт ушёл без вас") return end
	if run.phase=="floor" then
		if run.object.tick then run.object.tick() end
		L.step(run) Q.step(run) M.step(run,dt)
	end
	local o=run.object
	local message=run.level.name.."  /  "..run.mode.."\n"
	if run.phase=="repair" then message..="Восстановите щитки"
	elseif run.phase=="transit" then message..="В пути"
	elseif o then message..=o.done and "Вернитесь в лифт" or o.text.."  "..o.progress.."/"..o.goal
	else message..="Ночная лавка" end
	if run.rule then message..="\n"..run.rule[2] end
	local screen=run.level.cab.screen
	if screen.Text~=message then screen.Text=message end
	local dark=run.darkUntil>os.clock()
	if not dark and run.phase=="floor" and os.clock()>(run.flickerAt or 0) then
		run.flickerAt=os.clock()+run.rng:NextNumber(5,14)
		local light=run.level.lights[run.rng:NextInteger(1,#run.level.lights)]
		local original=light.Brightness
		light.Brightness=original*.23
		task.delay(.17,function() if light.Parent then light.Brightness=original end end)
	end
	if run.appliedDark~=dark or run.litLevel~=run.level then
		for _,light in run.level.lights do light.Enabled=not dark end
		run.appliedDark=dark run.litLevel=run.level
	end
end
function E.state(run,p)
	local s=run.members[p]
	local party={}
	local fear=0
	for _,member in run.members do
		table.insert(party,{id=member.player.UserId,name=member.player.DisplayName,hp=member.hp,state=member.status})
	end
	if s.root and s.root.Parent then
		for _,m in run.monsters do
			fear=math.max(fear,1-math.clamp((m.pos-s.root.Position).Magnitude/33,0,1))
		end
	end
	if s.hide then fear=math.max(fear,.32+(os.clock()-s.hideAt)/22) end
	local o=run.object
	return {view=run.phase,mode=run.mode,floor=run.floor,title=run.level.name,hp=s.hp,
		stamina=math.floor(s.stamina),charge=math.floor(s.inv.charge),coins=s.inv.coins,items=s.inv.items,
		carried=s.inv.carried,slots=s.inv.slots,lit=s.inv.lit,beam=s.inv.light,skin=s.inv.skin,
		status=s.status,eye=s.hide and s.hide.eye,bed=s.hide and s.hide.bed,hidden=s.hide~=nil,party=party,fear=math.floor(fear*10)/10,goods=run.stock,
		dark=run.darkUntil>os.clock(),rule=run.rule and run.rule[2],
		object=run.phase=="repair" and "Восстановите оба щитка" or run.phase=="transit" and "Лифт в пути" or o and (o.done and "Соберите команду в лифте" or o.text.."   "..o.progress.."/"..o.goal) or "Пополните припасы и вернитесь к лифту"}
end
return E