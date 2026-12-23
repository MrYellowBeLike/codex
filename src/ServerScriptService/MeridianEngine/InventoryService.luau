local I={}
I.Goods={
	light={label="Фонарь",cost=12,detail="Стандартный луч"},
	pro={label="Мощный фонарь",cost=29,detail="Дальний луч, экономный расход"},
	battery={label="Батарея",cost=6,detail="Восстанавливает 48% заряда"},
	med={label="Аптечка",cost=11,detail="Восстанавливает 45 HP"},
	smoke={label="Дымовая капсула",cost=10,detail="На 8 секунд сбивает след"},
	stun={label="Импульсник",cost=19,detail="Замедляет ближайших существ"},
	flare={label="Световая приманка",cost=9,detail="Отвлекает существ на свет"},
	chime={label="Звуковая приманка",cost=8,detail="Уводит монстра на шум"},
	sensor={label="Датчик движения",cost=14,detail="Показывает расстояние до угрозы"},
	analyzer={label="Детектор аномалий",cost=13,detail="Определяет правило этажа"},
	slots={label="Подсумок",cost=21,detail="Два дополнительных места"},
}
function I.new()
	return {coins=0,items={battery=1},slots=5,charge=100,light="light",skin="default",lit=false,carried=0}
end
function I.count(inv)
	local n=0 for _,amount in inv.items do n+=amount end return n
end
function I.add(inv,key,n)
	if key=="coins" then inv.coins+=n return true end
	if key=="slots" then
		if inv.slots>=9 then return false end
		inv.slots+=2 return true
	end
	if key=="light" or key=="pro" then
		if key=="light" and inv.light=="pro" then return false end
		inv.light=key inv.charge=100 return true
	end
	if not I.Goods[key] or I.count(inv)+n>inv.slots then return false end
	inv.items[key]=(inv.items[key] or 0)+n
	return true
end
function I.take(inv,key)
	local n=inv.items[key]
	if not n or n<1 then return false end
	inv.items[key]=n>1 and n-1 or nil
	return true
end
return I