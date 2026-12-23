local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local UserInputService=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local SocialService=game:GetService("SocialService")
local Lighting=game:GetService("Lighting")
local UI={}
local ink=Color3.fromRGB(15,22,22)
local panelCol=Color3.fromRGB(24,34,32)
local lineCol=Color3.fromRGB(71,88,81)
local paper=Color3.fromRGB(234,221,192)
local pale=Color3.fromRGB(162,183,170)
local mint=Color3.fromRGB(125,224,190)
local rust=Color3.fromRGB(232,119,102)
local modes={"Easy","Normal","Hard","Nightmare","Endless"}
local products={
	light={"Фонарь",12,"Обычный луч"},pro={"Мощный фонарь",29,"Дальний луч, меньше расход"},
	battery={"Батарея",6,"+48% заряда"},med={"Аптечка",11,"+45 HP"},
	smoke={"Дымовая капсула",10,"Скрывает след на 8 секунд"},stun={"Импульсник",19,"Останавливает существ рядом на 3 секунды"},
	flare={"Световая приманка",9,"Отвлекает на свет"},chime={"Звуковая приманка",8,"Отвлекает на звук"},
	sensor={"Датчик движения",14,"Показывает ближайшую угрозу"},analyzer={"Детектор аномалий",13,"Определяет правило этажа"},
	slots={"Подсумок",21,"Два дополнительных места"},
}
local function make(class,parent,properties)
	local x=Instance.new(class)
	for k,v in properties or {} do x[k]=v end
	x.Parent=parent return x
end
local function rect(parent,name,size,pos,bg)
	return make("Frame",parent,{Name=name,Size=size,Position=pos,BorderSizePixel=0,BackgroundColor3=bg or panelCol})
end
local function stroke(x,col)
	make("UIStroke",x,{Color=col or lineCol,Thickness=1,Transparency=.17})
end
local function label(parent,text,size,pos,font,col,align)
	return make("TextLabel",parent,{Name="Label",Size=size,Position=pos,BackgroundTransparency=1,Text=text,
		Font=font or Enum.Font.GothamMedium,TextColor3=col or paper,TextSize=14,
		TextXAlignment=align or Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
end
local function button(parent,text,size,pos,callback)
	local b=make("TextButton",parent,{Name=text,Size=size,Position=pos,Text=text,TextSize=13,TextColor3=paper,
		Font=Enum.Font.GothamBold,BackgroundColor3=panelCol,BorderSizePixel=0,AutoButtonColor=true,Selectable=true})
	stroke(b)
	if callback then b.Activated:Connect(callback) end
	return b
end
local function joinKeys(map)
	local out={} for k in map or {} do table.insert(out,k) end table.sort(out) return out
end
function UI.start(Audio)
	local p=Players.LocalPlayer
	local remote=ReplicatedStorage:WaitForChild("MeridianBus")
	local gui=make("ScreenGui",p:WaitForChild("PlayerGui"),{Name="Meridian Interface",ResetOnSpawn=false,DisplayOrder=12,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
	local opening=p.PlayerGui:FindFirstChild("Meridian Opening")
	if opening then
		gui.Enabled=false
		opening.Destroying:Once(function() gui.Enabled=true end)
	end
	local s={view="waiting"}
	local settings={volume=.7,music=.52,shake=.7,shock=.65,quality=3,brightness=1,sensitivity=.5}
	local audio=Audio.new(gui)
	local function send(cmd,value) remote:FireServer(cmd,value) end
	local function inRun() return s.view~="lobby" and s.view~="waiting" and s.view~="results" end

	local fade=rect(gui,"Atmosphere",UDim2.fromScale(1,1),UDim2.fromScale(0,0),rust)
	fade.BackgroundTransparency=1 fade.ZIndex=0
	local title=rect(gui,"Title",UDim2.fromOffset(318,92),UDim2.fromOffset(22,20),ink) stroke(title)
	rect(title,"Accent",UDim2.new(0,3,1,0),UDim2.fromOffset(0,0),mint)
	local subtitle=label(title,"M E R I D I A N   H O T E L",UDim2.new(1,-29,0,19),UDim2.fromOffset(15,7),Enum.Font.GothamBold,mint)
	subtitle.TextSize=11
	local headline=label(title,"THE LAST ELEVATOR",UDim2.new(1,-28,0,29),UDim2.fromOffset(15,27),Enum.Font.GothamBlack)
	headline.TextSize=22
	local detail=label(title,"",UDim2.new(1,-28,0,22),UDim2.fromOffset(15,61),nil,pale)
	detail.TextSize=12
	local teamBox=rect(gui,"Team",UDim2.fromOffset(243,96),UDim2.new(1,-22,0,20),ink)
	teamBox.AnchorPoint=Vector2.new(1,0) stroke(teamBox)
	local team=label(teamBox,"",UDim2.new(1,-24,1,-14),UDim2.fromOffset(12,7),nil,pale)
	team.TextSize=12
	team.TextYAlignment=Enum.TextYAlignment.Top team.TextTruncate=Enum.TextTruncate.None
	local status=rect(gui,"Player status",UDim2.fromOffset(254,102),UDim2.new(0,22,1,-22),ink)
	status.AnchorPoint=Vector2.new(0,1) stroke(status)
	local function bar(y,name,tint)
		local l=label(status,name,UDim2.fromOffset(91,16),UDim2.fromOffset(12,y-8),Enum.Font.GothamBold,pale)
		l.TextSize=10
		local back=rect(status,name,UDim2.fromOffset(115,4),UDim2.fromOffset(98,y-1),lineCol)
		local fill=rect(back,"Fill",UDim2.fromScale(1,1),UDim2.fromOffset(0,0),tint)
		local n=label(status,"100",UDim2.fromOffset(27,16),UDim2.fromOffset(219,y-8),nil,pale)
		n.TextSize=10
		return function(value)
			fill.Size=UDim2.fromScale(math.clamp(value/100,0,1),1) n.Text=tostring(math.floor(value))
		end
	end
	local hp=bar(19,"ЗДОРОВЬЕ",rust)
	local stamina=bar(37,"ВЫНОСЛИВОСТЬ",mint)
	local charge=bar(55,"ФОНАРЬ",paper)
	local wallet=label(status,"",UDim2.fromOffset(225,26),UDim2.fromOffset(12,68),Enum.Font.GothamBold,mint)
	wallet.TextSize=11

	local toast=label(gui,"",UDim2.new(.87,0,0,47),UDim2.new(.5,0,.72,0),Enum.Font.GothamBold,paper,Enum.TextXAlignment.Center)
	toast.AnchorPoint=Vector2.new(.5,.5) toast.TextSize=17
	toast.TextStrokeTransparency=.48 toast.ZIndex=30 toast.TextWrapped=true toast.TextTruncate=Enum.TextTruncate.None
	local toastVersion=0
	local function note(text,col)
		toastVersion+=1 local version=toastVersion
		toast.Text=text toast.TextColor3=col or paper
		task.delay(3.8,function() if toastVersion==version then toast.Text="" end end)
	end
	local objective=rect(gui,"Assignment",UDim2.fromOffset(486,48),UDim2.new(.5,0,0,20),ink)
	objective.AnchorPoint=Vector2.new(.5,0) stroke(objective)
	local taskText=label(objective,"",UDim2.new(1,-24,1,-6),UDim2.fromOffset(12,3),Enum.Font.GothamBold,paper,Enum.TextXAlignment.Center)
	taskText.TextWrapped=true taskText.TextTruncate=Enum.TextTruncate.None taskText.TextSize=12
	objective.BackgroundTransparency=.24

	local overlay=rect(gui,"Menu",UDim2.fromOffset(440,495),UDim2.fromScale(.5,.5),ink)
	overlay.AnchorPoint=Vector2.new(.5,.5) overlay.ZIndex=12 overlay.Visible=false stroke(overlay)
	local caption=label(overlay,"",UDim2.new(1,-87,0,42),UDim2.fromOffset(18,9),Enum.Font.GothamBlack)
	caption.TextSize=21
	local kind,selected,signature,last,payload
	local pg=p.PlayerGui
	local drag
	local release=make("TextButton",gui,{Name="Pointer",Text="",Size=UDim2.fromOffset(1,1),BackgroundTransparency=1,Modal=true,Visible=false,Selectable=false})
	p.CameraMinZoomDistance=.5 p.CameraMaxZoomDistance=.5
	p.CameraMode=Enum.CameraMode.LockFirstPerson
	local function modal(open)
		local free=open or UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) or GuiService.MenuIsOpen
		release.Visible=free
		if UserInputService.MouseEnabled and not UserInputService:GetFocusedTextBox() and not GuiService.MenuIsOpen then
			UserInputService.MouseIconEnabled=free
			UserInputService.MouseBehavior=free and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter
		end
	end
	RunService:BindToRenderStep("MeridianPointer",Enum.RenderPriority.Camera.Value+3,function()
		if gui.Enabled then modal(kind~=nil) end
	end)
	local colors=setmetatable({},{__mode="k"})
	local function tone(v)
		if v:IsA("TextLabel") or v:IsA("TextButton") then
			colors[v]=colors[v] or v.TextColor3
			v.TextColor3=Color3.new():Lerp(colors[v],.44+.56*settings.brightness)
		end
	end
	gui.DescendantAdded:Connect(tone)
	local function apply()
		if UserInputService.MouseEnabled then UserInputService.MouseDeltaSensitivity=.1+1.8*settings.sensitivity end
		local bloom=Lighting:FindFirstChild("LiftBloom")
		if bloom then bloom.Enabled=settings.quality>=2 end
		p:SetAttribute("MeridianVolume",settings.volume)
		for _,v in gui:GetDescendants() do tone(v) end
	end
	local rev=0
	local function changed()
		apply()
		rev+=1
		local id=rev
		task.delay(.28,function() if id==rev then send("preferences",settings) end end)
	end
	local close=button(overlay,"X",UDim2.fromOffset(36,34),UDim2.new(1,-49,0,13),function()
		if kind=="result" then return end
		kind=nil overlay.Visible=false GuiService.SelectedObject=nil modal(false)
	end)
	local body=make("ScrollingFrame",overlay,{Name="Contents",Position=UDim2.fromOffset(15,63),Size=UDim2.new(1,-30,1,-78),
		BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=mint,
		CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y})
	make("UIListLayout",body,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
	local order=0
	local function item(text,callback)
		order+=1
		local v
		if callback then v=button(body,text,UDim2.new(1,-8,0,38),UDim2.new(),callback)
		else
			v=label(body,text,UDim2.new(1,-12,0,38),UDim2.new(),nil,pale)
			v.TextWrapped=true v.TextTruncate=Enum.TextTruncate.None
		end
		v.LayoutOrder=order return v
	end
	local function stopDrag()
		drag=nil body.ScrollingEnabled=true
	end
	UserInputService.InputChanged:Connect(function(i)
		if not drag then return end
		if not drag.bar.Parent or kind~="settings" then stopDrag() return end
		if i==drag.input or (drag.mouse and i.UserInputType==Enum.UserInputType.MouseMovement) then drag.move(i.Position.X) end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if drag and (i==drag.input or (drag.mouse and i.UserInputType==Enum.UserInputType.MouseButton1)) then stopDrag() end
	end)
	UserInputService.WindowFocusReleased:Connect(stopDrag)
	local function slider(title,key)
		order+=1
		local row=rect(body,key,UDim2.new(1,-9,0,50),UDim2.new(),panelCol)
		row.LayoutOrder=order row.BackgroundTransparency=.24
		label(row,title,UDim2.new(1,-86,0,24),UDim2.fromOffset(11,2))
		local pct=label(row,"",UDim2.fromOffset(61,24),UDim2.new(1,-72,0,2),Enum.Font.GothamBold,mint,Enum.TextXAlignment.Right)
		local hit=make("TextButton",row,{Name="Drag",Text="",Size=UDim2.new(1,-28,0,27),Position=UDim2.fromOffset(14,22),BackgroundTransparency=1})
		local bar=rect(hit,"Track",UDim2.new(1,0,0,4),UDim2.new(0,0,.5,-2),lineCol)
		local fill=rect(bar,"Value",UDim2.new(),UDim2.new(),mint)
		local knob=rect(fill,"Grip",UDim2.fromOffset(14,14),UDim2.new(1,-7,.5,-7),paper)
		make("UICorner",knob,{CornerRadius=UDim.new(1,0)})
		local function set(v,write)
			v=math.clamp(math.round(v*100)/100,0,1)
			pct.Text=math.round(v*100).."%"
			TweenService:Create(fill,TweenInfo.new(.065),{Size=UDim2.fromScale(v,1)}):Play()
			if write and settings[key]~=v then settings[key]=v changed() end
		end
		set(settings[key])
		hit.InputBegan:Connect(function(i)
			local mouse=i.UserInputType==Enum.UserInputType.MouseButton1
			if not mouse and i.UserInputType~=Enum.UserInputType.Touch then return end
			body.ScrollingEnabled=false
			drag={bar=hit,input=i,mouse=mouse,move=function(x) set((x-hit.AbsolutePosition.X)/math.max(1,hit.AbsoluteSize.X),true) end}
			drag.move(i.Position.X)
		end)
		hit.Activated:Connect(function(i)
			if i and i.KeyCode==Enum.KeyCode.ButtonA then set(settings[key]>=1 and 0 or settings[key]+.05,true) end
		end)
	end
	local function menuKey()
		if kind=="rooms" then
			local room=s.rooms and s.rooms[selected]
			return s.view..tostring(s.room)..tostring(selected)..(room and table.concat(room.people,",")..room.mode..tostring(room.private)..tostring(room.countdown)..tostring(room.launching) or "")
		elseif kind=="inventory" then
			local keys={}
			for _,k in joinKeys(s.items) do table.insert(keys,k..s.items[k]) end
			return table.concat(keys,",").."/"..tostring(s.slots)..tostring(s.skin)
		elseif kind=="shop" then return tostring(s.coins)..s.view..table.concat(joinKeys(s.goods),",")
		elseif kind=="profile" then local pr=s.profile or {} return tostring(pr.xp)..tostring(pr.marks)..table.concat(joinKeys(pr.skins),",")
		elseif kind=="settings" then return "settings"
		end
		return kind
	end
	local function draw(force)
		if not kind then return end
		local nextKey=menuKey()
		if not force and last==kind and signature==nextKey then return end
		local selectedObject=GuiService.SelectedObject
		local previous=selectedObject and selectedObject:IsDescendantOf(body) and selectedObject.LayoutOrder
		last=kind signature=nextKey
		for _,x in body:GetChildren() do if x:IsA("GuiObject") then x:Destroy() end end
		order=0
		overlay.Visible=true close.Visible=kind~="result"
		if kind=="rooms" then
			caption.Text=selected and "КОМНАТА 0"..selected or "КОМНАТЫ"
			local r=s.rooms and s.rooms[selected]
			if not r then
				for i=1,3 do
					local room=s.rooms and s.rooms[i]
					item("КОМНАТА 0"..i.."    "..(room and (room.count.."/4 · "..(room.private and "Закрыта" or room.mode)) or ""),function()
						selected=i draw(true)
					end)
				end
			else
				item(r.mode.."   /   "..r.count.."/4   /   "..(r.private and "Закрыта" or "Открыта"))
				item(#r.people>0 and table.concat(r.people,"  ·  ") or "Ожидает команду")
				if r.launching then item("Отправление…")
				elseif s.room==selected then
					if r.countdown then item("Отправление через "..r.countdown.." сек.") end
					if r.host then
						item("Сложность · "..r.mode,function()
							local i=table.find(modes,r.mode) or 1 send("difficulty",modes[i%#modes+1])
						end)
						item(r.private and "Открыть доступ" or "Закрыть доступ",function() send("privacy") end)
						item("Пригласить друзей",function() send("invite") end)
					end
					item("Открыть двери для выхода",function()
						send("leave")
						kind=nil overlay.Visible=false modal(false)
					end)
				elseif not r.private and r.count<4 then
					item("Подойдите к лифту 0"..selected.." и войдите в кабину")
				end
				item("Все комнаты",function() selected=nil draw(true) end)
			end
		elseif kind=="inventory" then
			caption.Text="ИНВЕНТАРЬ"
			local keys=joinKeys(s.items)
			local total=0 for _,k in keys do total+=s.items[k] end
			item(total.." / "..(s.slots or 0).." мест")
			for _,k in keys do
				local v=products[k]
				if v then item(v[1].."  ×"..s.items[k].."  ·  "..v[3],function() send("use",k) end) end
			end
			item("Луч · стандартный",function() send("skin","default") end)
			item("Луч · янтарь",function() send("skin","amber") end)
			item("Луч · лёд",function() send("skin","ice") end)
		elseif kind=="shop" then
			caption.Text="НОЧНАЯ ЛАВКА"
			item("Монеты забега   "..(s.coins or 0))
			for _,k in joinKeys(s.goods) do
				local v=products[k]
				item(v[1].."   "..v[2].." ◈   ·   "..v[3],function() send("buy",k) end)
			end
		elseif kind=="profile" then
			local pr=s.profile or {}
			caption.Text="АРХИВ ГОСТЯ"
			item(("Уровень %s · %s XP · %s жетонов"):format(pr.level or 1,pr.xp or 0,pr.marks or 0))
			item(("Забеги %s · Победы %s · Рекорд %s"):format(pr.runs or 0,pr.wins or 0,pr.best or 0))
			item("Достижения · "..((pr.best or 0)>=1 and "Первый спуск" or "Первый спуск закрыт").." / "..((pr.wins or 0)>0 and "Рассвет" or "Рассвет закрыт"))
			item("Существа · "..table.concat(joinKeys(pr.seen),", "))
			item("Записки · "..table.concat(joinKeys(pr.notes),", "))
			item("Концовки · "..table.concat(joinKeys(pr.endings),", "))
			item((pr.skins and pr.skins.amber) and "Янтарный луч открыт" or "Янтарный луч · 35 жетонов",function() send("cosmetic","amber") end)
			item((pr.skins and pr.skins.ice) and "Ледяной луч открыт" or "Ледяной луч · 60 жетонов",function() send("cosmetic","ice") end)
		elseif kind=="settings" then
			caption.Text="НАСТРОЙКИ"
			stopDrag()
			slider("Общая громкость","volume")
			slider("Музыка в холле","music")
			slider("Чувствительность мыши","sensitivity")
			slider("Тряска камеры","shake")
			slider("Эффекты страха","shock")
			slider("Яркость интерфейса","brightness")
			local levels={"Низкое","Среднее","Высокое"}
			item("Эффекты   ·   "..levels[settings.quality],function()
				settings.quality=settings.quality%3+1 changed() draw(true)
			end)
		elseif kind=="help" then
			caption.Text="ПАМЯТКА"
			item("Войдите в лифт. До отправления 30 секунд, при полной кабине — 5. Для выхода подойдите к дверям.")
			item("Подбирайте предметы и разгружайте их в общую тележку. После задания вся команда возвращается к пульту.")
			item("E / X · взаимодействие   |   F / LB · фонарь   |   Shift / L3 · бег   |   Tab / Y · инвентарь")
			item("На сенсорном экране используйте кнопки управления. Читайте красные предупреждения.")
			item("При ранении товарищ может поднять вас. В шкафах можно переждать погоню.")
		elseif kind=="result" then
			caption.Text=payload.ending
			item("Пройдено этажей: "..payload.floors)
			item("Сложность: "..payload.difficulty)
			item("Вернуться в холл",function() send("return") end)
		end
		if UserInputService.PreferredInput==Enum.PreferredInput.Gamepad then
			local first
			for _,v in body:GetChildren() do
				if v:IsA("TextButton") then
					first=first or v
					if v.LayoutOrder==previous then first=v break end
				end
			end
			GuiService.SelectedObject=first or (close.Visible and close or nil)
		end
	end
	local function restore()
		local raw=p:GetAttribute("MeridianPreferences")
		if not raw or rev>0 then return end
		for k,v in game:GetService("HttpService"):JSONDecode(raw) do if settings[k] then settings[k]=v end end
		apply()
		if kind=="settings" then draw(true) end
	end
	p:GetAttributeChangedSignal("MeridianPreferences"):Connect(restore)
	restore()
	local function open(value,roomId)
		stopDrag()
		overlay.BackgroundTransparency=.42
		TweenService:Create(overlay,TweenInfo.new(.21),{BackgroundTransparency=.075}):Play()
		kind=value selected=roomId body.CanvasPosition=Vector2.zero
		draw(true) modal(true)
	end
	local nav=rect(gui,"Controls",UDim2.fromOffset(360,35),UDim2.new(1,-22,1,-22),ink)
	nav.AnchorPoint=Vector2.new(1,1) nav.BackgroundTransparency=1
	local toggleBag=function()
		if not inRun() then return end
		if kind=="inventory" then kind=nil overlay.Visible=false GuiService.SelectedObject=nil modal(false)
		else open("inventory") end
	end
	local lobbyButtons={
		button(nav,"КОМНАТЫ",UDim2.fromOffset(92,35),UDim2.fromOffset(0,0),function() open("rooms",s.room) end),
		button(nav,"АРХИВ",UDim2.fromOffset(72,35),UDim2.fromOffset(98,0),function() open("profile") end),
		button(nav,"ПАМЯТКА",UDim2.fromOffset(82,35),UDim2.fromOffset(176,0),function() open("help") end),
	}
	local bag=button(nav,"ИНВЕНТАРЬ",UDim2.fromOffset(108,35),UDim2.fromOffset(150,0),toggleBag)
	button(nav,"НАСТРОЙКИ",UDim2.fromOffset(96,35),UDim2.fromOffset(264,0),function() if kind~="result" then open("settings") end end)
	local touch=rect(gui,"Touch controls",UDim2.fromOffset(188,37),UDim2.new(1,-23,1,-71),ink)
	touch.BackgroundTransparency=1 touch.AnchorPoint=Vector2.new(1,1)
	local sprint=button(touch,"БЕГ",UDim2.fromOffset(61,37),UDim2.fromOffset(0,0))
	local light=button(touch,"СВЕТ",UDim2.fromOffset(61,37),UDim2.fromOffset(65,0))
	local hide=button(touch,"ВЫЙТИ",UDim2.fromOffset(61,37),UDim2.fromOffset(130,0),function() send("unhide") end)
	local context=make("InputContext",pg,{Name="MeridianActions"})
	local function action(name,keys,touchButton,press,release)
		local a=make("InputAction",context,{Name=name,Type=Enum.InputActionType.Bool})
		for _,key in keys do make("InputBinding",a,{KeyCode=key}) end
		if touchButton then make("InputBinding",a,{UIButton=touchButton}) end
		a.Pressed:Connect(press)
		if release then a.Released:Connect(release) end
	end
	action("Sprint",{Enum.KeyCode.LeftShift,Enum.KeyCode.ButtonL3},sprint,function() if inRun() and not kind then send("sprint",true) end end,function() if inRun() then send("sprint",false) end end)
	action("Light",{Enum.KeyCode.F,Enum.KeyCode.ButtonL1},light,function() if inRun() and not kind then send("flash") end end)
	action("Inventory",{Enum.KeyCode.ButtonY},nil,toggleBag)
	local starter=game:GetService("StarterGui")
	local hadList=starter:GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
	UserInputService.InputBegan:Connect(function(i)
		if i.KeyCode==Enum.KeyCode.Tab and inRun() and not UserInputService:GetFocusedTextBox() and not GuiService.MenuIsOpen and kind~="result" then toggleBag() end
	end)
	action("LeaveShelter",{Enum.KeyCode.Q,Enum.KeyCode.ButtonB},nil,function()
		if kind and kind~="result" then kind=nil overlay.Visible=false GuiService.SelectedObject=nil modal(false)
		elseif inRun() and s.hidden then send("unhide") end
	end)
	action("Menu",{Enum.KeyCode.ButtonR1},nil,function()
		if kind=="result" then return end
		if inRun() then open("settings") else open("rooms",s.room) end
	end)
	local illumination=make("Part",workspace,{Name="MeridianCameraLight",Anchored=true,Size=Vector3.new(.1,.1,.1),Transparency=1,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false})
	local spot=make("SpotLight",illumination,{Brightness=2.3,Range=34,Angle=70,Face=Enum.NormalId.Front,Enabled=false,Shadows=false})
	local drawTorch=require(script.Parent.HandLamp)
	local dispatch=rect(gui,"Cabin status",UDim2.fromOffset(278,42),UDim2.new(.5,0,0,17),ink)
	dispatch.AnchorPoint=Vector2.new(.5,0) dispatch.Visible=false stroke(dispatch)
	local boarding=label(dispatch,"",UDim2.fromOffset(146,42),UDim2.fromOffset(13,0),Enum.Font.GothamBold,paper)
	local timer=label(dispatch,"",UDim2.fromOffset(118,42),UDim2.fromOffset(146,0),Enum.Font.GothamBold,mint,Enum.TextXAlignment.Right)
	local display
	local function syncCab()
		if not display or not display.Parent or not s.room then return end
		local count=display.Count.Text
		local timeText=display.Time.Text
		local nextTime=display.Heading.Text=="В ПУТИ" and "В ПУТИ" or "СТАРТ  "..timeText
		local nextCount=string.format("ЛИФТ %02d   ·   %s",s.room,count)
		if boarding.Text~=nextCount then boarding.Text=nextCount end
		if timer.Text~=nextTime then timer.Text=nextTime end
	end
	local lastView=""
	local function update()
		local lobbyView=s.view=="lobby" or s.view=="waiting"
		local active=not lobbyView and s.view~="results"
		if s.view~=lastView then
			if (active and lastView=="lobby") or (lobbyView and (lastView~="" and lastView~="lobby" and lastView~="waiting")) or (lastView=="shop" and kind=="shop") then
				kind=nil overlay.Visible=false GuiService.SelectedObject=nil
			end
			if hadList then pcall(function() starter:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,not inRun()) end) end
			lastView=s.view modal(kind~=nil)
		end
		local room=s.view=="lobby" and s.room and s.rooms and s.rooms[s.room]
		dispatch.Visible=room~=nil and room~=false and not kind
		if room then
			local hall=workspace.Meridian:FindFirstChild("Meridian Hotel")
			local lift=hall and hall:FindFirstChild("Hotel Lift 0"..s.room)
			display=lift and lift:FindFirstChild("Dashboard",true)
			boarding.Text=string.format("ЛИФТ %02d   ·   %d / 4",s.room,room.count)
			timer.Text=room.launching and "В ПУТИ" or string.format("СТАРТ  00:%02d",room.countdown or 0)
		end
		title.Visible=false
		status.Visible=active teamBox.Visible=active and #(s.party or {})>1 objective.Visible=active nav.Visible=s.view~="results"
		for _,b in lobbyButtons do b.Visible=lobbyView end
		bag.Visible=active
		touch.Visible=active and (UserInputService.TouchEnabled or s.hidden==true)
		sprint.Visible=touch.Visible and UserInputService.TouchEnabled
		light.Visible=sprint.Visible hide.Visible=s.hidden==true
		subtitle.Text=lobbyView and "M E R I D I A N   H O T E L" or string.format("ЭТАЖ %02d   /   %s",s.floor or 0,s.mode or "")
		headline.Text=lobbyView and "THE LAST ELEVATOR" or s.title or ""
		detail.Text=lobbyView and (s.view=="waiting" and "ОЖИДАНИЕ КОМАНДЫ" or "КООПЕРАТИВНЫЙ ХОРРОР  ·  1–4") or s.rule or "СЛУЖЕБНЫЙ ЛИФТ"
		detail.TextColor3=s.rule and rust or pale
		hp(s.hp or 100) stamina(s.stamina or 100) charge(s.charge or 100)
		wallet.Text=("МОНЕТЫ %d     ГРУЗ %d"):format(s.coins or 0,s.carried or 0)
		taskText.Text=s.status=="down" and "Вас может поднять товарищ" or s.status=="out" and "Режим наблюдения" or s.hidden and "Скрытность · Q / B, чтобы выйти" or ((s.object or "")..(s.rule and "  ·  "..s.rule or ""))
		local t={}
		for _,m in s.party or {} do
			table.insert(t,m.name.."  ·  "..(m.state=="out" and "ВЫБЫЛ" or m.state=="down" and "РАНЕН" or m.hp.." HP"))
		end
		team.Text=table.concat(t,"\n")
		if kind then draw(false) end
	end
	remote.OnClientEvent:Connect(function(event,a,b)
		if event=="reach" and a==p then audio.signal("buy","",settings.volume*.5,0)
		elseif event=="state" then s=a update()
		elseif event=="panel" then open("rooms",a)
		elseif event=="result" then toastVersion+=1 toast.Text="" payload=a open("result")
		elseif event=="invite" then
			task.spawn(function()
				local ok,can=pcall(function() return SocialService:CanSendGameInviteAsync(p) end)
				if ok and can then
					local opts=Instance.new("ExperienceInviteOptions") opts.LaunchData=a
					SocialService:PromptGameInvite(p,opts)
				else note("Приглашения доступны в опубликованной игре") end
			end)
		elseif event=="signal" then
			if a=="shop" then open("shop")
			elseif kind~="result" and b and b~="" then note(b,(a=="hurt" or a=="shock") and rust or paper) end
			audio.signal(a,b,settings.volume,settings.shock)
			if a=="hurt" or a=="shock" then
				fade.BackgroundTransparency=1-.13*settings.shock
				TweenService:Create(fade,TweenInfo.new(.68),{BackgroundTransparency=1}):Play()
			end
		end
	end)
	local edges={}
	for i=0,3 do
		local horizontal=i%2==0
		local size=horizontal and UDim2.fromScale(.21,1) or UDim2.fromScale(1,.21)
		local edge=rect(gui,"Peripheral shade",size,UDim2.fromScale(i==2 and .79 or 0,i==3 and .79 or 0),Color3.new())
		edge.ZIndex=0 edge.BackgroundTransparency=1
		make("UIGradient",edge,{Rotation=i*90,Transparency=NumberSequence.new(0,1)})
		table.insert(edges,edge)
	end
	local fear,shade,blend,peek=0,0,0,0
	local lastEye,entry
	local nextLook=0
	local nextSoundVolume=0
	local spill=make("SpotLight",illumination,{Brightness=.78,Range=21,Angle=89,Face=Enum.NormalId.Front,Enabled=false,Shadows=false})
	local stride,energy,lean,lag,prev=0,0,0,0,nil
	local sampleTime,frames,limited,slow=0,0,false,0
	local prevViewSize=Vector2.zero
	RunService:BindToRenderStep("MeridianCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
		local camera=workspace.CurrentCamera
		if not camera then return end
		sampleTime+=dt frames+=1
		if dt>.045 then slow+=1 end
		if sampleTime>=2 then
			local fps=frames/sampleTime
			if fps<32 or slow>frames*.16 then limited=true elseif fps>48 and slow<frames*.04 then limited=false end
			slow=0
			sampleTime,frames=0,0
		end
		if camera.ViewportSize~=prevViewSize then
			prevViewSize=camera.ViewportSize
			local w,h=prevViewSize.X,prevViewSize.Y
			overlay.Size=UDim2.fromOffset(math.min(440,math.max(280,w-28)),math.min(495,math.max(225,h-76)))
			local narrow=w<1160
			title.Size=UDim2.fromOffset(w<650 and math.min(226,w*.57) or 318,92)
			headline.TextSize=w<650 and 15 or 22
			teamBox.Size=UDim2.fromOffset(w<650 and math.min(138,w*.34) or 225,92)
			teamBox.Position=UDim2.new(1,w<650 and -10 or -22,0,20)
			objective.Position=UDim2.new(.5,0,0,8)
			teamBox.Position=UDim2.new(1,-10,0,narrow and 52 or 12)
			objective.Size=UDim2.fromOffset(math.min(342,w-28),38)
			local compact=UserInputService.TouchEnabled and h<600
			local statsScale=status:FindFirstChildOfClass("UIScale") or make("UIScale",status)
			statsScale.Scale=compact and .78 or (w<650 and .83 or 1)
			status.Position=compact and UDim2.fromOffset(10,136) or UDim2.new(0,22,1,w<650 and -65 or -22)
			nav.AnchorPoint=Vector2.new(compact and .5 or 1,1)
			nav.Position=compact and UDim2.new(.5,0,1,-9) or UDim2.new(1,w<650 and -6 or -22,1,-17)
			touch.Position=UDim2.new(1,compact and -70 or -23,1,w<650 and -132 or -71)
			local scale=nav:FindFirstChildOfClass("UIScale") or make("UIScale",nav)
			scale.Scale=math.min(1,(w-(compact and 242 or 12))/360)
			if compact then scale.Scale=math.max(.6,scale.Scale) end
		end
		local char=p.Character
		local hum=char and char:FindFirstChildOfClass("Humanoid")
		local rootPart=char and char:FindFirstChild("HumanoidRootPart")
		if s.status=="out" and inRun() then
			for _,other in s.party do
				local observer=Players:GetPlayerByUserId(other.id)
				local target=observer and observer.Character and observer.Character:FindFirstChildOfClass("Humanoid")
				if other.state=="ok" and target then camera.CameraSubject=target break end
			end
		elseif hum and camera.CameraSubject~=hum and s.view=="lobby" then camera.CameraSubject=hum end
		local now=os.clock()
		if dispatch.Visible then syncCab() end
		if inRun() and not kind then
			if now>=nextLook then nextLook=now+.15 send("look",camera.CFrame.LookVector) end
			local dtStep=now-(p:GetAttribute("StepClock") or -10)
			if dtStep>=0 and dtStep<.24 then
				local kick=math.sin(dtStep*37)*(1-dtStep/.24)^2*(p:GetAttribute("StepStrength") or 0)*settings.shake
				camera.CFrame*=CFrame.new(0,kick*.095,0)*CFrame.Angles(kick*.017,0,kick*.005)
			end
			local amp=fear*settings.shake*settings.shock
			if amp>0 then camera.CFrame*=CFrame.Angles(math.sin(now*13)*amp*.005,0,math.cos(now*16)*amp*.012) end
		end
		fear+=((s.fear or 0)-fear)*(1-math.exp(-dt*2.7))
		shade=math.clamp(shade+(s.hidden and dt*.045 or -dt*.65),0,.62)
		for _,edge in edges do edge.BackgroundTransparency=1-shade*settings.shock end
		if s.eye then
			if not lastEye then entry=camera.CFrame end
			lastEye=s.eye
		end
		blend=math.clamp(blend+(s.hidden and dt or -dt*1.35),0,1)
		if lastEye and blend>0 then
			local look=camera.CFrame.LookVector
			local localLook=lastEye:VectorToObjectSpace(look)
			local turn=math.clamp(-localLook.X,-1,1)
			peek+=(turn-peek)*(1-math.exp(-dt*6))
			local aim=lastEye*CFrame.new(-peek*.095,settings.shake*fear*.017*math.sin(now*3),0)*CFrame.Angles(math.clamp(look.Y,-.27,.28),peek*.57,0)
			local start=s.hidden and entry or camera.CFrame
			camera.CFrame=start:Lerp(aim,blend*blend*(3-2*blend))
		elseif not s.hidden then lastEye=nil end
		if rootPart and hum and gui.Enabled and not kind and not s.hidden and hum.Health>0 and camera.CameraType==Enum.CameraType.Custom then
			local view=camera.CFrame
			local v=view:VectorToObjectSpace(rootPart.AssemblyLinearVelocity)
			local strideRate=math.min(1.35,Vector3.new(v.X,0,v.Z).Magnitude/14)
			local smoothing=1-math.exp(-math.min(dt,.1)*8)
			local target=hum.FloorMaterial==Enum.Material.Air and 0 or strideRate
			energy+=(target-energy)*smoothing
			stride+=dt*(6.9+strideRate*3.1)
			lean+=(math.clamp(-v.X/18,-1,1)-lean)*smoothing
			local turn=prev and view.RightVector:Dot(prev) or 0
			prev=view.LookVector
			lag+=(math.clamp(turn/math.max(.01,dt),-3,3)-lag)*smoothing
			local factor=settings.shake*(UserInputService.TouchEnabled and .58 or 1)
			local swing=math.sin(stride)*energy
			camera.CFrame=view*CFrame.new(.033*swing*factor,(.029*math.cos(stride*2)*energy-.055)*factor,0)
				*CFrame.Angles(.0045*energy*math.sin(2*stride)*factor,-.003*lag*factor,(lean*.019+.009*swing-.005*lag)*factor)
		else prev=nil lean=0 energy=0 lag=0 end
		illumination.CFrame=camera.CFrame*CFrame.new(.12,-.14,-.12)*CFrame.Angles(.005,lag*.009,0)
		spot.Enabled=inRun() and s.lit==true and s.status=="ok" and not s.hidden
		spot.Range=s.beam=="pro" and 56 or 38
		spot.Shadows=settings.quality==3 and not limited and not UserInputService.TouchEnabled
		spot.Brightness=s.beam=="pro" and 4.7 or 3.5
		spot.Angle=s.beam=="pro" and 33 or 42
		spot.Color=s.skin=="amber" and Color3.fromRGB(255,201,127) or s.skin=="ice" and Color3.fromRGB(153,231,255) or paper
		spill.Enabled=spot.Enabled and settings.quality>=2 and not limited
		spill.Color=spot.Color spill.Range=spot.Range*.56
		drawTorch(camera,s,inRun() and s.status=="ok" and not s.hidden and not kind,illumination,spot,dt,lag)
		if now>=nextSoundVolume then
			nextSoundVolume=now+.25
			p:SetAttribute("MeridianVolume",settings.volume*(1-.38*fear))
			local budget=limited or settings.quality==1
			local glow=Lighting:FindFirstChild("LiftBloom")
			if glow and glow.Enabled==budget then glow.Enabled=not budget end
			local radius=budget and 0 or ((UserInputService.TouchEnabled or settings.quality==2) and 23 or 36)
			if p:GetAttribute("ContactRange")~=radius then p:SetAttribute("ContactRange",radius) end
			p:SetAttribute("SimpleMirror",limited or settings.quality==1 or UserInputService.TouchEnabled)
		end
		audio.step(s,settings.volume,hum,rootPart,fear,settings.music,dt)
	end)
	update()
end
return UI