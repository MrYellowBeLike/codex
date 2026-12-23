local A=require(script.Parent.Architecture)
local D=require(script.Parent.DataService)
local H=require(script.Parent.HealthService)
local I=require(script.Parent.InventoryService)
local M=require(script.Parent.MonsterService)
local L={}
local V=Vector3.new
local Storage=require(script.Parent.Storage)
function L.place(run,level)
	local free={}
	for _,slot in run.storage do if not slot.quest then table.insert(free,slot) end end
	local goods={"coins","battery","med","coins","chime","stun"}
	for i=1,math.min(run.difficulty.loot,#free-1) do
		local slot=table.remove(free,run.rng:NextInteger(1,#free))
		local kind=goods[i]
		Storage.fill(run,slot,kind,kind=="coins" and run.rng:NextInteger(5,15) or 1,false)
	end
	if #free>1 and run.rng:NextNumber()<.34 then free[1].spider=true end
	for i=1,math.min(run.difficulty.traps,#level.points) do
		local c=level.points[#level.points-i+1]+V(2,0,5)
		local kind=run.rng:NextInteger(1,4)
		local plate=A.part(level.model,({"Pressure plate","Hanging debris","Faulty shutter","Electrical relay"})[kind],V(3,.08,2.4),c+V(0,.05,0),kind==4 and A.red or A.coal,Enum.Material.DiamondPlate,false)
		local block
		if kind==2 or kind==3 then block=A.part(level.model,"Unstable fixture",V(3,.3,2.4),c+V(0,9,0),A.wood,Enum.Material.CorrodedMetal,false) end
		table.insert(run.traps,{part=plate,kind=kind,block=block})
	end
	local index=level.index
	if run.floor%2==0 or index==15 then
		local p=A.part(level.model,"Maintenance memo",V(.65,.11,.84),run.storage[1].model.Top.Position+V(.53,.13,0),A.ivory,Enum.Material.SmoothPlastic,false)
		A.prompt(p,"Прочитать","Записка",0,function(player,q)
			local s=run.active(player,"floor") if not s then return end
			D.record(player,"notes",level.name)
			run.signal(player,"notice",index==15 and "«Мы нашли выход. Лифт всё ещё помнит имена»." or "«Смена закончилась. Лифт снова опустился сам».")
			if index==15 then run.secret=true end
			q.Enabled=false
		end)
	end
end
function L.step(run)
	for _,trap in run.traps do
		if not trap.used then
			for p,s in run.members do
				if s.status=="ok" and not s.hide and (s.root.Position-trap.part.Position).Magnitude<3.65 then
					trap.used=true trap.part.Color=A.red
					if trap.block then A.slide(trap.block,trap.block.CFrame+V(0,-7.2,0),.24) end
					if trap.kind==4 then
						run.darkUntil=os.clock()+4
						run.signal(p,"shock","Разряд. Неисправное освещение")
					elseif trap.kind==3 then
						run.signal(p,"hurt","Заклинило створку") s.smoke=nil
						H.damage(run,s,math.floor(17*run.difficulty.harm))
					else H.damage(run,s,math.floor(12*run.difficulty.harm)) end
					break
				end
			end
		end
	end
end
return L