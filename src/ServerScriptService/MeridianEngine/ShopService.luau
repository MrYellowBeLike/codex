local A=require(script.Parent.Architecture)
local I=require(script.Parent.InventoryService)
local S={}
local V=Vector3.new
function S.build(run,level)
	local c=level.cab.center-Vector3.new(0,0,17.1)
	local dealer=A.part(level.model,"The Night Clerk",V(1.2,2.12,.63),c+V(0,2.9,-4.7),A.ink,Enum.Material.Fabric,false)
	A.part(level.model,"Porcelain mask",V(.82,1,.6),dealer.Position+V(0,1.48,.06),A.ivory,Enum.Material.Slate,false)
	A.part(level.model,"Clerk's cap",V(1.05,.17,.85),dealer.Position+V(0,2.05,.06),A.coal,nil,false)
	A.part(level.model,"Service desk",V(19,1.8,2.1),c+V(0,.9,-3),A.wood,Enum.Material.WoodPlanks)
	local p=A.part(level.model,"Bell",V(.7,.44,.7),c+V(0,2.02,-2.62),A.brass,nil,false)
	A.prompt(p,"Позвонить","Ночной портье",0,function(player)
		if run.active(player,"shop") then run.signal(player,"shop","") end
	end)
	A.sign(level.model,"Cashier","НОЧНАЯ ЛАВКА",V(12,1.1,.1),CFrame.new(c+V(0,6,-5))*CFrame.Angles(0,math.pi,0),A.brass)
	run.stock={battery=true,med=true}
	local choices={"light","pro","smoke","stun","flare","chime","sensor","analyzer","slots"}
	while #choices>5 do table.remove(choices,run.rng:NextInteger(1,#choices)) end
	for _,id in choices do run.stock[id]=true end
	local ordered={"battery","med"} for _,id in choices do table.insert(ordered,id) end
	for i,id in ordered do
		local x=(i-4)*2.5
		local item=A.part(level.model,I.Goods[id].label,V(.82,.6,.54),c+V(x,2.22,-3.22),id=="med" and A.ivory or id=="battery" and A.brass or A.teal,Enum.Material.Metal,false)
		if id=="stun" or id=="battery" or id=="light" or id=="pro" or id=="chime" then item.Shape=Enum.PartType.Cylinder end
		local stand=A.part(level.model,"Brass display",V(1.18,.13,1.05),c+V(x,1.92,-3.25),A.brass,nil,false)
		run.displays[id]=item
		A.prompt(stand,"Купить · "..I.Goods[id].cost,I.Goods[id].label,.22,function(player) S.buy(run,player,id) end,7)
	end
	run.counter=p
end
function S.buy(run,p,id)
	local s=run.active(p,"shop")
	local item=I.Goods[id]
	if not s or not item or not run.stock[id] or not A.near(p,run.counter,15) then return end
	if s.inv.coins<item.cost then run.signal(p,"notice","Не хватает монет") return end
	if not I.add(s.inv,id,1) then run.signal(p,"notice","Нет места или улучшение уже куплено") return end
	s.inv.coins-=item.cost
	local display=run.displays[id]
	if display then
		local pose=display:GetAttribute("DisplayPose") or display.CFrame
		display:SetAttribute("DisplayPose",pose)
		A.slide(display,pose*CFrame.new(0,.42,0)*CFrame.Angles(0,.65,0),.21)
		task.delay(.24,function() if display.Parent then A.slide(display,pose,.24) end end)
	end
	run.signal(p,"buy",item.label)
end
return S