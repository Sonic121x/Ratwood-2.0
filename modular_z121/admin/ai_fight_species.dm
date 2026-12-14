// 只在已确认接触时更新。对同一目标的公开识别随本场会话保留，跨层或遮脸不重置。
/datum/z121_ai_fight
	var/recognized_species_name
	var/species_seen_at
	var/species_unknown_reason = "尚未辨认"
	var/construct_policy
	var/construct_revision = 0

/datum/z121_ai_fight/proc/recognize_enemy_species()
	if(istype(duel, /datum/z121_practice_round/combat_dummy))
		return
	var/mob/living/carbon/human/opponent = enemy
	if(!istype(opponent))
		species_unknown_reason = "非人形目标"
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
		if(!recognized_species_name)
			species_unknown_reason = hidden
		return
	var/datum/species/observed = opponent.dna?.species
	if(!observed?.name)
		return
	var/policy
	if(istype(observed, /datum/species/construct/metal/porcelain))
		policy = /datum/species/construct/metal/porcelain
	else if(istype(observed, /datum/species/construct/metal))
		policy = /datum/species/construct/metal
	if(construct_policy == policy && recognized_species_name == observed.name)
		return
	recognized_species_name = observed.name
	if(isnull(species_seen_at))
		species_seen_at = world.time
	species_unknown_reason = policy ? null : "沿用通用策略"
	cached_ratings = null
	if(construct_policy == policy)
		return
	construct_policy = policy
	construct_revision++
	reset_helmet_pressure()

// 乘数只用于已经穿透的那部分战术收益。不能先以 check_zone 合并面部选区。
/datum/z121_ai_fight/proc/species_zone_weight(zone)
	if(!construct_policy)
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
