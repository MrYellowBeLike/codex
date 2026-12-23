local D = {}
D.Order = {"Easy","Normal","Hard","Nightmare","Endless"}
D.Modes = {
	Easy = {limit=10, shops={[4]=true,[7]=true}, speed=.83, harm=.65, traps=1, loot=6, task=0},
	Normal = {limit=15, shops={[5]=true,[10]=true}, speed=1, harm=1, traps=2, loot=5, task=0},
	Hard = {limit=20, shops={[7]=true,[14]=true}, speed=1.13, harm=1.2, traps=3, loot=4, task=1},
	Nightmare = {limit=30, shops={[10]=true,[20]=true}, speed=1.25, harm=1.42, traps=4, loot=3, task=2},
	Endless = {limit=math.huge, shops={}, speed=1.06, harm=1.05, traps=2, loot=4, task=1},
}
function D.shop(mode, floor)
	return D.Modes[mode].shops[floor] or (mode=="Endless" and floor%7==0)
end
function D.stats(mode, floor)
	local stats=table.clone(D.Modes[mode])
	if mode=="Endless" then
		local rank=math.min(8, math.floor(floor/7))
		stats.speed += rank*.045
		stats.harm += rank*.07
		stats.traps += math.floor(rank/2)
		stats.task += math.floor(rank/4)
	end
	return stats
end
return D