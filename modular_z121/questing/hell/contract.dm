/datum/quest/kill/z121_hell
	quest_type = Z121_HELL_TYPE
	quest_difficulty = Z121_HELL_DIFFICULTY
	source = QUEST_SOURCE_POOL
	faction_id = QUEST_FACTION_BLEAKISLE_REAVER
	threat_bands_cleared = QUEST_BANDS_RAID
	progress_required = Z121_HELL_WAVES
	kills_count_progress = FALSE
	var/list/wave_threats = list()
	var/list/wave_enlightened = list()
	var/minimum_combat_reward = 0
	var/rewarded_waves = 0

/datum/quest/kill/z121_hell/preview(obj/effect/landmark/quest_spawner/landmark)
	if(QDELETED(landmark) || pending_landmark_ref)
		return FALSE
	pending_landmark_ref = WEAKREF(landmark)
	region = landmark.region
	// 预留能容纳最大编队的地点，路过的玩家和生物不影响上架。
	if(!hell_landmark() || length(hell_spawn_tiles(landmark, TRUE)) < 12)
		return FALSE
	target_spawn_area = get_area_name(get_turf(landmark))
	// 专属类型不参与原有地区阵营抽选，卷轴和敌人复用荒岛劫掠者阵营。
	faction = get_quest_faction(faction_id)
	if(!faction)
		return FALSE
	finalize_preview_title()
	deposit_amount = calculate_deposit()
	for(var/wave_number in 1 to Z121_HELL_WAVES)
		var/group_threat = 0
		for(var/mob_path in hell_squad(wave_number))
			group_threat += initial_threat_point(mob_path)
		if(!group_threat)
			return FALSE
		wave_threats += group_threat
		wave_enlightened += 1
		minimum_combat_reward += group_threat + Z121_HELL_BONUS
	reward_amount = calculate_reward()
	return TRUE

/datum/quest/kill/z121_hell/proc/hell_landmark()
	var/obj/effect/landmark/quest_spawner/landmark = pending_landmark_ref?.resolve()
	if(!landmark || landmark.claimed_by?.resolve() != src || !get_turf(landmark))
		return null
	if(!region || landmark.region != region || !(QUEST_RAID in landmark.quest_type) || world.time < landmark.cooldown_until)
		return null
	return landmark

/datum/quest/kill/z121_hell/can_claim(mob/living/user)
	return ..() && !materialized && get_lapse_time() >= world.time && !!hell_landmark()

/datum/quest/kill/z121_hell/claim_failure_reason(mob/living/user)
	if(get_lapse_time() < world.time || !hell_landmark())
		return "这份地狱委托已失效，请等待台账更新。"
	return ..()

/datum/quest/kill/z121_hell/materialize(obj/effect/landmark/quest_spawner/landmark)
	// 签约成功后台账才会发放卷轴，敌人由携卷抵达事件触发。
	return !materialized && landmark && landmark == hell_landmark()

/datum/quest/kill/z121_hell/get_title()
	return "击退荒岛劫掠者的三波攻势"

/datum/quest/kill/z121_hell/get_objective_text()
	var/base = get_base_reward()
	return "每波需签约者携卷到场。任务点 [Z121_HELL_RANGE] 格内有 1～2 人、3～4 人、5 人以上时，分别迎战 4、8、12 名敌人，其中四分之一获得 AI 点化和红眼。三波共限 [Z121_HELL_LIMIT / (1 MINUTES)] 分钟，波间休整 [Z121_HELL_BREAK / (1 SECONDS)] 秒。税前赏金 [base + minimum_combat_reward]～[base + 3 * minimum_combat_reward] 枚玛门币。"

/datum/quest/kill/z121_hell/calculate_deposit()
	return QUEST_DEPOSIT_HARD

/datum/quest/kill/z121_hell/get_additional_reward(turf/origin_turf, turf/target_turf)
	var/amount = 0
	for(var/i in 1 to Z121_HELL_WAVES)
		amount += wave_threats[i] + wave_enlightened[i] * Z121_HELL_BONUS
	return amount

// 尚未开战的波次按一组保底。每波完成点化后，仅以本波实数替换一次。
/datum/quest/kill/z121_hell/proc/record_wave_reward(wave_number, threat_points, enlightened_count)
	if(QDELETED(src) || complete || failed || wave_number != current_wave || wave_number < 1 || wave_number > Z121_HELL_WAVES)
		return FALSE
	if(wave_number != rewarded_waves + 1 || threat_points <= 0 || enlightened_count <= 0)
		return FALSE
	wave_threats[wave_number] = threat_points
	wave_enlightened[wave_number] = enlightened_count
	rewarded_waves = wave_number
	reward_amount = calculate_reward()
	return TRUE
