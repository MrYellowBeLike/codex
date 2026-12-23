local run=game:GetService("RunService")
local collection=game:GetService("CollectionService")
local C,R=CFrame.new,CFrame.Angles
local rad=math.rad
local guards={}
local function add(model)
	local joints={}
	for _,p in model:GetDescendants() do
		if p:IsA("AnimationConstraint") or p:IsA("Motor6D") then joints[p.Name]=p end
	end
	if not joints.RightShoulder or not joints.Neck then return end
	guards[model]={j=joints,face=model:FindFirstChildWhichIsA("FaceControls",true),dt=0}
end
collection:GetInstanceAddedSignal("MeridianGuard"):Connect(add)
collection:GetInstanceRemovedSignal("MeridianGuard"):Connect(function(model) guards[model]=nil end)
for _,model in collection:GetTagged("MeridianGuard") do add(model) end
local function ease(t) t=math.clamp(t,0,1) return t*t*(3-2*t) end
local function span(t,start,stop,duration)
	return ease((t-start)/duration)*(1-ease((t-stop)/duration))
end
run.PreSimulation:Connect(function(dt)
	local cam=workspace.CurrentCamera
	if not cam or not next(guards) then return end
	local now=workspace:GetServerTimeNow()
	local t=now%19
	for model,data in guards do
		local dist=(model:GetPivot().Position-cam.CFrame.Position).Magnitude
		data.dt+=dt
		if dist>92 or data.dt<(dist>36 and .066 or .016) then continue end
		data.dt=0
		local j=data.j
		local up=span(t,1.3,15.25,1.02)
		local check=span(t,.22,1.68,.64)+span(t,15.65,17.1,.71)
		local talk=span(t,2.52,5.08,.38)+span(t,8.35,10.27,.41)+span(t,12.85,14.53,.39)
		local breath=math.sin(now*1.83)
		local nod=span(t,5.7,7.63,.32)*math.sin((t-5.7)*6.7)+span(t,11,12.12,.28)*math.sin((t-11)*6)
		local speaking=math.abs(math.sin(now*10.4)*math.cos(now*3.1))*talk
		local glance=span(t,9.3,11.45,.9)-span(t,16.9,18.1,.75)
		j.Waist.Transform=C(0,.012*breath,0)*R(rad(-2*up+breath*.6),rad(3.2*math.sin(now*.92)+6*glance),0)
		j.Neck.Transform=R(rad(-3*up-19*check+nod*5+2*speaking),rad(-12*check+6*glance+2*breath),rad(-6*up))
		local checkOnly=check*(1-up)
		j.RightShoulder.Transform=R(0,-.33*up,0)*R(rad(3+88*up+44*checkOnly+breath),rad(10*checkOnly),rad(6*(1-up)))
		j.RightElbow.Transform=R(rad(8+115*up+62*checkOnly),0,0)
		j.RightWrist.Transform=R(rad(-9-25*up-10*checkOnly),rad(-15*up),rad(-9*checkOnly))
		j.LeftShoulder.Transform=R(rad(-5+6*breath+talk*9),rad(-5),rad(-4-5*speaking))
		j.LeftElbow.Transform=R(rad(12+talk*28+10*speaking),rad(-8*talk),0)
		if data.face then data.face.JawDrop=speaking*.36 end
	end
end)