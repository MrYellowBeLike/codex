local A=require(script.Parent.Architecture)
local V,C,R=Vector3.new,CFrame.new,CFrame.Angles
local steel=Color3.fromRGB(84,91,87)
local brass=Color3.fromRGB(195,147,78)
return function(run,o,advance,cart,loadCargo)
	local level=run.level
	local panel=Instance.new("Model")
	panel.Name="Traction fuse board"
	panel.Parent=level.model:FindFirstChild("Lift 07") or level.model
	local cf=C(level.cab.center+V(6.08,5.25,-1.15))*R(0,math.pi/2,0)
	local function piece(name,size,x,y,z,color,material)
		return A.part(panel,name,size,cf*C(x,y,z),color,material,false)
	end
	local base=piece("Distribution",V(3.96,2.52,.23),0,0,0,steel,Enum.Material.DiamondPlate)
	piece("Recess",V(3.72,2.32,.08),0,0,-.136,A.ink)
	for _,s in {-1,1} do
		piece("Rim",V(.042,2.42,.09),s*1.91,0,-.154,brass)
		for _,t in {-1,1} do
			piece("Screw",V(.089,.089,.056),s*1.78,t*1.07,-.19,steel).Shape=Enum.PartType.Ball
		end
	end
	local _,label=A.sign(panel,"Feeder","",V(3.35,.32,.05),cf*C(0,.884,-.197),A.ivory)
	label.Parent.PixelsPerStud=110
	local boxes={}
	for i=1,o.goal do
		local x=(i-(o.goal+1)/2)*.89
		piece("Bakelite",V(.736,1.36,.1),x,-.06,-.216,A.coal)
		for _,s in {-1,1} do
			piece("Contact",V(.46,.19,.179),x,-.06+s*.441,-.306,brass)
			for _,t in {-1,1} do piece("Clip",V(.064,.18,.21),x+t*.194,-.06+s*.441,-.419,steel) end
		end
		local led=piece("Pilot",V(.41,.085,.044),x,-.93,-.213,A.red,Enum.Material.Neon)
		local core=cf*C(x,-.06,-.438)
		local fuse=Instance.new("Model") fuse.Name="Cartridge "..i
		local function segment(name,len,diam,y,col)
			local part=A.part(fuse,name,V(len,diam,diam),core*C(0,y,0)*R(0,0,math.pi/2),col,Enum.Material.Metal,false)
			part.Shape=Enum.PartType.Cylinder
			return part
		end
		fuse.PrimaryPart=segment("Ceramic",.85,.313,0,A.ivory)
		for _,s in {-1,1} do
			segment("Nickel",.199,.355,.432*s,steel)
			segment("Ring",.049,.328,.271*s,brass)
		end
		segment("Rating",.09,.32,0,A.red)
		fuse.Parent=panel
		for _,v in fuse:GetChildren() do v.Transparency=1 end
		boxes[i]={fuse,led}
	end
	local stock={}
	local function refresh()
		label.Text=o.done and "ПИТАНИЕ  •  В НОРМЕ" or string.format("ПИТАНИЕ    %02d / %02d",o.progress,o.goal)
		label.TextColor3=o.done and A.teal or A.ivory
		if not o.done then o.text="Предохранители из мебели → щиток в лифте"..(#stock>0 and (" · В тележке "..#stock) or "") end
	end
	local function take()
		local item=table.remove(stock)
		for _,part in item do part:Destroy() end
	end
	local retrieve=A.prompt(cart,"Забрать предохранитель","Тележка",.2,function(p)
		local s=run.active(p,"floor")
		if not s or #stock==0 or o.done then return end
		if s.inv.carried>=2 then run.signal(p,"notice","В руках уже два предохранителя") return end
		take() s.inv.carried+=1 refresh()
		run.remote:FireAllClients("reach",p,cart.Position)
	end,5)
	retrieve.KeyboardKeyCode=Enum.KeyCode.R retrieve.GamepadKeyCode=Enum.KeyCode.DPadRight
	retrieve.UIOffset=Vector2.new(0,-62)
	local deposit=A.prompt(cart,"Положить в тележку","Предохранители",.26,function(p)
		local s=run.active(p,"floor")
		if not s or o.done or s.inv.carried<1 then return end
		while s.inv.carried>0 do
			table.insert(stock,loadCargo(#stock+1,"fuse"))
			s.inv.carried-=1
		end
		refresh()
		run.signal(p,"notice","Подвезите тележку к лифту или заберите груз")
	end,5)
	local update=refresh
	refresh=function()
		update()
		retrieve.Enabled=#stock>0
		deposit.Enabled=not o.done and #stock+o.progress<o.goal
	end
	refresh()
	local q=A.prompt(base,"Вставить","Предохранитель",.26,function(p,prompt)
		local s=run.active(p,"floor")
		if not s or o.done or not run.inCab(s) or run.object~=o then return end
		if s.inv.carried>0 then s.inv.carried-=1
		elseif #stock>0 and (cart.Position-level.cab.center).Magnitude<10 then take()
		else run.signal(p,"notice",#stock>0 and "Подвезите тележку к лифту" or "Найдите предохранитель в мебели") return end
		prompt.Enabled=false
		local pair=boxes[o.progress+1]
		run.remote:FireAllClients("seatFuse",p,pair[1],o.progress+1==o.goal)
		task.delay(.64,function()
			if run.closed or run.level~=level or not panel.Parent or run.object~=o then return end
			for _,v in pair[1]:GetChildren() do v.Transparency=0 end
			pair[2].Color=A.teal
			advance(p,1) refresh()
			prompt.Enabled=not o.done
		end)
	end,5.8)
	q.UIOffset=Vector2.new(0,70)
end