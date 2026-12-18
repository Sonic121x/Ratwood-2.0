// 两轮各自预警、消耗防御和结算。第一轮命中或偏转都不影响第二轮。
/datum/z121_lich_cast/affliction
	room_spell = TRUE
	waves = 2
	interval = 2 SECONDS
	charge_sound = null
	var/second_warning
	var/damage_type
	var/loss_cap

/datum/z121_lich_cast/affliction/select_tiles()
	struck.Cut()
	if(wave == 2)
		warning = second_warning
	return ..()

// 人偶和代打也会查询预警。这里只读损伤和倍率，不消耗护盾或触发受击信号。
/datum/z121_lich_cast/affliction/damage_factor(mob/living/victim)
	return capped_damage(victim) > 0

/datum/z121_lich_cast/affliction/proc/capped_damage(mob/living/victim)
	if(!iscarbon(victim) || (victim.status_flags & GODMODE))
		return 0
	if(damage_type == TOX)
		if(HAS_TRAIT(victim, TRAIT_TOXIMMUNE) || HAS_TRAIT(victim, TRAIT_TOXINLOVER))
			return 0
	else if(HAS_TRAIT(victim, TRAIT_NOBREATH))
		return 0
	var/remaining = loss_cap - victim.get_damage_amount(damage_type)
	if(remaining <= 0)
		return 0
	// 将实际损伤余量换算回 apply_damage 的输入值。原生结算仍负责倍率、符箓吸收和生命更新。
	var/multiplier = CONFIG_GET(number/damage_multiplier)
	if(ishuman(victim))
		var/mob/living/carbon/human/human = victim
		if(!human.dna?.species || !human.physiology)
			return 0
		multiplier *= (100 - human.physiology.damage_resistance) / 100
		multiplier *= (damage_type == TOX ? human.physiology.tox_mod : human.physiology.oxy_mod)
	if(multiplier <= 0)
		return 0
	return min(damage, remaining / multiplier)

/datum/z121_lich_cast/affliction/hit(mob/living/victim, factor)
	// 防御处理后重新取值，绝不回写或削减其他来源的损伤。
	var/amount = capped_damage(victim)
	if(amount > 0)
		victim.apply_damage(amount, damage_type, spread_damage = TRUE)

/datum/z121_lich_cast/affliction/miasma
	label = "腐骨瘴阵"
	pattern_names = list("棋盘斑块", "分裂毒斑", "腐蚀环", "网状裂隙", "蔓生毒枝")
	warning = "腐骨瘴阵！大巫妖低语道：“让腐败从你们的血肉深处绽放！”快离开绿色瘴印！"
	second_warning = "腐骨瘴阵，第二轮！瘴气移位了，快避开新的绿色瘴印！"
	tint = "#74ed4a"
	impact_sound = 'sound/magic/slimesquish.ogg'
	windup = 1.8 SECONDS
	cooldown = 18 SECONDS
	damage_type = TOX
	damage = 18
	loss_cap = 85

/datum/z121_lich_cast/affliction/miasma/safety_rank(turf/tile, column, row)
	var/dx = abs(column % 8 - 3.5)
	var/dy = abs(row % 8 - 3.5)
	switch(pattern_index)
		if(1)
			return band_rank(round(column / 2) + round(row / 2), 2 * (column % 2) + row % 2)
		if(2)
			return min(15, 3 * abs(dx - 2.5) + 2 * abs(dy - 1.5))
		if(3)
			return min(15, abs(dx * dx + dy * dy - 8.5))
		if(4)
			var/seam = min(abs(column % 8 - 4), abs(row % 8 - 4))
			return min(15, 4 * seam + (column + row) % 4)
		if(5)
			// 主干每四行向两侧分出一对斜枝。
			var/trunk = abs(column % 8 - 4)
			var/fork = row % 4 - 1
			return min(15, 4 * min(trunk, abs(trunk - fork)) + (row + trunk) % 4)

/datum/z121_lich_cast/affliction/miasma/show_impact(turf/tile)
	var/obj/effect/temp_visual/zizo_crack/z121_lich/crack = new(tile)
	crack.color = tint
	remember_effect(crack)
	var/obj/effect/temp_visual/small_smoke/halfsecond/smoke = new(tile)
	smoke.color = tint
	remember_effect(smoke)

/datum/z121_lich_cast/affliction/drowning
	label = "冥河溺息"
	pattern_names = list("平行潮线", "双向对冲", "人字浪", "漩涡", "扇形回流")
	warning = "冥河溺息！大巫妖怒喝道：“沉入冥河，交出你们最后一口气息！”避开蓝色潮纹！"
	second_warning = "冥河溺息，第二轮！潮水转向了，避开新的蓝色潮纹！"
	tint = "#397dff"
	impact_sound = 'sound/magic/abyssor_splash.ogg'
	windup = 2 SECONDS
	cooldown = 20 SECONDS
	damage_type = OXY
	damage = 24
	loss_cap = 65

/datum/z121_lich_cast/affliction/drowning/safety_rank(turf/tile, column, row)
	var/dx = column % 8 - 3.5
	var/dy = row % 8 - 3.5
	switch(pattern_index)
		if(1)
			return band_rank(row, column + 2 * round(row / 4))
		if(2)
			var/current = round((row % 4) / 2)
			return band_rank(column + (dy < 0 ? current : -current), row)
		if(3)
			return band_rank(row + abs(column % 8 - 4), column)
		if(4)
			// 旋转一周，波峰沿半径推进一个完整的四格周期。
			var/radius = sqrt(dx * dx + dy * dy)
			return band_rank(round(radius - arctan(dx, dy) / 90), column + row)
		if(5)
			var/depth = row % 8
			return band_rank(round(sqrt(dx * dx + depth * depth)), column)

/datum/z121_lich_cast/affliction/drowning/show_impact(turf/tile)
	var/obj/effect/temp_visual/zizo_ring/z121_lich/ripple = new(tile)
	ripple.color = tint
	remember_effect(ripple)
	remember_effect(new /obj/effect/temp_visual/cult/rune_spawn/rune7/center(tile, 0.6 SECONDS, tint))
