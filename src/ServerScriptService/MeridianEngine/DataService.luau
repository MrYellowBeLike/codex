local RunService=game:GetService("RunService")
local DataStoreService=game:GetService("DataStoreService")
local HttpService=game:GetService("HttpService")
local D={}
local store=not RunService:IsStudio() and DataStoreService:GetDataStore("MeridianProgress_v1") or nil
local sessions={}
local ranking=store and DataStoreService:GetOrderedDataStore("MeridianBestFloors_v1")
local pending={}
local fieldsUI={"volume","music","shake","shock","brightness","sensitivity","quality"}
local function valid(t)
	if typeof(t)~="table" then return end
	local out={}
	for _,k in fieldsUI do
		local x=t[k]
		if k=='music' and x==nil then x=.52 end
		if typeof(x)~="number" or x~=x or x<0 or x>(k=="quality" and 3 or 1) then return end
		out[k]=k=="quality" and math.clamp(math.round(x),1,3) or math.round(x*100)/100
	end
	return out
end
function D.preferences(p,t)
	local s=sessions[p]
	local value=valid(t)
	if not (s and s.ready and value) then return end
	s.value.preferences=value s.delta.preferences=value s.dirty=true
	p:SetAttribute("MeridianPreferences",HttpService:JSONEncode(value))
end
local function rank(uid,best)
	if best<1 then return end
	local key=tostring(uid)
	pending[key]=math.max(pending[key] or 0,best)
	if not ranking then return end
	local ok=pcall(function()
		ranking:UpdateAsync(key,function(old)
			if old and old>=best then return nil end
			return best
		end)
	end)
	if ok and pending[key]==best then pending[key]=nil end
end
function D.top()
	if ranking then
		for id,best in table.clone(pending) do task.spawn(rank,id,best) end
		return ranking:GetSortedAsync(false,10,1):GetCurrentPage()
	end
	local list={}
	for key,value in pending do table.insert(list,{key=key,value=value}) end
	table.sort(list,function(a,b) return a.value>b.value end)
	while #list>10 do table.remove(list) end
	return list
end
local fields={"xp","marks","runs","wins","best"}
local function defaults()
	return {xp=0,marks=0,runs=0,wins=0,best=0,notes={},seen={},endings={},skins={}}
end
local function read(value)
	local out=defaults()
	if typeof(value)~="table" then return out end
	out.preferences=valid(value.preferences)
	for _,k in fields do
		if typeof(value[k])=="number" and value[k]>=0 and value[k]<1e10 then out[k]=math.floor(value[k]) end
	end
	for _,k in {"notes","seen","endings","skins","applied"} do
		out[k]=typeof(value[k])=="table" and value[k] or {}
	end
	return out
end
local function merge(base,delta)
	for _,k in {"xp","marks","runs","wins"} do base[k]=math.max(0,base[k]+delta[k]) end
	if delta.preferences then base.preferences=delta.preferences end
	base.best=math.max(base.best,delta.best)
	for _,k in {"notes","seen","endings","skins"} do
		for v in delta[k] do base[k][v]=true end
	end
	return base
end
function D.load(p)
	if sessions[p] then return end
	local s={value=defaults(),delta=defaults(),ready=false,canSave=not store}
	sessions[p]=s
	if store then
		local ok,res
		for i=1,3 do
			ok,res=pcall(function() return store:GetAsync("User_"..p.UserId) end)
			if ok then break end
			task.wait(i)
		end
		if sessions[p]~=s then return end
		if ok then s.value=read(res) s.canSave=true else warn("Meridian profile temporarily unavailable") end
	end
	s.ready=true
	p:SetAttribute("MeridianPreferences",HttpService:JSONEncode(s.value.preferences or {}))
	task.spawn(rank,p.UserId,s.value.best)
	p:SetAttribute("ProfileReady",true)
end
function D.profile(p)
	local s=sessions[p]
	if not s then return defaults() end
	local out=read(s.value)
	out.saving=s.canSave and store~=nil
	out.level=1+math.floor(math.sqrt(out.xp/90))
	return out
end
function D.record(p,category,value)
	local s=sessions[p]
	if not (s and s.ready) then return end
	s.value[category][value]=true
	s.delta[category][value]=true
end
function D.checkpoint(p,floor)
	local s=sessions[p]
	if not s or not s.ready or floor<=s.value.best then return end
	s.value.best=floor s.delta.best=floor s.dirty=true
	task.spawn(rank,p.UserId,floor)
end
function D.finish(p,floor,ending)
	local s=sessions[p]
	if not (s and s.ready) then return end
	local win=ending=="Выход на рассвете" or ending=="Память освобождена"
	local reward=defaults()
	reward.xp=floor*28+(win and 160 or 0)
	reward.marks=floor*3+(win and 25 or 0)
	reward.best=floor
	task.spawn(rank,p.UserId,floor)
	reward.runs=1 reward.wins=win and 1 or 0
	reward.endings[ending]=true
	merge(s.value,reward) merge(s.delta,reward) s.dirty=true
	task.spawn(D.save,p)
end
local costs={amber=35,ice=60}
function D.buy(p,name)
	local s=sessions[p]
	local cost=costs[name]
	if not (s and s.ready and cost) then return false end
	if s.value.skins[name] then return true end
	if not s.canSave or s.value.marks<cost then return false end
	s.value.skins[name]=true s.delta.skins[name]=true
	s.value.marks-=cost s.delta.marks-=cost s.dirty=true
	task.spawn(D.save,p)
	return true
end
function D.save(p)
	local s=sessions[p]
	if not (store and s and s.canSave and s.ready) then return end
	if s.saving then return end
	if not s.dirty and not s.pending and not (next(s.delta.notes) or next(s.delta.seen)) then return end
	s.saving=true
	if not s.pending then
		s.pending={id=HttpService:GenerateGUID(false),delta=s.delta}
		s.delta=defaults() s.dirty=false
	end
	local batch=s.pending
	local ok=pcall(function()
		store:UpdateAsync("User_"..p.UserId,function(old)
			local record=read(old)
			record.applied=record.applied or {}
			if record.applied[batch.id] then return record end
			merge(record,batch.delta)
			local now=os.time()
			for id,time in record.applied do
				if typeof(time)~="number" or now-time>604800 then record.applied[id]=nil end
			end
			record.applied[batch.id]=now
			return record
		end)
	end)
	if ok then s.pending=nil else warn("Meridian profile save will retry") end
	s.saving=false
	return ok
end
function D.remove(p)
	local s=sessions[p]
	if not s then return end
	for i=1,3 do
		while s.saving do task.wait(.1) end
		if not store or not s.ready or not s.canSave then break end
		local result=D.save(p)
		if result==nil then break end
		if not result then task.wait(i) end
	end
	sessions[p]=nil
end
return D