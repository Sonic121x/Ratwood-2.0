// 用单成员编队绕开原生对单个生物路径的数量加成。
/datum/ambush_config/z121_manticore
	mob_types = list(/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/manticore = 1)

/datum/ambush_config/z121_bulette
	mob_types = list(/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/bulette = 1)

/datum/ambush_config/z121_displacer
	mob_types = list(/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/displacer = 1)

/area/rogue/proc/z121_extend_ambush(first_type, second_type, datum/ambush_config/first_elite, datum/ambush_config/second_elite)
	if(z121_ambush_tables || !length(ambush_mobs) || (first_type in ambush_mobs) || (second_type in ambush_mobs))
		return

	// 与 pickweight 一致，原表未标注或为零的权重按 1 计。浅拷贝保留已有编队对象。
	var/list/original = ambush_mobs.Copy()
	var/total = 0
	for(var/entry in original)
		var/weight = original[entry]
		if(!weight)
			weight = 1
		if(!isnum(weight) || weight < 1 || round(weight) != weight)
			return
		original[entry] = weight
		total += weight

	var/static/list/coefficients = list(
		DANGER_LEVEL_SAFE = 0,
		DANGER_LEVEL_LOW = 1,
		DANGER_LEVEL_MODERATE = 2,
		DANGER_LEVEL_DANGEROUS = 4,
		DANGER_LEVEL_BLEAK = 6,
	)
	z121_ambush_tables = list()
	for(var/level in coefficients)
		var/coefficient = coefficients[level]
		var/list/candidates = original.Copy()
		// 各档总权重均为 400W，两种普通 MOD 敌人各占 20W。安全档完全省略精英键。
		for(var/entry in original)
			candidates[entry] = (360 - 2 * coefficient) * original[entry]
		candidates[first_type] = 20 * total
		candidates[second_type] = 20 * total
		if(coefficient)
			candidates[first_elite] = coefficient * total
			candidates[second_elite] = coefficient * total
		z121_ambush_tables[level] = candidates
	ambush_mobs = z121_ambush_tables[DANGER_LEVEL_SAFE]

/mob/living/carbon/human/get_possible_ambush_spawn(min_dist = 2, max_dist = 7)
	. = ..()
	// 号角预检也调用本方法，只有实际伏击找到位置后才切换当轮的候选表。
	if(isnull(z121_ambush_position) || !length(.))
		return
	var/area/rogue/region = get_area(src)
	if(!istype(region) || !region.z121_ambush_tables)
		return
	// 原生调用方随后才扣减威胁值并执行一次 pickweight。号角的下一轮重新读档。
	var/datum/threat_region/threat = SSregionthreat.get_region(region.threat_region)
	var/level = threat ? threat.get_danger_level() : DANGER_LEVEL_MODERATE
	region.ambush_mobs = region.z121_ambush_tables[level]
