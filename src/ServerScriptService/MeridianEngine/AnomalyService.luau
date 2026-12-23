local A=require(script.Parent.Architecture)
local M=require(script.Parent.MonsterService)
local Q={}
local V=Vector3.new
local rules={
	{"WALK","НЕ БЕГИТЕ","Бег помечает человека. Ходите."},
	{"GLASS","НЕ СМОТРИТЕ В ЗЕРКАЛА","Отводите взгляд от стекла."},
	{"RED","DON'T TOUCH","Не трогайте красный предмет."},
	{"LIGHT","НЕ ВКЛЮЧАЙТЕ СВЕТ","Фонарь привлекает внимание."},
	{"DOOR","НЕ ОТКРЫВАЙТЕ ДВЕРЬ 0","Табличка «0» ведёт в замкнутый круг."},
	{"FOLLOW","НЕ ВХОДИТЕ СЛЕДОМ","Не пересекайте красную отметку за силуэтом."},
}
function Q.trigger(run,s)
	if run.ruleFired or run.phase~="floor" then return end
	run.ruleFired=true
	s.markUntil=os.clock()+15
	run.darkUntil=os.clock()+5
	run.signal(s.player,"shock","Правило нарушено")
	if run.anomalyDecoy then
		run.anomalyDecoy.Transparency=1
		run.anomalyDecoy.CanCollide=false
		run.anomalyDecoy.CanQuery=false
	end
	local spawn=run.level.points[#run.level.points]
	M.spawn(run,run.rule[1]=="GLASS" and "Reflection" or "Collector",spawn)
end
function Q.apply(run)
	local level=run.level
	local fixed=({mirror=2,blackout=4,secret=6,["false"]=5,dummy=3})[level.kind]
	if not fixed and run.rng:NextNumber()>.56 then return end
	local n=fixed or run.rng:NextInteger(1,#rules)
	if n==2 and #level.mirrors==0 then n=1 end
	run.rule=rules[n]
	A.sign(level.model,"Blood-red lettering",run.rule[2],V(12,1.23,.1),level.cab.center+V(0,6.83,-5.1),A.red)
	local c=level.points[math.min(2,#level.points)]+V(4,0,9)
	if n==3 or n==5 then
		local obj=A.part(level.model,"Forbidden object",n==5 and V(3,5,.45) or V(1,1,1),c+V(0,n==5 and 2.5 or .5,0),A.red,Enum.Material.Metal,false)
		run.anomalyDecoy=obj
		A.prompt(obj,n==3 and "Потрогать" or "Открыть",n==5 and "Дверь 0" or "Красный куб",.3,function(p,q)
			local s=run.active(p,"floor") if s then Q.trigger(run,s) q.Enabled=false end
		end)
	elseif n==6 then
		local decoy=A.part(level.model,"Unknown guest",V(1.05,3.8,.72),c+V(0,2,0),A.ink,Enum.Material.SmoothPlastic,false)
		run.anomalyDecoy=decoy run.follow=c
		A.part(level.model,"Red threshold",V(4,.04,.22),c+V(0,.07,2),A.red,Enum.Material.Neon,false)
		A.slide(decoy,decoy.CFrame+V(0,0,-1.7),2)
	end
end
function Q.step(run)
	if not run.rule or run.ruleFired then return end
	local rule=run.rule[1]
	for _,s in run.members do
		if s.status~="ok" or s.hide or run.inCab(s) then continue end
		local fire=(rule=="WALK" and s.sprint and s.root.AssemblyLinearVelocity.Magnitude>15)
			or (rule=="LIGHT" and s.inv.lit)
			or (rule=="FOLLOW" and run.follow and (s.root.Position-run.follow).Magnitude<4)
		if rule=="GLASS" then
			for _,mirror in run.level.mirrors do
				local delta=mirror.Position-s.root.Position
				if delta.Magnitude<13 and delta.Magnitude>.01 and (s.look or s.root.CFrame.LookVector):Dot(delta.Unit)>.83 then fire=true break end
			end
		end
		if fire then Q.trigger(run,s) return end
	end
end
return Q