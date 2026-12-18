/datum/z121_lich_cast/bloodblade
	label = "猩红血刃"
	pattern_names = list("斜斩", "双刃交叉", "回旋刀弧", "折返锯齿", "扇形刀阵")
	warning = "猩红血刃！大巫妖低语道：“让你们的鲜血，重新浸透这座王座。”"
	tint = "#ff2547"
	room_spell = TRUE
	windup = 2 SECONDS
	cooldown = 22 SECONDS
	damage = 40
	charge_sound = null
	impact_sound = 'sound/magic/blade_burst.ogg'

/datum/z121_lich_cast/bloodblade/safety_rank(turf/tile, column, row)
	var/dx = column % 8 - 3.5
	var/dy = row % 8 - 3.5
	switch(pattern_index)
		if(1)
			return band_rank(column - row, row + 2 * round((column - row) / 4))
		if(2)
			return min(15, 4 * abs(abs(dx) - abs(dy)) + row % 4)
		if(3)
			// 对角象限分别沿内外两段圆弧排布。
			var/arc = dx * dy > 0 ? 6.5 : 12.5
			return min(15, abs(dx * dx + dy * dy - arc))
		if(4)
			return band_rank(column + abs(row % 8 - 4), row + 1)
		if(5)
			var/spread = round((row % 8) / 2) + 0.5
			return min(15, 4 * abs(abs(dx) - spread) + (row + (dx < 0 ? 0 : 2)) % 4)

/datum/z121_lich_cast/bloodblade/show_impact(turf/tile)
	var/obj/effect/temp_visual/zizo_crack/z121_lich/crack = new(tile)
	crack.color = tint
	remember_effect(crack)
	var/obj/effect/temp_visual/blade_cut/blade = new(tile)
	blade.color = tint
	var/east = (tile.x + shift_x) % 8 >= 4
	var/north = (tile.y + shift_y) % 8 >= 4
	switch(pattern_index)
		if(1)
			blade.dir = NORTHEAST
		if(2)
			blade.dir = east == north ? NORTHEAST : NORTHWEST
		if(3)
			blade.dir = east != north ? NORTHEAST : NORTHWEST
		if(4)
			blade.dir = north ? NORTHWEST : NORTHEAST
		if(5)
			blade.dir = east ? NORTHEAST : NORTHWEST
	remember_effect(blade)
	var/obj/effect/temp_visual/cult/sparks/sparks = new(tile)
	sparks.color = "#a41328"
	remember_effect(sparks)

/datum/z121_lich_cast/bloodblade/hit(mob/living/victim, factor)
	var/blocked = victim.run_armor_check(BODY_ZONE_CHEST, "slash", armor_penetration = PEN_HEAVY, damage = damage, blade_dulling = BCLASS_CUT, intdamfactor = 1, no_debuff = TRUE)
	// 范围伤害分配到全身，护甲损耗、符箓吸收及未增加实际损伤的命中均不触发割伤。
	var/previous_brute = victim.getBruteLoss()
	victim.apply_damage(damage, BRUTE, BODY_ZONE_CHEST, blocked, spread_damage = TRUE)
	if(QDELETED(victim) || !iscarbon(victim) || victim.stat == DEAD || blocked >= damage || victim.getBruteLoss() <= previous_brute)
		return
	if(!victim.get_blood_volume() || HAS_TRAIT(victim, TRAIT_NO_BLEEDING) || HAS_TRAIT(victim, TRAIT_HUSK) || HAS_TRAIT(victim, TRAIT_ADRENALINE_RUSH) || HAS_TRAIT(victim, TRAIT_SILK_COMPRESSION))
		return
	if(ishuman(victim))
		var/mob/living/carbon/human/human = victim
		if(human.physiology.bleed_mod <= 0)
			return
	// 原生伤口检查处理无血种族、骨化和非有机胸部。成功附着后由伤口独立计时，脱战不清除。
	var/obj/item/bodypart/chest = victim.get_bodypart(BODY_ZONE_CHEST)
	var/datum/wound/slash/z121_lich_bloodblade/wound = chest?.add_wound(/datum/wound/slash/z121_lich_bloodblade, silent = TRUE)
	if(QDELETED(wound))
		return
	QDEL_IN(wound, 16 SECONDS)
	to_chat(victim, span_userdanger("血色利刃撕开了我的胸膛，我正在流血！"))

/datum/wound/slash/z121_lich_bloodblade
	name = "猩红血刃割伤"
	whp = 15
	bleed_rate = 6
	clotting_rate = 0
	clotting_threshold = null
	sewn_bleed_rate = 0
	sewn_clotting_threshold = 0

// 同一胸部只容纳一处血刃伤口。已有伤口即便缝合也不会被新一击重新撕开或延长。
/datum/wound/slash/z121_lich_bloodblade/can_stack_with(datum/wound/other)
	return !istype(other, /datum/wound/slash/z121_lich_bloodblade)
