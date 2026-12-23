local A=require(script.Parent.Architecture)
local I=require(script.Parent.InventoryService)
local M=require(script.Parent.MonsterService)
local V=Vector3.new
local C=CFrame.new
local R=CFrame.Angles
local Storage={}
local labels={coins="Монеты",battery="Батарея",med="Аптечка",key="Ключ",gear="Шестерня",fuse="Предохранитель",chime="Приманка",stun="Импульсник"}
local function shape(parent,kind,cf)
	local model=Instance.new("Model")
	model.Name=labels[kind]
	local function part(size,pose,color,round)
		local p=A.part(model,kind,size,cf*pose,color,Enum.Material.Metal,false)
		if round then p.Shape=Enum.PartType.Cylinder end
		return p
	end
	local flat=R(0,0,math.pi/2)
	local gold=A.brass
	local dark=A.coal
	local main
	if kind=="coins" then
		for i=0,3 do
			main=part(V(.064,.5,.5),C(0,.034+i*.068,0)*flat,gold,true)
		end
		part(V(.023,.35,.35),C(0,.28,0)*flat,A.ivory,true)
		part(V(.19,.035,.19),C(0,.3,0)*R(0,.73,0),gold)
	elseif kind=="key" then
		main=part(V(.76,.09,.11),C(0,.06,0),gold)
		part(V(.12,.42,.42),C(-.39,.07,0)*flat,gold,true)
		for i=1,2 do part(V(.09,.1,.18),C(i*.15,.06,.12),gold) end
	elseif kind=="gear" then
		main=part(V(.17,.61,.61),C(0,.1,0)*flat,gold,true)
		part(V(.2,.25,.25),C(0,.11,0)*flat,dark,true)
		for i=1,10 do part(V(.14,.14,.15),C(0,.1,0)*R(0,i*math.pi/5,0)*C(0,0,.33),gold) end
	elseif kind=="med" then
		main=part(V(.85,.42,.56),C(0,.22,0),A.ivory)
		part(V(.12,.04,.39),C(0,.444,0),A.red)
		part(V(.4,.04,.12),C(0,.444,0),A.red)
	elseif kind=="chime" then
		main=part(V(.095,.72,.72),C(0,.06,0)*flat,dark,true)
		part(V(.065,.65,.65),C(0,.131,0)*flat,gold,true)
		local bell=part(V(.58,.42,.58),C(0,.185,0),gold)
		bell.Shape=Enum.PartType.Ball
		part(V(.13,.058,.058),C(0,.426,0)*flat,dark,true)
		part(V(.055,.175,.175),C(0,.508,0)*flat,gold,true)
	elseif kind=="stun" then
		main=part(V(.75,.32,.5),C(0,.18,0),dark)
		for j=-1,1 do part(V(.085,.35,.53),C(j*.19,.19,0),A.teal) end
		for _,s in {-1,1} do part(V(.12,.37,.54),C(.38*s,.2,0),gold) end
		part(V(.24,.065,.16),C(0,.39,0),A.ivory)
	else
		local fuse=kind=="fuse"
		main=part(V(.83,.37,.37),C(0,.2,0),fuse and A.ivory or dark,true)
		for _,s in {-1,1} do
			part(V(.145,.41,.41),C(s*.37,.21,0),gold,true)
		end
		if fuse then
			part(V(.41,.042,.08),C(0,.39,0),A.red)
		else
			part(V(.12,.19,.19),C(.48,.21,0),A.ivory,true)
			part(V(.125,.384,.384),C(.21,.2,0),kind=="battery" and A.red or A.teal,true)
		end
	end
	model.PrimaryPart=main
	model.Parent=parent
	return model
end
local function animate(slot,open)
	for p,poses in slot.moving do
		A.slide(p,open and poses.open or poses.shut,.45)
	end
end
function Storage.fill(run,slot,kind,amount,quest)
	local model=shape(slot.model,kind,slot.at)
	slot.item=model
	for _,p in model:GetChildren() do
		slot.moving[p]={shut=p.CFrame,open=p.CFrame+slot.offset}
		if slot.open then p.CFrame+=slot.offset end
	end
	local q=A.prompt(model.PrimaryPart,"Взять",labels[kind],.21,function(player,prompt)
		local s=run.active(player,"floor")
		if not s or not slot.open or slot.busy or model~=slot.item then return end
		if quest then
			if s.inv.carried>=2 then run.signal(player,"notice",kind=="fuse" and "Установите предохранители в лифте" or "Донесите груз до тележки") return end
			s.inv.carried+=1
		elseif not I.add(s.inv,kind,amount) then
			run.signal(player,"notice","Инвентарь заполнен") return
		end
		slot.busy=true
		prompt.Enabled=false
		run.remote:FireAllClients("reach",player,model.PrimaryPart.Position)
		run.signal(player,"notice",labels[kind]..(kind=="coins" and " +"..amount or ""))
		for _,part in model:GetChildren() do slot.moving[part]=nil end
		slot.item=nil slot.prompt=nil
		task.delay(.29,function()
			if model.Parent then model:Destroy() end
			slot.busy=false
		end)
	end,6)
	q.Enabled=slot.open and not slot.busy
	slot.prompt=q
end
function Storage.build(run,room,base,style)
	local model=Instance.new("Model")
	model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
	model.Name=style
	model.Parent=room
	local hinged=style=="Шкафчик"
	local height=hinged and 4.2 or 2.32
	local material=hinged and Enum.Material.Metal or Enum.Material.Wood
	local color=hinged and Color3.fromRGB(57,73,68) or A.wood
	local function piece(n,x,y,z,w,h,d,col,solid)
		return A.part(model,n,V(w,h,d),base*C(x,y,z),col or color,material,solid==true)
	end
	local y=height-1.11
	local slot={model=model,moving={},open=false,at=base*C(0,y+.07,.11),offset=base.ZVector*(hinged and .89 or 1.29)}
	table.insert(run.storage,slot)
	piece("Back",0,height/2,-.91,2.28,height,.12,nil,true)
	piece("Top",0,height-.07,0,2.37,.14,2,nil,true)
	piece("Plinth",0,y/2,0,2.18,y,1.8,nil,true)
	for _,s in {-1,1} do piece("Stile",s*1.09,height/2,0,.12,height,1.92,nil,true) end
	local face=piece("Front",0,y+.47,.98,2.09,.94,.13)
	local knob=piece("Handle",hinged and .69 or 0,y+.47,1.09,.46,.095,.1,A.brass)
	local pivot=base*C(-1.04,y+.47,.98)
	local function register(p)
		local goal=hinged and p.Name~="Tray" and pivot*R(0,-1.62,0)*pivot:ToObjectSpace(p.CFrame) or p.CFrame+slot.offset
		slot.moving[p]={shut=p.CFrame,open=goal}
	end
	register(face)
	local finish=room:GetAttribute("Condition")
	local aged=finish=="Abandoned" or finish=="Ruined"
	local metal=aged and Enum.Material.CorrodedMetal or Enum.Material.Metal
	local function trim(n,x,dy,z,w,h,d,col,mat)
		local v=piece(n,x,y+dy,z,w,h,d,col)
		v.Material=mat or metal
		register(v)
		return v
	end
	knob.Material=metal
	knob.CFrame*=C(0,0,.066)
	knob.Shape=Enum.PartType.Cylinder
	register(knob)
	local hx=hinged and .69 or 0
	for _,s in {-1,1} do
		trim("Post",hx+s*.169,.47,1.093,.078,.078,.128,A.brass)
	end
	trim("Face panel",0,.47,1.054,1.68,.632,.039,color:Lerp(A.ink,.21),material)
	piece("Foot rail",0,.097,0,2.28,.157,1.869,A.ink).Material=metal
	piece("Lip",0,height-.15,0,2.32,.049,1.99,A.brass).Material=metal
	if hinged then
		for _,s in {-1,1} do
			piece("Hinge",-1.02,y+.47+s*.28,1.053,.085,.185,.087,A.brass).Material=metal
		end
		local plate=piece("Index plate",0,2.36,.925,.76,.32,.052,A.brass)
		plate.Material=metal
		piece("Label insert",0,2.36,.959,.62,.191,.027,A.ivory)
	else
		for _,s in {-1,1} do
			trim("Beading",0,.47+s*.349,1.062,1.787,.036,.043,A.brass)
		end
		piece("Lower pull",0,.65,1.069,.49,.076,.087,A.brass).Material=metal
	end
	local shelf=piece("Tray",0,y+.03,0,2,.08,1.82,A.coal)
	register(shelf)
	if not hinged then
		for _,side in {-1,1} do register(piece("Side",side*.96,y+.22,.04,.07,.41,1.8)) end
	end
	for _,s in {-1,1} do
		register(piece("Inlay",s*.88,y+.47,1.061,.042,.75,.03,A.brass))
	end
	if hinged then
		for j=1,3 do piece("Vent",0,.66+j*.18,.917,1.55,.064,.06,A.ink) end
	else
		piece("Lower drawer",0,.66,.921,2.05,.82,.08,color:Lerp(A.ink,.21))
		piece("Escutcheon",0,.65,.981,.29,.26,.08,A.brass)
	end
	face:AddTag("HotelDrawer")
	local q=A.prompt(face,"Открыть",style,.22,function(player,prompt)
		if not run.active(player,"floor") or slot.busy then return end
		slot.open=not slot.open
		slot.busy=true
		if slot.prompt then slot.prompt.Enabled=false end
		face:SetAttribute("Open",slot.open)
		animate(slot,slot.open)
		prompt.ActionText=slot.open and "Закрыть" or "Открыть"
		task.delay(.48,function()
			if not model.Parent then return end
			slot.busy=false
			if slot.prompt then slot.prompt.Enabled=slot.open end
			if slot.open and slot.spider then
				slot.spider=nil
				M.spawn(run,"Spider",base.Position+base.ZVector*2.8)
				run.signal(player,"shock","Шорох под полкой")
			end
		end)
	end,6)
	-- Separate keys let the open drawer and its contents remain usable together.
	q.KeyboardKeyCode=Enum.KeyCode.R
	q.GamepadKeyCode=Enum.KeyCode.DPadUp
	q.UIOffset=Vector2.new(0,54)
	return slot
end
return Storage