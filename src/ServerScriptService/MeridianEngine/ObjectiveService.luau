local A=require(script.Parent.Architecture)
local O={}
local V=Vector3.new
local C={
	{"key","Найдите ключи и сложите их в тележку","Ключ","Подобрать"},
	{"fuse","Установите предохранители в лифте","Предохранитель","Подобрать"},
	{"sequence","Запустите пульты в порядке по подсказке","Пульт","Нажать"},
	{"gear","Найдите детали лифта и сложите их в тележку","Шестерня","Подобрать"},
	{"generator","Запустите генераторы","Генератор","Запустить"},
	{"code","Найдите код и введите его на пульте в лифте","Табличка с кодом","Читать"},
	{"radio","Восстановите цепь ретрансляторов","Ретранслятор","Настроить"},
	{"blackout","Переживите отключение света","Аварийный свет","Включить"},
}
local colors={A.brass,A.teal,Color3.fromRGB(177,130,204),A.ivory}
local words={"ЯНТАРЬ","МЯТА","СИРЕНЬ","БЕЛЫЙ"}
local Storage=require(script.Parent.Storage)
function O.drop(run,s)
	if run.phase=="floor" and run.object and run.object.collect then
		for _,slot in run.storage do
			if s.inv.carried<=0 then break end
			if slot.quest and not slot.item then
				Storage.fill(run,slot,run.object.kind,1,true)
				s.inv.carried-=1
			end
		end
	end
	s.inv.carried=0
end
local function shoppingCart(level)
	local base=level.cab.center+V(-4.4,.32,-2.62)
	local model=Instance.new("Model")
	model.Name="Shared cart"
	local chrome=Color3.fromRGB(145,151,149)
	local function piece(name,size,at,col)
		return A.part(model,name,size,base+at,col or chrome,Enum.Material.Metal,false)
	end
	local function rod(a,b,d,col)
		local part=piece("Wire",V((a-b).Magnitude,d,d),(a+b)/2,col)
		part.Shape=Enum.PartType.Cylinder
		part.CFrame=CFrame.lookAt(part.Position,base+b)*CFrame.Angles(0,math.pi/2,0)
		return part
	end
	local cart=piece("Team service cart",V(2,.075,2.7),V(0,1.28,0),chrome)
	cart.Material=Enum.Material.DiamondPlate
	model.PrimaryPart=cart
	local wheels={}
	for _,side in {-1,1} do
		local x=side*.92
		rod(V(x,.52,-1.23),V(x,.52,1.27),.105)
		rod(V(x,.52,1),V(x,3.05,1.65),.11)
		rod(V(x,.52,-.96),V(x,1.28,.72),.093)
		for _,z in {-1.04,1.04} do
			local center=V(x,.24,z)
			local tire=piece("Caster",V(.16,.48,.48),center,A.ink)
			tire.Shape=Enum.PartType.Cylinder
			piece("Fork",V(.12,.33,.13),center+V(0,.22,0))
			local hub=piece("Hub",V(.186,.3,.3),center)
			hub.Shape=Enum.PartType.Cylinder
			local spoke=piece("Axle mark",V(.2,.07,.29),center,A.coal)
			table.insert(wheels,{spoke=spoke,tire=tire,hub=hub})
		end
		for i=0,12 do
			local z=(i-6)*.22
			rod(V(side,1.3,z),V(side*1.14,2.75,z*1.1),.033)
		end
		for i=0,9 do
			local u=(i-4.5)/4.5
			rod(V(u,1.3,side*1.32),V(u*1.14,2.75,side*1.452),.033)
		end
		for i=0,4 do
			local h=1.3+i*.3625
			local w=1+i*.035
			local z=1.32+i*.033
			local d=i==4 and .082 or .042
			rod(V(w*side,h,-z),V(w*side,h,z),d)
			rod(V(-w,h,z*side),V(w,h,z*side),d)
		end
	end
	local handle=piece("Cart handle",V(2.26,.19,.19),V(0,3.05,1.65),Color3.fromRGB(86,39,32))
	handle.Shape=Enum.PartType.Cylinder
	model.Parent=level.model
	local function roll(distance)
		for _,w in wheels do
			local rotation=CFrame.Angles(-distance/.24,0,0)
			for _,p in {w.tire,w.hub,w.spoke} do p.CFrame*=rotation end
		end
	end
	local function loadCargo(index,kind)
		local cf=cart.CFrame*CFrame.new(index%2==1 and -.43 or .43,.29,math.floor((index-1)/2)*.74-.72)
		local item=A.part(model,"Cargo "..index,V(.69,.46,.46),cf,kind=="fuse" and A.ivory or A.brass,Enum.Material.Metal,false)
		item.Shape=Enum.PartType.Cylinder
		local cargo={item}
		for _,sign in {-1,1} do
			local cap=A.part(model,"Ferrule",V(.12,.5,.5),cf*CFrame.new(.31*sign,0,0),A.coal,Enum.Material.Metal,false)
			cap.Shape=Enum.PartType.Cylinder
			table.insert(cargo,cap)
		end
		return cargo
	end
	return model,cart,handle,roll,loadCargo
end
local function drive(run,trolley,cart,roll,getDriver,release)
	local size=V(2.36,2.88,3.19)
	local offset=CFrame.new(0,.35,.13)
	local bumper=A.part(trolley,"Basket collision",size,cart.CFrame*offset,A.coal)
	bumper.Transparency=1
	local ray=RaycastParams.new()
	ray.RespectCanCollide=true
	ray.FilterDescendantsInstances={trolley}
	local overlap=OverlapParams.new()
	overlap.RespectCanCollide=true
	overlap.FilterDescendantsInstances={trolley}
	overlap.MaxParts=1
	local velocity=Vector3.zero
	local function clear(cf)
		return #workspace:GetPartBoundsInBox(cf*offset,size,overlap)==0
	end
	local function move(dt)
		local s=getDriver()
		if not s or run.phase~="floor" then
			velocity=Vector3.zero
			cart:SetAttribute("Rolling",false)
			return
		end
		local root=s.root
		if s.status~="ok" or s.hide or not root.Parent or not run.members[s.player] or (root.Position-cart.Position).Magnitude>7 then
			release()
			return
		end
		local facing=root.CFrame.LookVector*V(1,0,1)
		if facing.Magnitude<.1 then return end
		facing=facing.Unit
		local toCart=(cart.Position-root.Position)*V(1,0,1)
		if toCart:Dot(facing)<.4 then release() return end
		local delta=facing*3.65-toCart
		local wanted=delta.Magnitude>.065 and delta.Unit*math.min(19,delta.Magnitude*13) or Vector3.zero
		velocity=velocity:Lerp(wanted,1-math.exp(-dt*17))
		local start=cart.CFrame
		local turn=start:Lerp(CFrame.lookAt(start.Position,start.Position+facing),1-math.exp(-dt*6))
		if not clear(turn) then turn=start end
		local step=velocity*dt
		if step.Magnitude>.001 then
			local hit=workspace:Blockcast(turn*offset,size,step,ray)
			if hit then
				local normal=hit.Normal
				velocity-=normal*velocity:Dot(normal)
				step=velocity*dt
				if step.Magnitude>.001 and workspace:Blockcast(turn*offset,size,step,ray) then step=Vector3.zero end
			end
		end
		local goal=turn+step
		if not clear(goal) then goal=start velocity=Vector3.zero end
		local moved=(goal.Position-start.Position)
		if moved.Magnitude>.001 or goal.LookVector:Dot(start.LookVector)<.99999 then
			trolley:PivotTo(goal)
			roll(moved:Dot(goal.LookVector))
		end
		local rolling=moved.Magnitude>.018
		if rolling~=cart:GetAttribute("Rolling") then cart:SetAttribute("Rolling",rolling) end
	end
	local connection
	connection=game:GetService("RunService").Heartbeat:Connect(function(dt)
		if not trolley.Parent or run.closed then connection:Disconnect() return end
		if getDriver() or cart:GetAttribute("Rolling") then move(math.min(dt,.045)) end
	end)
	cart:AddTag("RollingBasket")
end
function O.setup(run)
	local level=run.level
	local id=run.floor==1 and 2 or run.rng:NextInteger(1,#C)
	if level.kind=="blackout" then id=8 end
	if run.floor>1 and id==run.lastObjective and level.kind~="blackout" then id=id%#C+1 end
	run.lastObjective=id
	local cfg=C[id]
	local kind=cfg[1]
	local o={kind=kind,label=cfg[3],text=cfg[2],goal=2+run.difficulty.task,progress=0,done=false}
	run.object=o
	local start=run.rng:NextInteger(1,#level.points)
	local function spot(i) return level.points[(start+i-2)%#level.points+1]+V(1,.55,-1) end
	local function finish(i)
		local state=level.rooms[(start+i-2)%#level.points+2]:GetAttribute("Condition")
		return (state=="Ruined" or state=="Dark") and Enum.Material.Metal or Enum.Material.Neon
	end
	local function advance(p,amount)
		if o.done then return end
		o.progress=math.min(o.goal,o.progress+amount)
		if o.progress>=o.goal then
			o.done=true
			run.signal(nil,"success","Возвращайтесь в лифт")
		else run.signal(p,"success","Задание "..o.progress.."/"..o.goal) end
	end
	if id==1 or id==2 or id==4 then
		o.collect=true
		local candidates=table.clone(run.storage)
		for i=1,o.goal do
			local slot=table.remove(candidates,run.rng:NextInteger(1,#candidates))
			slot.quest=true
			Storage.fill(run,slot,kind,1,true)
		end
		local trolley,cart,handle,roll,loadCargo=shoppingCart(level)
		local carrier
		local grip=A.prompt(handle,"Взять за ручку","Тележка команды",.3,function(p,q)
			local s=run.active(p,"floor")
			if not s then return end
			if carrier==s then
				carrier=nil q.ActionText="Взять за ручку"
			elseif not carrier then
				carrier=s q.ActionText="Отпустить"
			else
				run.signal(p,"notice","Тележку уже везёт товарищ")
			end
		end,6)
		grip.ObjectText="Ручка тележки"
		grip.KeyboardKeyCode=Enum.KeyCode.T
		grip.GamepadKeyCode=Enum.KeyCode.ButtonR2
		drive(run,trolley,cart,roll,function() return carrier end,function()
			carrier=nil
			grip.ActionText="Взять за ручку"
		end)
		if kind=="fuse" then
			require(script.Parent.FuseBoard)(run,o,advance,cart,loadCargo)
			return
		end
		A.prompt(cart,"Разгрузить","Тележка команды",.25,function(p)
			local s=run.active(p,"floor")
			if not s or s.inv.carried==0 then return end
			local n=s.inv.carried
			for i=1,n do loadCargo(o.progress+i,kind) end
			s.inv.carried=0 advance(p,n)
		end)
	elseif id==3 then
		o.goal=3+math.min(1,run.difficulty.task)
		local order={1,2,3,4}
		for i=4,2,-1 do local j=run.rng:NextInteger(1,i) order[i],order[j]=order[j],order[i] end
		local wordsInOrder={}
		for i=1,o.goal do wordsInOrder[i]=words[order[i]] end
		local c=level.cab.center
		A.sign(level.model,"Circuit map",table.concat(wordsInOrder,"   >   "),V(11,1.3,.12),c+V(0,5.9,4.61),A.ivory)
		for i=1,4 do
			local panel=A.part(level.model,words[i],V(1.05,1.4,.65),spot(i)+V(0,.52,0),colors[i],finish(i),false)
			A.prompt(panel,"Нажать",words[i],0,function(p)
				if not run.active(p,"floor") or o.done then return end
				if order[o.progress+1]==i then advance(p,1) else o.progress=0 run.signal(p,"hurt","Последовательность сброшена") end
			end)
		end
	elseif id==6 then
		o.goal=4 o.input="" o.code=""
		for _=1,4 do o.code..=tostring(run.rng:NextInteger(1,4)) end
		local surface=run.storage[1].model.Top
		local c=surface.Position+V(-.49,.14,.12)
		A.sign(level.model,"Access digits","ДОСТУП   "..o.code,V(1.95,.49,.06),CFrame.new(surface.Position+V(0,.35,-.61))*CFrame.Angles(0,math.pi,0),A.teal)
		local read=A.part(level.model,"Code folio",V(.7,.12,.8),c,A.ivory,nil,false)
		A.prompt(read,"Читать","Код доступа",0,function(p) if run.active(p,"floor") then run.signal(p,"notice","Код доступа  "..o.code) end end)
		for i=1,4 do
			local btn=A.part(level.model,"Digit "..i,V(.57,.53,.2),level.cab.center+V((i-2.5)*1.6,4.2,4.58),colors[i],Enum.Material.Neon,false)
			A.prompt(btn,"Нажать "..i,"Кодовый пульт",0,function(p)
				if not run.active(p,"floor") or o.done then return end
				o.input..=i
				if o.code:sub(1,#o.input)==o.input then advance(p,1)
				else o.input="" o.progress=0 run.signal(p,"hurt","Неверный код") end
			end,5)
		end
	elseif id==8 then
		o.goal=22+run.difficulty.task*4
		local breaker=A.part(level.model,"Emergency panel",V(.85,1.45,.64),spot(1)+V(0,.55,0),A.red,finish(1),false)
		A.prompt(breaker,"Обесточить","Аварийный рубильник",1,function(p,q)
			if not run.active(p,"floor") or o.started then return end
			o.started=os.clock() run.darkUntil=o.started+o.goal
			q.Enabled=false run.signal(nil,"shock","Аварийное питание отключено")
		end)
		o.tick=function()
			if o.started and not o.done then
				local n=math.min(o.goal,math.floor(os.clock()-o.started))
				if n>=o.goal then advance(nil,o.goal) else o.progress=n end
			end
		end
	else
		for i=1,o.goal do
			local at=spot(i)+V(0,.4,0)
			local machine=A.part(level.model,cfg[3],V(1.5,1.7,1.16),at,A.coal,Enum.Material.Metal)
			local status=A.part(level.model,"Status lamp",V(.91,.18,.12),at+V(0,.51,-.61),A.red,finish(i),false)
			A.prompt(machine,cfg[4],cfg[3],id==5 and 1.65 or 1.2,function(p,q)
				if not run.active(p,"floor") or o.done then return end
				q.Enabled=false status.Color=A.teal advance(p,1)
			end)
		end
	end
end
return O