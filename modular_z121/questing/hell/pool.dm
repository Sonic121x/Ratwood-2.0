SUBSYSTEM_DEF(z121_hell_pool)
	name = "地狱委托"
	dependencies = list(/datum/controller/subsystem/questpool)
	wait = QUEST_POOL_REGEN_INTERVAL
	ss_flags = SS_KEEP_TIMING | SS_BACKGROUND
	runlevels = RUNLEVEL_GAME

/datum/controller/subsystem/z121_hell_pool/Initialize()
	refresh_listing()
	return SS_INIT_SUCCESS

/datum/controller/subsystem/z121_hell_pool/fire(resumed)
	refresh_listing()

/datum/controller/subsystem/z121_hell_pool/proc/refresh_listing()
	// 签约会把委托移出公共池，进行中的委托不占待接名额。
	var/has_listing = FALSE
	for(var/datum/quest/kill/z121_hell/listed in SSquestpool.pool.Copy())
		if(!has_listing && !QDELETED(listed) && listed.get_lapse_time() >= world.time && listed.hell_landmark())
			has_listing = TRUE
			continue
		SSquestpool.pool -= listed
		SSquestpool.log_event("reroll", "撤下失效或多余的地狱委托")
		record_round_statistic(STATS_CONTRACTS_REROLLED)
		qdel(listed)
	if(has_listing)
		return

	// 只借用突袭地标。指定地区可避免原查找函数在无空位时回退到已占用的地点。
	for(var/datum/threat_region/candidate as anything in shuffle(SSregionthreat.threat_regions))
		if(!candidate.region_name || !candidate.allows_quest_type(QUEST_RAID))
			continue
		var/datum/quest/kill/z121_hell/contract = new
		var/obj/effect/landmark/quest_spawner/landmark = find_quest_landmark(QUEST_RAID, candidate.region_name, contract)
		if(!landmark || !contract.preview(landmark) || contract.hell_landmark() != landmark)
			qdel(contract)
			continue
		if(locate(/datum/quest/kill/z121_hell) in SSquestpool.pool)
			qdel(contract)
			return
		contract.created_at = world.time + rand(0, QUEST_POOL_STALE_JITTER)
		contract.issued_day = GLOB.dayspassed
		// 专属类型不参加普通地区击杀配额，签约和交卷仍走原台账。
		SSquestpool.pool += contract
		record_round_statistic(STATS_CONTRACTS_GENERATED)
		record_round_statistic(STATS_CONTRACTS_GENERATED_POOL)
		SSquestpool.log_event("generate", "地狱委托「[contract.title]」，地点 [get_building_display(contract.target_spawn_area)]，保底赏金 [contract.reward_amount] 枚玛门币")
		return
