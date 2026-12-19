// 只在已确认接触时更新。对同一目标的公开识别随本场会话保留，跨层或遮脸不重置。
/datum/z121_ai_fight
	var/recognized_species_name
	var/species_seen_at
	var/species_unknown_reason = "尚未辨认"
	var/construct_policy
	var/construct_revision = 0
	var/recognized_silver = FALSE
	var/species_evidence
	var/list/observed_species_tactics = list()
	var/species_scan_at
	var/species_scan_target

/datum/z121_ai_fight/proc/species_tactics_enabled()
	return !dummy_level?.basic

// 只按外露部分识别。骨化尸体、巫妖和骷髅可能保留原种族，单独一只骨臂不能说明全身骨化。
/datum/z121_ai_fight/proc/visible_skeletal_form(mob/living/carbon/human/opponent)
	var/covered = NONE
	for(var/obj/item/equipped in opponent.get_equipped_items(include_pockets = FALSE, include_beltslots = FALSE))
		if(equipped.alpha && equipped.invisibility <= fighter.see_invisible)
			covered |= equipped.body_parts_covered_dynamic
	var/bare_face = !((opponent.wear_mask?.flags_inv | opponent.head?.flags_inv | opponent.wear_neck?.flags_inv) & HIDEFACE) && !(covered & (MOUTH|NOSE))
	if(bare_face && opponent.get_bodypart(BODY_ZONE_HEAD)?.skeletonized)
		return TRUE
	var/limbs = 0
	var/ribs = FALSE
	for(var/obj/item/bodypart/part as anything in opponent.bodyparts)
		if(part.body_zone == BODY_ZONE_HEAD || zone2covered(part.body_zone, covered) || !part.skeletonized)
			continue
		if(part.body_zone == BODY_ZONE_CHEST)
			ribs = TRUE
		else
			limbs++
	if((ribs && limbs) || limbs >= 3)
		return TRUE
	return bare_face ? FALSE : null

/datum/z121_ai_fight/proc/remember_species_policy(label, policy, evidence, silver = FALSE)
	if(construct_policy == policy && recognized_species_name == label && recognized_silver == silver && species_evidence == evidence)
		return
	recognized_species_name = label
	if(label && isnull(species_seen_at))
		species_seen_at = world.time
	species_unknown_reason = policy ? null : "沿用通用策略"
	species_evidence = evidence
	if(evidence && policy)
		observed_species_tactics |= evidence
	construct_policy = policy
	recognized_silver = silver
	construct_revision++
	reset_helmet_pressure()

/datum/z121_ai_fight/proc/recognize_enemy_species()
	if(!species_tactics_enabled() || !enemy)
		return
	if(species_scan_at == world.time && species_scan_target == REF(enemy))
		return
	species_scan_at = world.time
	species_scan_target = REF(enemy)
	var/mob/living/carbon/human/opponent = enemy
	if(!istype(opponent))
		if(istype(enemy, /mob/living/simple_animal/hostile/boss/lich))
			var/mob/living/simple_animal/hostile/boss/lich/boss = enemy
			// 只跟随公开的壁垒外观，既不看剩余容量也不预知施放时刻。
			var/ward = !!boss.z121_lich?.bone_ward
			remember_species_policy("大巫妖", ward ? /mob/living/simple_animal/hostile/boss/lich : null, ward ? "可见骸骨壁垒，银器破壁" : null)
			return
		species_unknown_reason = "非人形目标"
		return
	var/datum/species/observed = opponent.dna?.species
	if(!observed?.name)
		return
	// 下列大型变身有独立的整身外观。仅凭未变身时的身份、职业或种族血统不能推断变身能力。
	if(istype(observed, /datum/species/werewolf))
		remember_species_policy(observed.name, /datum/species/werewolf, "狼人兽形，优先银器和直接伤害", TRUE)
		return
	if(istype(observed, /datum/species/shapedragon))
		remember_species_policy(observed.name, /datum/species/shapedragon, "德鲁伊龙形，不追求失血")
		return
	if(istype(observed, /datum/species/dragon_matthios))
		remember_species_policy(observed.name, /datum/species/dragon_matthios, "鎏金巨龙，降低流血和重创估值")
		return
	if(istype(observed, /datum/species/white_stag))
		remember_species_policy(observed.name, /datum/species/white_stag, "白鹿，优先难闪的有效攻击")
		return
	if(istype(observed, /datum/species/gnoll) || istype(observed, /datum/species/shapebear))
		remember_species_policy(observed.name, observed.type, "可见强韧兽形，降低重创估值")
		return
	var/has_head = !!opponent.get_bodypart(BODY_ZONE_HEAD)
	if(!has_head && (!opponent.stat || construct_policy == /obj/item/bodypart/head/dullahan || construct_policy == /datum/species/dullahan))
		remember_species_policy("无头形态", /obj/item/bodypart/head/dullahan, "无头仍在行动，优先攻击躯干与持械臂")
		return
	if(construct_policy == /obj/item/bodypart/head/dullahan && has_head)
		remember_species_policy("还魂者", /datum/species/dullahan, "目击重新接头，斩首仅作控制")
	var/bones = visible_skeletal_form(opponent)
	if(bones)
		// 不区分是否具有脆裂特质，也不根据骨化外形断言其必然惧银。
		var/silver_seen = !!opponent.sunder_light_obj || (construct_policy == /mob/living/carbon/human/species/skeleton && recognized_silver)
		remember_species_policy("骨化人形", /mob/living/carbon/human/species/skeleton, silver_seen ? "外露白骨及银灼，比较银器与头颈攻击" : "外露白骨，优先碎颅或锐刃斩颈", silver_seen)
		return
	// 原生同族检视明确提示血族和薄血。对其他观察者，怪物提示或苍白外观均不足以辨认。
	if(fighter.mind?.has_antag_datum(/datum/antagonist/vampire))
		if(opponent.mind?.has_antag_datum(/datum/antagonist/vampire) || opponent.GetComponent(/datum/component/vampirism/thinblood))
			remember_species_policy("血族", /datum/antagonist/vampire, "同族检视，优先银器", TRUE)
			return
	// 与普通检视的种族显示条件一致。调用 examine 本身会触发熟人和压力等效果。
	var/hidden
	if(HAS_TRAIT(fighter, TRAIT_PROSOPAGNOSIA))
		hidden = "自身脸盲"
	else if(!opponent.real_name || opponent.get_face_name("") != opponent.real_name || (opponent.name in list("未知", "未知男子", "未知女子")))
		hidden = "面容或身份被遮蔽"
	else if(fighter.mind?.has_antag_datum(/datum/antagonist/maniac) || fighter.mind?.has_antag_datum(/datum/antagonist/skeleton))
		hidden = "当前视角无法辨认种族"
	if(hidden)
		switch(construct_policy)
			if(/datum/species/werewolf, /datum/species/shapedragon, /datum/species/dragon_matthios, /datum/species/white_stag, /datum/species/shapebear, /datum/species/gnoll)
				remember_species_policy(null, null, null)
		if(opponent.sunder_light_obj && !recognized_silver)
			remember_species_policy(recognized_species_name, construct_policy || /datum/status_effect/fire_handler/fire_stacks/sunder, "目击银灼，优先银器", TRUE)
		if(!recognized_species_name)
			species_unknown_reason = hidden
		return
	// 对应普通检视 get_villain_text 的公开尸鬼标记，不能在扫描中调用其会触发信号的其他分支。
	if(opponent.mind?.special_role == "尸鬼")
		remember_species_policy("尸鬼", /datum/antagonist/zombie, "检视确认尸鬼，优先头颈", TRUE)
		return
	// 戴盔后即使仍能辨认人种，头面被覆盖也不能据此否定先前亲眼所见的骨化。
	if(construct_policy == /mob/living/carbon/human/species/skeleton && isnull(bones))
		return
	var/policy
	var/evidence
	if(istype(observed, /datum/species/construct/metal/porcelain))
		policy = /datum/species/construct/metal/porcelain
		evidence = "瓷偶，比较头胸重创和斩颈"
	else if(istype(observed, /datum/species/construct/metal))
		policy = /datum/species/construct/metal
		evidence = "金属构装体，优先头部和集中破盔"
	else if(istype(observed, /datum/species/dullahan))
		policy = /datum/species/dullahan
		evidence = "还魂者，斩首仅作控制"
	else if(istype(observed, /datum/species/ooze))
		policy = /datum/species/ooze
		evidence = "软泥，比较头部控制和持械臂断肢"
	else if(istype(observed, /datum/species/goblin))
		if(istype(opponent, /mob/living/carbon/human/species/goblin/npc/large))
			policy = /mob/living/carbon/human/species/goblin/npc/large
			evidence = "大型哥布林，不预支重创优势"
		else
			policy = /datum/species/goblin
			evidence = "哥布林，比较重创和斩颈"
	else if(istype(observed, /datum/species/harpy))
		policy = /datum/species/harpy
		evidence = "哈比，足部表皮按实际防护计入"
	else if(istype(observed, /datum/species/shadekin))
		policy = /datum/species/shadekin
		evidence = "暗影裔，依据公开畏光表现选择快攻"
	var/silver = !!opponent.sunder_light_obj || (recognized_silver && (!recognized_species_name || recognized_species_name == observed.name))
	if(silver && !policy)
		policy = /datum/status_effect/fire_handler/fire_stacks/sunder
		evidence = "目击银灼，优先银器"
	remember_species_policy(observed.name, policy, evidence, silver)

/datum/z121_ai_fight/proc/focus_helmet()
	return ispath(construct_policy, /datum/species/construct/metal)

/datum/z121_ai_fight/proc/species_prefers_head()
	return focus_helmet() || construct_policy == /mob/living/carbon/human/species/skeleton || construct_policy == /datum/antagonist/zombie

/datum/z121_ai_fight/proc/species_artery_value()
	switch(construct_policy)
		if(/datum/species/construct/metal, /datum/species/construct/metal/porcelain, /mob/living/carbon/human/species/skeleton, /datum/antagonist/zombie, /datum/species/shapedragon, /datum/species/white_stag)
			return 0
		if(/datum/species/dragon_matthios)
			return 0.5
	return 1

/datum/z121_ai_fight/proc/species_crit_value()
	switch(construct_policy)
		if(/datum/species/werewolf, /datum/species/dragon_matthios, /datum/species/shapedragon, /datum/species/gnoll, /datum/species/shapebear)
			return 0.5
	return 1

// 乘数只用于已经穿透的那部分战术收益。不能先以 check_zone 合并面部选区。
/datum/z121_ai_fight/proc/species_zone_weight(zone)
	if(!focus_helmet())
		switch(construct_policy)
			if(/mob/living/carbon/human/species/skeleton)
				if(zone == BODY_ZONE_HEAD || zone == BODY_ZONE_PRECISE_SKULL)
					return 1.85
				return check_zone(zone) == BODY_ZONE_HEAD ? 1.25 : (zone == BODY_ZONE_CHEST ? 1 : 0.8)
			if(/datum/antagonist/zombie)
				return check_zone(zone) == BODY_ZONE_HEAD ? 1.4 : 1
			if(/obj/item/bodypart/head/dullahan)
				return zone == BODY_ZONE_CHEST ? 1.15 : 1
		return 1
	var/metal = construct_policy == /datum/species/construct/metal
	switch(zone)
		if(BODY_ZONE_HEAD, BODY_ZONE_PRECISE_SKULL)
			return metal ? 2 : 1.25
		if(BODY_ZONE_PRECISE_L_EYE, BODY_ZONE_PRECISE_R_EYE, BODY_ZONE_PRECISE_MOUTH, BODY_ZONE_PRECISE_NOSE, BODY_ZONE_PRECISE_EARS)
			return metal ? 1.4 : 1.1
		if(BODY_ZONE_PRECISE_NECK)
			return metal ? 1.15 : 1
		if(BODY_ZONE_CHEST)
			return metal ? 0.85 : 1
	return metal ? 0.75 : 1

// 只用自身刃口和预计威力判断斩切资格，不试掷肢解，也不读取对手伤量、心智或易断肢特质。
/datum/z121_ai_fight/proc/species_can_cut(obj/item/weapon, blade_class, power)
	if(!weapon || (blade_class != BCLASS_CHOP && blade_class != BCLASS_CUT) || !weapon.get_sharpness())
		return FALSE
	if(weapon.max_blade_int && weapon.dismember_blade_int)
		var/edge = weapon.blade_int / weapon.dismember_blade_int
		if(edge <= 0.15 || (blade_class == BCLASS_CUT && edge < 0.95))
			return FALSE
		power *= edge
	return power * (blade_class == BCLASS_CHOP ? 1.1 : 1) >= 10

/datum/z121_ai_fight/proc/armed_side(zone)
	if(zone != BODY_ZONE_L_ARM && zone != BODY_ZONE_R_ARM)
		return FALSE
	var/obj/item/held = enemy.get_item_for_held_index(zone == BODY_ZONE_L_ARM ? 1 : 2)
	return held && held.alpha && held.invisibility <= fighter.see_invisible && (held.force_dynamic || held.can_parry)

// 按实际命中格分别计分。附带控制、磨甲及完全被甲吸收的部分均不乘此倍率。
/datum/z121_ai_fight/proc/species_attack_factor(obj/item/weapon, blade_class, zone, crit_eligible = TRUE, can_cut = null, special = FALSE, blessed = null)
	if(!construct_policy)
		return 1
	if(construct_policy == /mob/living/simple_animal/hostile/boss/lich)
		return !special && weapon?.is_silver ? 2 : 1
	var/weight = species_zone_weight(zone)
	var/skull = zone == BODY_ZONE_HEAD || zone == BODY_ZONE_PRECISE_SKULL
	if(recognized_silver && weapon?.is_silver)
		if(isnull(blessed))
			var/datum/component/silverbless/blessing = weapon.GetComponent(/datum/component/silverbless)
			blessed = !!blessing?.is_blessed
		// 祝圣银器将重创替换为裂解。战技不触发普攻的附加银灼。
		if(crit_eligible && blessed)
			weight *= (skull || zone == BODY_ZONE_CHEST) ? 1.55 : 1.35
			crit_eligible = FALSE
			can_cut = FALSE
		else if(!special)
			weight *= 1.25
	if(isnull(can_cut))
		can_cut = !special && species_can_cut(weapon, blade_class, weapon?.force_dynamic)
	var/fracture = crit_eligible && (blade_class in GLOB.fracture_bclasses)
	var/neck = zone == BODY_ZONE_PRECISE_NECK
	switch(construct_policy)
		if(/mob/living/carbon/human/species/skeleton)
			if(can_cut && neck)
				return weight * 2.3
			if(fracture && skull)
				return weight * 1.55
			if(fracture && zone == BODY_ZONE_CHEST)
				return weight * 1.3
			if(crit_eligible && skull && (blade_class in GLOB.stab_bclasses))
				return weight * 1.2
		if(/datum/antagonist/zombie)
			if(can_cut && neck)
				return weight * 1.8
			if(fracture && (neck || skull))
				return weight * 1.35
		if(/datum/species/construct/metal/porcelain, /datum/species/goblin)
			if(can_cut && neck)
				return weight * 1.55
			if(fracture && (skull || zone == BODY_ZONE_CHEST))
				return weight * 1.2
		if(/datum/species/dullahan)
			if(can_cut && neck)
				return weight * 1.35
		if(/datum/species/ooze, /obj/item/bodypart/head/dullahan)
			if((can_cut || fracture) && armed_side(zone))
				return weight * 1.45
			if(skull && fracture && !targeting_disabled())
				return weight * 1.35
	return weight

// 这些修正只与本次意图有关，不以白鹿会力竭或暗影裔必然处于光照中作为前提。
/datum/z121_ai_fight/proc/species_intent_factor(datum/intent/intent)
	if(construct_policy == /datum/species/white_stag || construct_policy == /datum/species/werewolf)
		if(intent.masteritem?.damtype == STAMINA)
			return 0
		if(!intent.dodgeable_intent && construct_policy == /datum/species/white_stag)
			return 1.15
	if(construct_policy == /datum/species/shadekin && !attack_windup(intent))
		if(enemy.has_status_effect(/datum/status_effect/debuff/shadekin_light_sensitivity) || enemy.has_status_effect(/datum/status_effect/debuff/shadekin_daytime_sensitivity))
			return 1.1
	return 1

// 两套评分共用精度、偏移、护位和反馈。只有实际落在头区且能穿透的弱点可以例外竞争。
/datum/z121_ai_fight/proc/stronger_head_choice(list/weak, list/stable)
	return construct_policy == /datum/species/construct/metal && weak?["head_weak"] && !weak["uncertain"] && !weak["gap"] && weak["score"] > stable["score"] * 1.1

// 高频闪避、抓握还击等入口会直接比较所有候选。禁止近分破同分规则放宽头部冒险门槛。
/datum/z121_ai_fight/proc/filter_head_gambles(list/plans)
	var/list/stable
	var/has_head = FALSE
	for(var/list/plan as anything in plans)
		if(plan["head_weak"])
			has_head = TRUE
		else if(!plan["feint"] && counter_strike_reliable(plan) && (!stable || plan["score"] > stable["score"]))
			stable = plan
	if(!has_head || !stable)
		return plans
	var/list/eligible = list()
	for(var/list/plan as anything in plans)
		if(!plan["head_weak"] || stronger_head_choice(plan, stable))
			eligible += list(plan)
	return eligible

// 稳定候选先保留，战技安全系数、补步和攻击时机折价后才能做最后比较。
/datum/z121_ai_fight/proc/compare_head_options(list/options, list/stable)
	if(construct_policy != /datum/species/construct/metal || !length(stable))
		return stable
	var/list/best
	for(var/list/plan as anything in stable)
		if(!best || plan["score"] > best["score"])
			best = plan
	var/list/heads = list()
	for(var/list/plan as anything in options)
		if(!plan["parry_risk"] && stronger_head_choice(plan, best))
			heads += list(plan)
	return length(heads) ? heads : stable

/datum/z121_ai_fight/proc/head_skip_reason(guarded_zone, allowed, through)
	if(guarded_zone == BODY_ZONE_HEAD)
		return "盾护头部"
	if(!allowed)
		return "无法触及或招式受限"
	if(through)
		return "其他部位收益更高"
	if(helmet_pressure_paused())
		return "连续磨盔无效"
	return "头部防护过厚"

// 记下同一候选的两种评分。后续射程覆盖率、等待成本和战技风险按相同比例折算。
/datum/z121_ai_fight/proc/set_species_scores(list/plan, list/aim, generic, peak)
	plan["species_score"] = plan["score"]
	plan["generic_score"] = generic
	plan["generic_peak"] = peak
	plan["species_changed"] = aim["species_changed"]
	plan["head_weak"] = aim["head_weak"]
	plan["first_head_weak"] = aim["first_head_weak"]
	plan["second_head_weak"] = aim["second_head_weak"]
	plan["head_fallback"] = aim["head_fallback"]

// 只在确定出招时对照同轮候选，沿用原来的换手和近分规则，不再调用原生操作或重新预选。
/datum/z121_ai_fight/proc/compare_species_choice(list/chosen, list/plans)
	if(!construct_policy || !chosen["species_score"])
		return
	var/list/alternatives = list()
	for(var/list/option as anything in plans)
		if(option["gap"] || option["step"] || option["utility"] || option["score"] <= 0 || option["extra_head_option"])
			continue
		var/list/raw = option.Copy()
		if(option["species_score"])
			raw["score"] = option["score"] * option["generic_peak"] / option["species_score"]
		raw["head_weak"] = FALSE
		alternatives += list(raw)
	var/list/best = pressure_choice(alternatives)
	if(best && (best["intent"] != chosen["intent"] || best["special"] != chosen["special"] || best["paired"] != chosen["paired"] || best["mode"] != chosen["mode"] || best["feint"] != chosen["feint"]))
		chosen["species_move_changed"] = TRUE
		chosen["species_changed"] = TRUE
	chosen["generic_score"] *= chosen["score"] / chosen["species_score"]
	chosen["generic_peak"] *= chosen["score"] / chosen["species_score"]
	chosen["species_score"] = chosen["score"]
