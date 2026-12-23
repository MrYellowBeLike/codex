-- Local articulated silhouettes. Only the server's invisible root participates in AI.
local RunService=game:GetService("RunService")
local Collection=game:GetService("CollectionService")
local V=Vector3.new
local C=CFrame.new
local R=CFrame.Angles
local rgb=Color3.fromRGB
local void=rgb(10,9,10)
local bone=rgb(194,186,159)
local brass=rgb(139,109,66)
local steel=rgb(79,86,83)
local profiles={
	["The Warden"]={rgb(126,113,94),5,1.3,.22,9113980319,.44},
	["The Runner"]={rgb(153,89,76),14,.68,.89,9125475729,1.54},
	["Bell Porter"]={rgb(132,95,67),6.8,1.12,.47,94004372571682,.79},
	["The Veil"]={rgb(173,171,149),5.4,.69,.07,9125440141,1.07},
	-- pigment, stride speed, shoulder width, forward tilt, voice, voice pitch
	["Shy One"]={rgb(207,200,179),9,.78,.26,9125474863,.71},
	Collector={rgb(179,170,146),7,.89,.16,9113980319,.72},
	Listener={rgb(145,136,119),8,.83,.44,9125467848,.91},
	Reflection={rgb(157,180,180),11,.75,.11,9125474505,.92},
	Watcher={rgb(160,153,139),14,.93,.04,9113985466,.83},
	Shadow={rgb(24,25,30),12,.94,.52,9125475148,.56},
	Mimic={rgb(155,146,136),10,.78,.28,9125474505,.62},
	Janitor={rgb(104,111,97),6,1.04,.36,9125467848,.64},
	Crawler={rgb(129,133,117),13,1,.1,9113980319,1.21},
	Spider={rgb(55,43,37),18,1,.1,9125475729,1.13},
}
-- cadence, body pitch when ducking, hand of choice, turn, stride amplitude
local gait={
	Listener={.96,.79,-1,.22,.85},Reflection={1.12,.87,1,-.28,1.01},Watcher={.77,.99,1,.04,.69},
	Shadow={1.2,.73,-1,-.16,1.14},Mimic={1,.84,1,.15,.98},["Shy One"]={1.19,.97,-1,.33,1.08},
	Janitor={.94,.76,1,-.25,.84},Collector={.88,.89,-1,.28,.96},
	["The Warden"]={.75,1.03,1,-.16,.71},["The Runner"]={1.38,.66,-1,.3,1.19},
	["The Veil"]={.67,1.05,1,-.07,.23},["Bell Porter"]={.83,.9,-1,-.23,.89},
	Spider={1.25,.31,1,.28,.87},Crawler={.95,.47,-1,-.31,1.12}
}
local active={}
local function build(root)
	local name=root:GetAttribute("Species")
	local profile=profiles[name]
	if not profile or active[root] then return end
	local scale=root:GetAttribute("SizeFactor") or 1
	local style=gait[name]
	local bend,push=0,0
	local skin=profile[1]
	local dark=skin:Lerp(void,.44)
	local width=profile[3]
	local arthropod=name=="Spider" or name=="Crawler"
	local model=Instance.new("Model")
	model.Name=name.." • silhouette"
	local groups={}
	local parts,frames={},{}
	local function ellipsoid(group,point,size,color,angle,material)
		if not material then
			if color==brass or color==steel then material=Enum.Material.CorrodedMetal
			elseif color==void then material=Enum.Material.SmoothPlastic
			elseif group=="Spine" and color~=skin and color~=dark then material=Enum.Material.Fabric
			elseif group=="Face" or group=="Jaw" or group=="Iris" then material=Enum.Material.SmoothPlastic end
		end
		local part=Instance.new("Part")
		part.Name=group
		part.Size=V(1,1,1)
		part.Anchored=true
		part.CanCollide=false
		part.CanTouch=false
		part.CanQuery=false
		part.CastShadow=size.Magnitude>.58
		part.Color=color:Lerp(void,material==Enum.Material.Neon and .4 or name=="Shadow" and .45 or .23)
		part.Material=material or Enum.Material.Slate
		local mesh=Instance.new("SpecialMesh")
		mesh.MeshType=Enum.MeshType.Sphere
		mesh.Scale=size*scale
		mesh.Parent=part
		part.Parent=model
		local index=#parts+1
		parts[index]=part
		frames[index]=root.CFrame
		groups[group]=groups[group] or {}
		groups[group][index]=C(point)*(angle or CFrame.identity)
	end
	local function tendon(group,a,b,diameter,color)
		local delta=b-a
		local axis=V(0,1,0):Cross(delta.Unit)
		local rot=axis.Magnitude<.001 and CFrame.identity or CFrame.fromAxisAngle(axis.Unit,math.acos(math.clamp(delta.Unit.Y,-1,1)))
		ellipsoid(group,(a+b)*.5,V(diameter,delta.Magnitude+diameter*.5,diameter),color,rot)
	end
	local function place(group,cf)
		for index,offset in groups[group] do frames[index]=cf*offset end
	end
	if arthropod then
		local long=name=="Crawler"
		for j=0,5 do
			local width=(long and .45 or .71)+.08*math.sin(j)
			ellipsoid("Crown",V(0,(j-2.5)*.37,0),V(width,.59,width),j%2==0 and dark or skin)
		end
		for j=0,long and 5 or 2 do
			local w=long and .87-j*.058 or 1.18+j*.18
			ellipsoid("Body",V(0,0,j*.43),V(w,w*.77,.97),j%2==0 and skin or dark)
		end
		ellipsoid("Face",V(0,0,0),V(.97,.78,.89),dark)
		for _,side in {-1,1} do
			for i=1,3 do
				ellipsoid("Face",V(side*i*.115,.19-i*.046,-.47+i*.025),V(.098,.104,.117),bone,nil,Enum.Material.Neon)
			end
			tendon("Jaw",V(side*.34,0,-.24),V(side*.15,-.34,-.67),.13,bone)
			for j=1,4 do
				local id=side.."/"..j
				tendon("Hip"..id,V(0,0,0),V(side*1.03,.82,0),.16,skin)
				tendon("Calf"..id,V(0,0,0),V(side*.68,-1.47,0),.105,dark)
				ellipsoid("Calf"..id,V(0,0,0),V(.23,.23,.22),skin)
			end
		end
	else
		ellipsoid("Body",V(0,.14,0),V(.86,.95,.64),dark)
		ellipsoid("Spine",V(0,.64,.04),V(.77,1.69,.62),dark)
		ellipsoid("Spine",V(0,1.43,0),V(width*1.62,1.29,.81),skin)
		tendon("Spine",V(0,1.75,0),V(0,2.44,-.36),.37,skin)
		for _,side in {-1,1} do
			local cloth=name=="Shy One" and rgb(62,60,54) or dark:Lerp(void,.58)
			for j=1,4 do
				local x=j*.074*side
				local length=.52+.28*math.sin(13*j+side)
				tendon("Body",V(x,.48,-.22),V(1.34*x,-length,-.32),.153,cloth)
				tendon("Spine",V(side*.19,1.81,.05),V(side*(.33+j*.124),-.45-length,.47),.19,cloth)
			end
			tendon("Spine",V(side*.34,1.85,.02),V(side*.17,.25,-.28),.125,cloth)
			local hip="Leg"..side
			local arm="Arm"..side
			local hand="Hand"..side
			tendon("Spine",V(0,1.62,-.28),V(side*width,1.86,0),.18,skin)
			for j=1,5 do
				tendon("Spine",V(.05*side,1.74-j*.14,-.38),V(side*(.72-j*.047),1.58-j*.14,-.16),.085,skin:Lerp(dark,.32))
			end
			ellipsoid(hip,V(0,-.7,0),V(.374,1.81,.42),skin)
			ellipsoid(hip,V(0,-1.52,0),V(.32,.34,.33),dark)
			tendon("Shin"..side,V(0,0,0),V(0,-1.55,0),.245,skin)
			ellipsoid("Shin"..side,V(0,-1.53,-.19),V(.32,.27,.68),dark)
			ellipsoid(arm,V(0,0,0),V(.34,.37,.38),skin)
			tendon(arm,V(0,0,0),V(0,-1.95,0),.27,skin)
			ellipsoid(arm,V(0,-1.94,0),V(.268,.29,.27),dark)
			tendon(hand,V(0,0,0),V(0,-1.79,0),.242,skin)
			ellipsoid(hand,V(0,-1.83,0),V(.3,.48,.21),skin)
			for j=-2,2 do
				local endY=-2.65+math.abs(j)*.1
				local tip=V(j*.097,endY+.05*math.sin(side+j*4),-.14-.044*j)
				tendon(hand,V(j*.047,-1.96,0),tip,.065,skin)
				tendon(hand,tip,tip+V(-j*.022,-.13,-.15),.049,dark)
			end
		end
		ellipsoid("Face",V(0,.1,0),V(.84,1.09,.86),skin)
		ellipsoid("Face",V(0,-.13,-.12),V(.69,.78,.68),skin)
		ellipsoid("Face",V(0,-.29,-.44),V(.138,.343,.066),void)
		ellipsoid("Jaw",V(0,-.49,-.27),V(.46,.29,.36),skin)
		ellipsoid("Jaw",V(0,-.37,-.421),V(.16,.18,.061),void)
		for _,side in {-1,1} do
			ellipsoid("Face",V(side*.189,.044,-.405),V(.29,.176,.136),void,R(0,-side*.27,side*.16))
			if name~="Listener" and name~="Watcher" and name~="The Veil" and name~="Bell Porter" then
				ellipsoid("Face",V(side*.176,.05,-.464),V(.104,.094,.049),name=="Shadow" and bone or steel)
				ellipsoid("Face",V(side*.176,.05,-.488),V(.057,.076,.019),void)
				ellipsoid("Face",V(side*.176+.012,.066,-.5),V(.029,.032,.018),bone,nil,Enum.Material.Neon)
			end
			tendon("Face",V(side*.29,-.05,-.328),V(side*.19,-.38,-.333),.093,skin)
			if name=="Listener" then
				for j=1,3 do
					ellipsoid("Face",V(side*(.38+j*.065),.22,.04),V(.14,.83+j*.17,.49),j==2 and void or skin,R(.2,0,-side*.38))
				end
			elseif name=="Collector" then
				for j=0,2 do
					local start=V(side*(.15+j*.12),.41-j*.095,0)
					local tip=start+V(.17*side,.59-j*.05,.17)
					tendon("Face",start,tip,.084,brass)
					ellipsoid("Face",tip,V(.145,.145,.145),brass)
				end
				for j=1,5 do
					tendon("Spine",V(side*j*.11,1.7,-.38),V(side*j*.115,.5+j*.14,-.46),.034,brass)
					ellipsoid("Spine",V(side*j*.115,.5+j*.14,-.46),V(.1,.18,.08),brass)
				end
			elseif name=="Shy One" then
				for j=1,7 do
					tendon("Face",V(side*(.07+j*.037),.51,.02),V(side*(.27+j*.03),-.6-j*.096,.13-j*.05),.06,void)
				end
			elseif name=="Reflection" then
				for j=1,5 do
					ellipsoid("Face",V(side*(.11+j*.061),.14,-.35+j*.037),V(.095,1.4-j*.13,.21),steel,R(.12,0,-side*.18),Enum.Material.Metal)
				end
			elseif name=="Shadow" then
				for j=1,8 do tendon("Spine",V(side*.55,1.64,0),V(side*(.44+j*.09),-1.6+j*.27,.2+j*.13),.145,void) end
			elseif name=="Janitor" then
				ellipsoid("Face",V(side*.23,-.27,-.41),V(.33,.37,.31),steel)
				ellipsoid("Face",V(side*.23,-.27,-.55),V(.23,.23,.08),void)
				ellipsoid("Arm"..side,V(0,-.5,0),V(.48,1.39,.51),dark)
			elseif name=="Mimic" then
				tendon("Face",V(0,-.37,-.47),V(side*.33,-.105,-.36),.086,void)
			end
		end
		if name=="The Warden" then
			for i=-3,3 do
				local x=i*.19
				tendon("Face",V(x,.81,-.41),V(x,-.62,-.69),.087,brass)
			end
			for _,y in {-.57,.63} do ellipsoid("Face",V(0,y,-.09),V(1.59,.18,1.42),steel) end
			for _,side in {-1,1} do
				ellipsoid("Spine",V(side*.94,1.77,.14),V(1.38,1.31,1.54),steel)
				ellipsoid("Arm"..side,V(0,-.75,0),V(.83,1.94,.97),dark)
				ellipsoid("Shin"..side,V(0,-1.03,-.13),V(.76,.97,1.09),steel)
			end
			for i=1,5 do ellipsoid("Spine",V(0,i*.32,-.22),V(2.27,.42,1.14),dark) end
		elseif name=="The Runner" then
			for j=1,9 do
				tendon("Spine",V(0,j*.22,0),V(0,j*.24,.43+j*.084),.16,bone)
			end
			for _,side in {-1,1} do
				tendon("Face",V(.19*side,.17,-.28),V(.63*side,.91,-.83),.17,skin)
				tendon("Jaw",V(.31*side,0,0),V(.07*side,-.55,-.84),.124,dark)
				for j=1,4 do tendon("Arm"..side,V(side*.14,-.96,0),V(side*j*.14,-2.36,-.29*j),.082,bone) end
			end
		elseif name=="Bell Porter" then
			for j=0,5 do
				ellipsoid("Face",V(0,.69-j*.17,0),V(.63+j*.185,.43,.65+j*.17),brass,nil,Enum.Material.Metal)
			end
			ellipsoid("Jaw",V(0,-.58,0),V(.31,.44,.32),steel)
			for j=1,5 do
				ellipsoid("Spine",V(0,j*.31,-.42),V(.13,.13,.09),brass)
			end
			for _,side in {-1,1} do
				ellipsoid("Arm"..side,V(0,-.55,0),V(.48,1.46,.51),dark)
				ellipsoid("Arm"..side,V(0,-1.13,0),V(.45,.21,.49),brass)
			end
		elseif name=="The Veil" then
			for j=-9,9 do
				local x=j*.052
				tendon("Face",V(x,.52,-.19),V(x*1.52,-1.25-.27*math.cos(j),-.62),.13,skin)
				tendon("Body",V(x,.65,0),V(x*2,-2.62+.19*math.sin(j),.25),.21,dark)
			end
			for _,side in {-1,1} do
				ellipsoid("Face",V(.19*side,.02,-.52),V(.082,.043,.066),bone,nil,Enum.Material.Neon)
			end
		elseif name=="Watcher" then
			ellipsoid("Face",V(0,.07,-.38),V(1.05,.72,.24),void)
			ellipsoid("Face",V(0,.07,-.49),V(.69,.38,.085),bone)
			
		elseif name=="Janitor" then
			ellipsoid("Face",V(0,.44,0),V(1.16,.16,1.23),dark)
			ellipsoid("Face",V(0,.53,0),V(.95,.42,.95),dark)
			ellipsoid("Spine",V(0,.68,-.1),V(1.28,2.45,.95),dark)
		end
	end
		-- The mask and mandible move separately. Keep the bell and veil opaque.
	local predator=name=="The Runner" or name=="Shadow"
	local hidden=name=="Bell Porter" or name=="The Veil"
	local pale=skin:Lerp(bone,.25)
	local enamel=rgb(171,151,117)
	local grin=name=="Mimic" or name=="Shy One"
	local masked=name=="Janitor"
	local frozen=name=="Watcher"
	local quick=name=="The Runner" or name=="Spider"
	
	local function tooth(group,point,len,rot)
		ellipsoid(group,point,V(.038,len,.05),enamel,rot,Enum.Material.SmoothPlastic)
	end
	local uniform=name=="Bell Porter" or masked or name=="The Warden" or name=="Collector"
	local function details()
		if arthropod then
			for _,side in {-1,1} do
				ellipsoid("Face",V(.215*side,.02,-.31),V(.432,.431,.184),void,R(0,-side*.39,0),Enum.Material.SmoothPlastic)
				tendon("Jaw",V(side*.36,-.02,-.28),V(side*.41,-.36,-.58),.16,dark)
				tendon("Jaw",V(side*.41,-.36,-.58),V(side*.22,-.57,-.72),.076,enamel)
				for j=1,4 do
					local id=side.."/"..j
					ellipsoid("Hip"..id,V(.47*side,.38,0),V(.25,1.01,.26),dark,R(0,0,-.91*side))
					tendon("Calf"..id,V(side*.68,-1.47,0),V(side*.54,-1.59,-.19),.08,enamel)
				end
				for j=0,3 do
					tendon("Crown",V(0,(j-1)*.41,.03),V(side*(name=="Spider" and .43 or .31),(j-1)*.41-.19,-.2),.107,pale)
				end
			end
			return
		end
		local coat=name=="Bell Porter" and rgb(69,26,28) or name=="Collector" and rgb(32,42,37) or dark:Lerp(void,.28)
		if uniform then
			ellipsoid("Spine",V(0,.98,-.015),V(width*1.52,2.13,.91),coat,nil,Enum.Material.Fabric)
			ellipsoid("Body",V(0,.16,0),V(width*1.22,1.33,.82),coat,nil,Enum.Material.Fabric)
		end
		if name=="Bell Porter" then
			ellipsoid("Face",V(0,-.209,0),V(1.59,.138,1.58),dark,nil,Enum.Material.Metal)
			ellipsoid("Face",V(0,.392,0),V(1.02,.089,1),steel,nil,Enum.Material.Metal)
			ellipsoid("Face",V(0,.9,0),V(.23,.229,.23),dark)
			for i=-3,3 do
				local a=i*.383
				ellipsoid("Face",V(.649*math.sin(a),.018,-.649*math.cos(a)),V(.091,.09,.089),void)
			end
		end
		-- Asymmetric sockets, temples, neck cords and articulated forearms.
		for _,s in {-1,1} do
			if uniform then
				local bulk=name=="The Warden" and .62 or .43
				ellipsoid("Hand"..s,V(0,-.77,0),V(bulk,1.89,bulk),coat,nil,Enum.Material.Fabric)
				ellipsoid("Hand"..s,V(0,-1.47,0),V(bulk,.14,bulk),masked and void or brass)
				ellipsoid("Leg"..s,V(0,-.8,0),V(bulk,1.96,bulk),coat,nil,Enum.Material.Fabric)
				ellipsoid("Shin"..s,V(0,-.82,0),V(bulk*.83,1.76,bulk*.92),coat)
				ellipsoid("Shin"..s,V(0,-1.44,-.18),V(.44,.427,.79),void,nil,Enum.Material.Leather)
				for k=1,3 do
					local start=V(s*k*.155,.52,.09)
					tendon("Body",start,V(s*k*.23,-1.07-.38*math.sin(k*7+s),.48),.43,coat)
				end
			end
			tendon("Spine",V(s*.46,1.76,-.22),V(s*.14,2.52,-.43),.12,dark)
			ellipsoid("Arm"..s,V(s*.023,-.63,-.04),V(.34,1.16,.33),skin)
			ellipsoid("Hand"..s,V(-s*.024,-.48,.028),V(.279,1.03,.28),dark)
			ellipsoid("Shin"..s,V(.018*s,-.48,.072),V(.295,.92,.324),dark)
			tendon("Hand"..s,V(-s*.11,-1.74,0),V(-s*.29,-2.16,-.18),.107,skin)
			if not hidden then
				ellipsoid("Face",V(s*.232,-.114,-.328),V(.267,.195,.181),pale,R(0,-s*.4,s*.37))
				tendon("Face",V(s*.035,.144,-.41),V(s*.36,.18+.037*s,-.276),.122,skin)
				ellipsoid("Face",V(s*.351,.01,-.19),V(.126,.45,.245),dark,R(.38,0,-s*.17))
				if not masked then
					tendon("Jaw",V(s*.267,-.177,-.23),V(s*.153,-.533,-.374),.128,skin)
					tendon("Face",V(s*.079,-.118,-.437),V(s*.232,-.305,-.365),.036,dark)
				end
				if name=="Shy One" or name=="Mimic" or name=="The Warden" then
					for j=1,3 do
						local x=s*(.11+j*.045)
						tendon("Face",V(x,.035,-.44+j*.009),V(x+.016*s,-.13-.046*j,-.433+j*.012),.023,dark)
					end
				end
			end
			if name=="The Warden" then
				ellipsoid("Spine",V(.9*s,1.71,-.56),V(.86,.95,.27),dark,R(.15,0,s*.14),Enum.Material.DiamondPlate)
				for j=0,2 do ellipsoid("Spine",V(s*(.68+j*.21),1.85,-.705),V(.098,.096,.082),brass,nil,Enum.Material.Metal) end
			elseif name=="Bell Porter" or masked then
				tendon("Spine",V(s*width*.72,1.89,-.21),V(0,.92,-.59),.17,dark)
				ellipsoid("Spine",V(s*.76,1.9,-.08),V(.77,.21,.65),name=="Bell Porter" and brass or dark)
			elseif name=="The Veil" then
				for j=1,4 do tendon("Drape",V(s*(.2+.07*j),.34,-.24),V(s*(.52+.08*j),-1.6-.23*j,.17),.103,pale) end
			elseif name=="Shadow" then
				for j=1,4 do tendon("Drape",V(s*.27,.12,0),V(s*(.4+j*.13),-.6-j*.35,.46*j),.11,void) end
			elseif name=="Reflection" then
				for j=1,4 do ellipsoid("Spine",V(s*j*.14,1.15,-.4+.017*j),V(.157,1.38-.12*j,.111),steel,R(0,.21*j,-.21*s),Enum.Material.Metal) end
			end
		end
		if hidden or masked then return end
		if grin then
			for _,side in {-1,1} do
				tendon("Face",V(0,-.264,-.48),V(side*.303,-.11,-.376),.104,void)
				tendon("Jaw",V(0,-.393,-.443),V(side*.282,-.286,-.365),.122,void)
			end
		end
		ellipsoid("Face",V(0,-.071,-.44),V(.106,.214,.10),dark,R(.18,0,0))
		local span=grin and .297 or predator and .234 or .161
		ellipsoid("Face",V(0,-.334,-.435),V(span*1.94,.288,.13),void)
		ellipsoid("Jaw",V(0,-.318,-.419),V(span*1.83,.396,.125),void)
		for j=-4,4 do
			local f=j/4
			local x=f*span
			local y=(grin and .151 or .047)*f*f
			local z=-.505+f*f*(grin and .1 or .044)
			local len=(predator and .135 or .074)+.021*math.sin(14*j+.7)
			tooth("Face",V(x,-.238+y,z),len,R(.17,0,-.18*f))
			tooth("Jaw",V(x*.88,-.457+y*.48,z+.009),len*.79,R(-.15,0,.24*f))
		end
		if frozen then
			ellipsoid("Iris",V(0,.07,-.553),V(.31,.345,.056),rgb(122,82,37))
			ellipsoid("Iris",V(0,.07,-.584),V(.102,.299,.033),void)
			ellipsoid("Iris",V(.06,.16,-.605),V(.041,.045,.02),bone,nil,Enum.Material.Neon)
		end
	end
	details()

	model.Parent=workspace
	local speaker=Instance.new("AudioEmitter")
	speaker:SetDistanceAttenuation({[0]=1,[8]=.72,[22]=.2,[42]=0})
	speaker.Parent=parts[1]
	local function sound(asset,rate,volume)
		local player=Instance.new("AudioPlayer")
		player.Asset=asset
		player.PlaybackSpeed=rate
		player.Volume=volume
		player.Parent=speaker
		local wire=Instance.new("Wire")
		wire.SourceInstance=player
		wire.TargetInstance=speaker
		wire.Parent=player
		return player
	end
	local call=sound("rbxassetid://"..profile[5],profile[6],.14)
	local breath=sound("rbxassetid://79985088396957",profile[6]*.91,.068)
	local foot=sound("rbxasset://sounds/action_footsteps_plastic.mp3",.47+profile[2]*.033,.086)
	local heavy=name=="The Warden" or name=="Bell Porter" or name=="Collector"
	local cf=root.CFrame
	local phase,weight,rage,clock,stepAt,breathAt,impact,alert=0,0,0,0,0,1,0,0
	local lastState=""
	local function animate(dt,volume)
		clock+=dt
		local state=root:GetAttribute("Motion") or "Idle"
		local moving=state=="Hunt" or state=="Patrol"
		local blend=1-math.exp(-dt*12)
		bend+=((root:GetAttribute("Low") and 1 or 0)-bend)*(1-math.exp(-dt*11))
		push+=((root:GetAttribute("Push") and 1 or 0)-push)*(1-math.exp(-dt*9))
		local previous=cf.Position
		cf=cf:Lerp(root.CFrame,blend)
		local travel=math.min((cf.Position-previous).Magnitude,dt*22)
		if state~=lastState then
			if state=="Detect" then alert=1 call.Volume=.15*volume call:Play() end
			if state=="Strike" then impact=1 end
			lastState=state
		end
		impact=math.max(0,impact-dt*2.35)
		alert=math.max(0,alert-dt*1.5)
		local strike=math.sin(impact*math.pi)
		local startle=math.sin(alert*math.pi)
		weight+=((moving and 1 or 0)-weight)*blend
		rage+=((state=="Hunt" and 1 or 0)-rage)*blend
		phase+=travel*style[1]*1.17
		if moving and phase>stepAt then
			stepAt=phase+math.pi
			foot.PlaybackSpeed=(heavy and .49 or .76)+rage*.22
			foot.Volume=(heavy and .21 or .085)*volume
			local cam=workspace.CurrentCamera
			if heavy and cam and travel>.02 then
				local distance=(cam.CFrame.Position-cf.Position).Magnitude
				if distance<24 then
					local p=game.Players.LocalPlayer
					p:SetAttribute("StepStrength",(1-distance/24)^2*(name=="The Warden" and 1 or .59))
					p:SetAttribute("StepClock",os.clock())
				end
			end
			foot.TimePosition=0 foot:Play()
		end
		if clock>breathAt then
			breathAt=clock+5.4-rage*1.4
			breath.Volume=.062*volume breath:Play()
		end
		local sway=math.sin(phase)*weight*style[5]
		if name=="The Veil" then sway*=.08 end
		if name=="Watcher" and not moving then sway=0 end
		local inhale=name=='Watcher' and 0 or math.sin(clock*2.4*style[1])
		if name=="The Veil" then cf=cf*C(0,math.sin(clock*2)*dt*.15,0) end
		local body=cf*C(0,arthropod and .16-.11*bend or .31-.55*bend+.04*inhale+.08*math.abs(sway),-.46*strike)
		place("Body",body)
		local face
		if arthropod then
			local lift=(name=="Spider" and 2.71 or 2.68)-1.12*bend
			face=body*C(0,lift+.09*inhale,-.57-.4*push)*R(.18*startle+.23*bend,style[4]*push,.13*sway)
			place("Crown",body*C(0,lift*.5,-.35)*R(-.12-.13*bend,0,.09*sway))
			for _,side in {-1,1} do
				for j=1,4 do
					local id=side.."/"..j
					local angle=math.sin(phase+(name=="Crawler" and j*1.55 or j*math.pi)+side*1.57)*weight
					local hip=body*C(.3*side,0,(j-1)*.39)*R(0,side*(2.5-j)*.37+angle*.29,side*(.14*angle+.3*strike+(j==1 and .57*push or -.12*bend)))
					place("Hip"..id,hip)
					place("Calf"..id,hip*C(side*1.03,.82,0)*R(0,0,side*(.13*angle+.29*math.max(0,angle))))
				end
			end
		else
			local breathRoll=(heavy and .034 or .017)*inhale
			local spine=body*C(.041*sway,.028*inhale,0)*R(breathRoll,0,0)*R(-profile[4]-.31*rage-.42*strike+.23*startle-bend*style[2]+bend*profile[4]*.81,.14*sway+style[4]*push,.057*sway)
			place("Spine",spine)
			local tilt=name=="The Warden" and .06*inhale or name=="The Runner" and math.sin(phase)*.34 or name=="Listener" and .54 or name=="Mimic" and -.46 or name=="Shy One" and .37 or .12
			face=spine*C(0,2.55,-.44)*R(profile[4]+.3*rage+.28*startle+.31*bend,(frozen and 0 or math.sin(clock*1.32)*.085*(1-rage)),tilt+.09*inhale)
			for _,side in {-1,1} do
				local stride=sway*side
				local knee=math.max(0,-math.cos(phase)*side)*weight
				local hip=body*C(.235*side,0,0)*R(.52*stride+.21*knee+.57*bend,0,side*.056)
				place("Leg"..side,hip)
				place("Shin"..side,hip*C(0,-1.52,0)*R(-.66*knee-1.11*bend,0,0))
				local reach=1.36*strike+.56*startle+.41*rage
				if name=="Shy One" then reach+=.82*startle-.13*side end
				if name=="Reflection" then reach+=.47*math.sin(clock*1.6) end
				if name=="Collector" then reach+=side*.37 end
				if name=="The Runner" then reach+=.63*stride+.58 end
				if name=="The Warden" then reach-=.41+.22*stride end
				if name=="Bell Porter" then reach+=.62*math.abs(sway) end
				if name=="The Veil" then reach+=1.02+.13*inhale end
				reach+=push*(side==style[3] and 1.57 or .53)+.27*bend
				local lag=math.sin(phase-.54)*weight*side
				if name=="Shy One" then reach+=.58*(1-rage)*(1-push) end
				if name=="Shadow" then reach+=.22*math.sin(clock*3+side) end
				local arm=spine*C(width*side,1.79+.076*lag+.046*inhale,-.092*stride)*R(profile[4]-.4*stride+reach,0,side*(.16+.38*startle))
				place("Arm"..side,arm)
				place("Hand"..side,arm*C(0,-1.95,0)*R(.22+.27*rage+.12*inhale-.18*lag+(name=="Shy One" and 1.24*(1-push)*(1-rage) or 0),0,-side*.18))
			end
		end
		local focus=math.clamp(rage+startle+strike,0,1)
		local scan=math.noise(clock*.63,profile[2],.37)
		local tremor=math.noise(clock*(quick and 16 or 9),.77,profile[3])*(quick and .12 or heavy and .019 or .055)
		local snap=math.sin(clock*1.72+width*4)
		local listen=math.tanh(snap*6)*(name=="Listener" and .42 or name=="Mimic" and .26 or .109)
		local turn=(listen+scan*.41)*(1-focus*.91)
		if frozen then turn=0 tremor=0 end
		face*=R(tremor+.12*startle-.064*strike,turn,tremor*.77+turn*.47)
		place("Face",face)
		if groups.Drape then place("Drape",face*R(-.12*weight+.053*inhale,scan*.23,-.074*sway)) end
		if groups.Iris then
			local cam=workspace.CurrentCamera
			local dir=face:PointToObjectSpace(cam.CFrame.Position)
			local norm=math.max(.1,dir.Magnitude)
			place("Iris",face*C(.16*dir.X/norm,.042*dir.Y/norm,0))
		end
		local gape=(predator and .096 or .041)*rage+.19*startle+.16*strike+.032*inhale+tremor*.32
		if name=="Mimic" then gape+=.055*math.max(0,math.sin(clock*9))*focus end
		if frozen then gape=.13*strike end
		if name=="Bell Porter" then
			place("Jaw",face*R(.31*sway,0,.32*inhale))
		else
			place("Jaw",face*C(0,-.116-gape*.62,-.166)*R(-gape*.87,0,tremor*.47)*C(0,.116,.166))
		end
		local center=cf.Position
		local lift=arthropod and 0 or (scale-1)*2.9
		for i,frame in frames do
			frames[i]=frame+(frame.Position-center)*(scale-1)+V(0,lift,0)
		end
		workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
	end
	active[root]={model=model,animate=animate}
	animate(0,0)
end
local function remove(root)
	local entry=active[root]
	if entry then entry.model:Destroy() active[root]=nil end
end
Collection:GetInstanceAddedSignal("MeridianCreature"):Connect(build)
Collection:GetInstanceRemovedSignal("MeridianCreature"):Connect(remove)
for _,root in Collection:GetTagged("MeridianCreature") do build(root) end
RunService.RenderStepped:Connect(function(dt)
	local camera=workspace.CurrentCamera
	if not camera then return end
	local volume=game.Players.LocalPlayer:GetAttribute("MeridianVolume") or .7
	local low=game.Players.LocalPlayer:GetAttribute("SimpleMirror")
	for root,entry in active do
		local distance=(camera.CFrame.Position-root.Position).Magnitude
		entry.elapsed=(entry.elapsed or 0)+dt
		if entry.visible~=(distance<95) then
			entry.visible=distance<95
			entry.model.Parent=entry.visible and workspace or nil
		end
		local _,onScreen=camera:WorldToViewportPoint(root.Position)
		local interval=distance<35 and (low and .033 or .015) or (low and .1 or .065)
		if not onScreen and distance>12 then interval=.2 end
		if distance<95 and entry.elapsed>=interval then
			entry.animate(entry.elapsed,volume)
			entry.elapsed=0
		end
	end
end)