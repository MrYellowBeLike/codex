local A=require(script.Parent.Architecture)
local F={}
local V=Vector3.new
local M=Enum.Material
local theme={
	{"Стационар № 9","HOSPITAL",159,180,167,"bed","Listener"},
	{"Зеркальный архив","MIRROR WARD",154,177,200,"mirror","Reflection"},
	{"Водосборник","PUMP STATION",89,148,159,"water","Crawler"},
	{"Номера «Меридиана»","HOTEL ROOMS",185,138,84,"hotel","Janitor"},
	{"Вечерняя школа","SCHOOL",170,157,120,"desk","Shy One"},
	{"Бюро без адреса","NIGHT OFFICE",144,169,166,"office","Mimic"},
	{"Крыло бесконечности","THE LONG WING",183,108,87,"arches","Watcher"},
	{"Склад витрин","DISPLAY STORAGE",194,169,139,"dummy","Watcher"},
	{"Отдел исследований","RESEARCH LAB",111,198,181,"lab","Shadow"},
	{"Группа «Солнышко»","SUN ROOM",197,169,116,"nursery","Shy One"},
	{"Закрытая библиотека","ARCHIVE",195,149,104,"shelf","Listener"},
	{"Вентиляционный коллектор","AIR HANDLING",135,168,174,"vent","Crawler"},
	{"Нулевая сеть","BLACKOUT",149,85,79,"blackout","Shadow"},
	{"Гостевая комната","REST AREA",157,194,163,"false","Mimic"},
	{"Память шахты","SHAFT MEMORY",178,136,208,"secret","Collector"},
}
local step=32
local dirs={{1,0},{-1,0},{0,1},{0,-1}}
local function key(x,z) return x.."/"..z end
local function choose(r,list) return list[r:NextInteger(1,#list)] end
local function prop(room,c,kind,color,side,r)
	local x=side*11.7
	local function p(n,dx,y,z,wx,h,wz,col,mat,solid)
		return A.part(room,n,V(wx,h,wz),c+V(x+dx,y,z),col or color,mat,solid)
	end
	if kind=="bed" or kind=="hotel" or kind=="false" then
		p("Console",1.3,1.26,0,1.9,2.52,5.6,A.wood,M.WoodPlanks)
		p("Marble top",1.3,2.6,0,2.1,.18,5.86,color,M.Marble)
		p("Dressing mirror frame",2.22,4.52,0,.24,3.8,4.64,A.brass)
		local mirror=p("Silver-coated mirror",2.08,4.52,0,.08,3.55,4.38,color,M.Glass,false)
		mirror.Reflectance=.42
		for i=1,3 do p("Medicine vial",.99,2.93,i*.49,.26,.47,.25,A.ivory,M.Glass,false) end
		if kind=="false" then A.light(room,c+V(x,5,0),A.teal,13,1.5) end
	elseif kind=="mirror" then
		p("Mirror frame",0,4,0,.7,7,9,A.brass)
		local mirror=p("Silver-coated mirror",-side*.38,4,0,.1,6.4,8.35,color,M.Glass,false)
		mirror.Reflectance=.35
		p("Dark reflection",-side*.46,3.05,.8,.1,3.9,.75,A.ink,M.Glass,false).Transparency=.22
	elseif kind=="water" then
		local water=p("Standing water",-side*1,.13,0,8,.13,26,color,M.Glass,false)
		water.Transparency=.48 water.Reflectance=.22
		local pipe=p("Inlet pipe",1,3,0,19,1.9,1.9,color,M.CorrodedMetal)
		pipe.Shape=Enum.PartType.Cylinder pipe.CFrame*=CFrame.Angles(0,math.pi/2,0)
	elseif kind=="desk" or kind=="office" then
		for z=-4,4,4 do
			p("Desk legs",0,.9,z,2.5,1.8,2.4,A.wood,M.Wood)
			p("Desk top",0,1.85,z,3.5,.23,3.05,color,M.Wood)
			p(kind=="office" and "Terminal" or "Exercise book",.65,2.24,z,1.2,.53,.85,A.ink,M.SmoothPlastic,false)
		end
	elseif kind=="archives" or kind=="shelf" then
		p("Bookcase backing",side*1.35,3.3,0,.15,6.6,13,A.wood,M.Wood)
		for y=.8,6,1.3 do
			p("Book shelf",0,y,0,2.8,.24,13,A.wood,M.Wood)
			for z=-5,5,1.1 do
				p("Volume",-.18,y+.56,z,.9,r:NextNumber(.53,.94),.65,color:Lerp(A.wood,r:NextNumber()),M.Fabric,false)
			end
		end
	elseif kind=="dummy" then
		for z=-5,5,5 do
			p("Mannequin stand",0,.35,z,2,.52,1.8,A.wood)
			p("Mannequin torso",0,2.5,z,.75,2.1,1.33,A.ivory,M.SmoothPlastic,false)
			p("Mannequin head",0,4,z,.9,.95,.8,A.ivory,M.SmoothPlastic,false).Shape=Enum.PartType.Ball
		end
	elseif kind=="lab" or kind=="secret" then
		for z=-5,5,5 do
			p("Cylinder housing",0,3.45,z,3.1,6.9,3.1,A.coal)
			local tube=p("Containment glass",-side*1.2,3.6,z,.6,5.3,2.45,color,M.Glass,false) tube.Transparency=.2
		end
	elseif kind=="nursery" then
		for z=-6,6,4 do
			p("Play blocks",0,.64,z,2.17,1.3,2.18,z%3==0 and A.red or color,M.Wood)
			p("Block",-.6,1.65,z+1,.85,.85,.85,A.teal,M.Wood,false)
		end
	elseif kind=="arches" then
		for z=-9,9,6 do
			p("Rib",side*.9,4.7,z,1.1,9.4,.85,color,M.Concrete)
			p("Ceiling rib",-side*3.1,9.17,z,9,.58,.85,color,M.Concrete)
		end
	else
		for y=1.6,7,2.3 do
			p("Cable trunk",0,y,0,2.4,.37,23,color,M.DiamondPlate)
		end
		p("Breaker trough",0,2.7,.3,2.3,4.8,3.3,A.ink,M.CorrodedMetal)
	end
end
local function roomShell(parent,c,t,edges,r,index,empty)
	local model=Instance.new("Model")
	model.Name=t[2].." / "..index
	model.Parent=parent
	local kind=t[6]
	local tint=Color3.fromRGB(t[3],t[4],t[5])
	local color=tint:Lerp(A.ink,.65)
	local function p(n,sz,at,col,mat,solid)
		return A.part(model,n,sz,c+at,col,mat,solid)
	end
	local floorMaterial=({hotel=M.WoodPlanks,water=M.Concrete,vent=M.DiamondPlate,hospital=M.Marble,shelf=M.WoodPlanks,bed=M.Marble})[kind] or M.Slate
	p("Floor slab",V(step,.65,step),V(0,-.325,0),color,floorMaterial)
	p("Ceiling slab",V(step,.65,step),V(0,10.325,0),color:Lerp(A.ink,.3),M.Concrete)
	for i,d in dirs do
		local ix,iz=d[1],d[2]
		local outward=V(ix,0,iz)*15.9
		local tangent=V(iz,0,ix)
		local function wall(n,width,h,off,y,col,thick)
			return p(n,ix~=0 and V(thick,h,width) or V(width,h,thick),outward+tangent*off+V(0,y,0),col,M.Concrete)
		end
		if edges[i] then
			for _,s in {-1,1} do
				wall("Partition",12,10,s*10,5,color,.42)
				wall("Baseboard",11.87,.42,s*10.06,.21,A.wood,.69)
				wall("Picture rail",11.88,.14,s*10.06,8.48,A.wood,.62)
				wall("Door frame",.24,7.8,s*4.06,3.9,A.brass,.65)
			end
			wall("Header beam",8,2.2,0,8.9,color,.45)
			wall("Door cap",8,.22,0,7.72,A.brass,.73)
		else
			wall("Partition",32,10,0,5,color,.42)
			wall("Baseboard",31.68,.37,0,.19,A.wood,.77)
			wall("Cornice",31.6,.32,0,9.78,A.wood,.79)
			wall("Wainscot",32,2.2,0,1.1,A.coal,.62)
			wall("Wall rail",32,.16,0,2.25,tint:Lerp(A.ink,.3),.75)
		end
	end
	for i=-1,1 do
		p("Inlay",V(.08,.02,30),V(i*6,.015,0),tint:Lerp(A.ink,.4),M.Metal,false)
	end
	if index>1 and not empty then
		-- Fixtures stay clear of doorway axes and the central path.
		local long=kind=="mirror" or kind=="desk" or kind=="office" or kind=="lab" or kind=="nursery" or kind=="dummy" or kind=="secret" or kind=="water" or kind=="vent" or kind=="blackout" or kind=="arches"
		if not edges[1] or not long then
			prop(model,c+V(0,0,edges[1] and -8 or 0),kind,tint,1,r)
		else
			p("Vertical duct",V(1.7,9.6,2.2),V(14.4,4.8,-10),tint,M.DiamondPlate)
		end

	end
	local dim=kind=="blackout" or kind=="secret"
	local fixture=A.light(model,c+V(0,9.72,index==1 and -6 or 0),dim and A.red or tint,23,dim and .63 or 2.15)
	if index%3==2 then A.dust(model,c+V(0,6.7,0),tint,kind=="water") end
	return model,fixture,tint
end
function F.build(parent,origin,floor,index,difficulty,rng,shop)
	local model=Instance.new("Model")
	model.Name=shop and "Night Counter" or string.format("Floor %02d",floor)
	model.Parent=parent
	local t=shop and {"Ночная лавка","NIGHT COUNTER",229,174,108,"hotel",""} or theme[index]
	local cells={{x=0,z=0}}
	local map={[key(0,0)]=true}
	if not shop then
		table.insert(cells,{x=0,z=-1}) map[key(0,-1)]=true
		local total=math.clamp(7+difficulty.task+(t[6]=="arches" and 3 or 0),7,13)
		while #cells<total do
			local base=choose(rng,cells)
			local d=t[6]=="arches" and choose(rng,{dirs[3],dirs[4],dirs[4],dirs[1]}) or choose(rng,dirs)
			local x,z=base.x+d[1],base.z+d[2]
			if z<0 and not map[key(x,z)] then table.insert(cells,{x=x,z=z}) map[key(x,z)]=true end
		end
	end
	local conditions={"Normal","Empty","Ruined","Dark","Abandoned","Technical"}
	local shift=rng:NextInteger(0,5)
	local level={model=model,name=t[1],kind=t[6],enemy=t[7],index=index,points={},lights={},rooms={},mirrors={}}
	for i,cell in cells do
		local c=origin+V(cell.x*step,0,cell.z*step)
		local edges={}
		for j,d in dirs do edges[j]=map[key(cell.x+d[1],cell.z+d[2])] end
		local room,light,tint=roomShell(model,c,t,edges,rng,i,(i-2+shift)%6==1)
		local state=i==1 and "Arrival" or conditions[(i-2+shift)%6+1]
		room:SetAttribute("Condition",state)
		if state=="Ruined" or state=="Dark" then
			for _,obj in room:GetDescendants() do
				if obj:IsA("Light") then obj:Destroy()
				elseif obj:IsA("BasePart") and obj.Material==M.Neon then obj.Material=M.Metal obj.Color=A.ink end
			end
		else
			light.Shadows=i%3==0
			table.insert(level.lights,light)
		end
		if i>1 then
			local zone=room["Floor slab"]
			zone:SetAttribute("Condition",state)
			zone:AddTag("HotelZone")
		end
		table.insert(level.rooms,room)
		if i>1 then
			table.insert(level.points,c+V(rng:NextInteger(-2,2),0,-5))
			local mirror=room:FindFirstChild("Silver-coated mirror")
			if mirror then table.insert(level.mirrors,mirror) end
			if not edges[4] then A.sign(room,"Room marker",t[2].."  /  "..string.format("%02d",i-1),V(10,1,.10),CFrame.new(c+V(0,6.8,-15.58))*CFrame.Angles(0,math.pi,0),tint) end
		end
	end
	local _,dept=A.sign(model,"Department",t[2],V(13,1.35,.1),origin+V(0,7.42,14.7),A.ivory)
	for _,s in {-1,1} do
		local x=s*11.05
		A.part(model,"Lift lobby return",V(9.4,10,.39),origin+V(x,5,4.59),A.wood,M.WoodPlanks)
		A.part(model,"Brass skirting",V(9.4,.33,.15),origin+V(x,.19,4.34),A.brass,M.Metal,false)
		for j=1,3 do A.part(model,"Fluted surround",V(.115,9.64,.15),origin+V(s*(6.61+j*.39),5.18,4.35),A.brass,M.Metal,false) end
	end
	local cab=A.cab(model,origin+V(0,0,9.3),string.format("%02d",floor))
	cab.doors(true)
	level.cab=cab
	level.caption=dept
	require(script.Parent.Passage).install(level)
	return level
end
function F.deck(rng)
	local deck={1}
	local rest={}
	for i=2,14 do table.insert(rest,i) end
	for i=#rest,2,-1 do local j=rng:NextInteger(1,i) rest[i],rest[j]=rest[j],rest[i] end
	for _,i in rest do table.insert(deck,i) end
	return deck
end
return F