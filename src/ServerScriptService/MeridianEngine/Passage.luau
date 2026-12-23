local A=require(script.Parent.Architecture)
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local D={}
local function blocked(port,closing)
	local params=OverlapParams.new()
	params.FilterDescendantsInstances={port.model}
	local area=port.cf*C(0,3.8,closing and 0 or port.swing*1.14)
	for _,p in workspace:GetPartBoundsInBox(area,V(7.46,7.36,closing and 4.84 or 2.26),params) do
		if p.Parent and p.Parent:FindFirstChildOfClass("Humanoid") then return true end
		if p.Name=="Basket collision" then return true end
	end
	for _,m in port.level.occupants or {} do
		if m.model.Parent then
			local v=port.cf:PointToObjectSpace(m.pos)
			if math.abs(v.X)<5 and math.abs(v.Z)<(closing and 5.2 or 3.42) then return true end
		end
	end
	return false
end
function D.toggle(port,open,side)
	if not port.model or not port.model.Parent or port.busy or open==port.open then return false end
	if open then port.swing=side>0 and -1 or 1 end
	if blocked(port,not open) then
		if not open then return false end
		port.swing=-port.swing
		if blocked(port,false) then return false end
	end
	port.busy=true
	port.prompt.Enabled=false
	port.anchor:SetAttribute("Swing",open and "Opening" or "Closing")
	task.spawn(function()
		local t=open and 0 or 1
		local speed=open and 1 or -1
		local elapsed=0
		while port.model.Parent do
			local dt=game:GetService("RunService").Heartbeat:Wait()
			if not port.model.Parent then return end
			elapsed+=dt
			if elapsed>.048 then
				elapsed=0
				if speed<0 and blocked(port,true) then speed=1 port.anchor:SetAttribute("Swing","Opening") end
			end
			t=math.clamp(t+speed*dt/1.04,0,1)
			port.pose((1-math.cos(t*math.pi))*.5)
			if t==1 or t==0 then break end
		end
		if not port.model.Parent then return end
		port.open=t==1 port.busy=false
		port.anchor:SetAttribute("Swing",port.open and "Open" or "Shut")
		port.prompt.ActionText=port.open and "Закрыть" or "Открыть"
		port.prompt.Enabled=true
	end)
	return true
end
local function build(port)
	local model=Instance.new("Model")
	model.Name="Folding oak doors" model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
	port.model=model port.open=false port.swing=1
	local panels={}
	for _,side in {-1,1} do
		for i=1,2 do
			local panel=Instance.new("Model") panel.Name="Leaf" panel.Parent=model
			local function piece(n,x,y,z,w,h,d,col,solid)
				return A.part(panel,n,V(w,h,d),C(x,y,z),col,solid and Enum.Material.Wood or Enum.Material.Metal,solid==true)
			end
			local slab=piece("Oak",0,3.81,0,1.92,7.5,.19,A.wood,true)
			panel.PrimaryPart=slab
			local pass=Instance.new("PathfindingModifier")
			pass.PassThrough=true pass.Parent=slab
			for _,f in {-1,1} do
				piece("Recess",0,4.6,f*.104,1.53,4.92,.025,A.wood:Lerp(A.ink,.27))
				piece("Kick plate",0,.55,f*.107,1.75,.65,.036,A.brass)
				if i==2 then
					piece("Backplate",-side*.68,3.48,f*.135,.22,1.07,.08,A.brass)
					piece("Lever",-side*.44,3.53,f*.215,.63,.115,.15,A.brass)
				end
			end
			for _,y in {1.38,6.37} do
				local pin=piece("Hinge",side*.94,y,0,.47,.14,.14,A.brass)
				pin.Shape=Enum.PartType.Cylinder pin.CFrame*=R(0,0,math.pi/2)
			end
			table.insert(panels,{panel,side,i})
		end
	end
	function port.pose(t)
		for _,v in panels do
			local model,side,i=table.unpack(v)
			local angle=1.46*t*side*port.swing
			local cf=port.cf*C(side*3.87,3.81,0)*R(0,angle,0)
			if i==2 then cf*=C(-side*1.935,0,0)*R(0,-2*angle,0) end
			model:PivotTo(cf*C(-side*.9675,0,0))
		end
	end
	port.pose(0)
	local anchor=A.part(model,"Lock",V(.1,.1,.1),port.cf*C(0,3.65,0),A.ink,nil,false)
	anchor.Transparency=1 anchor:AddTag("HotelPassage")
	port.anchor=anchor
	port.prompt=A.prompt(anchor,"Открыть","Дверь",.23,function(p)
		local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root then D.toggle(port,not port.open,port.cf:PointToObjectSpace(root.Position).Z) end
	end,7)
	model.Parent=port.level.model
end
function D.install(level)
	level.ports={}
	local intact={Normal=true,Arrival=true,Technical=true,Dark=true,Empty=true}
	local count=0
	for i,a in level.rooms do
		for j=i+1,#level.rooms do
			local b=level.rooms[j]
			local x=a["Floor slab"].Position+V(0,.325,0)
			local y=b["Floor slab"].Position+V(0,.325,0)
			if math.abs((x-y).Magnitude-32)>.05 then continue end
			local port={cf=CFrame.lookAt((x+y)*.5,y),level=level}
			table.insert(level.ports,port)
			if intact[a:GetAttribute("Condition")] and intact[b:GetAttribute("Condition")] and (count==0 or (i+j+level.index)%3~=0) then
				build(port) count+=1
			end
		end
	end
end
return D