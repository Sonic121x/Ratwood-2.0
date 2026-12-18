// 来招记录只读本次真实出手和结算。不得供观察、反制、预判选区等决策查询。
/datum/z121_pawn_vision_report
	var/last_observation
	var/observations = 0
	var/list/turns = list()
	var/search_turn_at
	var/found_on_turn = 0
	var/list/start_sight = list()
	var/list/end_sight = list()
	var/list/hit_sight = list()
	var/pending_sight
	var/rear_hits = 0
	var/frontal_defenses = 0

/datum/z121_ai_fight
	var/datum/z121_pawn_vision_report/vision_report
	var/vision_memory_steps = 0

// 走位与出招可以在同一拍多次复核。只统计至少有一次实际目击的拍数。
/datum/z121_ai_fight/proc/vision_contact(visible)
	if(!vision_report)
		if(!uses_pawn_vision())
			return
		vision_report = new
	if(!visible)
		vision_report.search_turn_at = null
		return
	if(vision_report.last_observation != world.time)
		vision_report.last_observation = world.time
		vision_report.observations++
	if(vision_report.search_turn_at == world.time)
		vision_report.found_on_turn++
	vision_report.search_turn_at = null

/datum/z121_ai_fight/proc/vision_turned(reason)
	if(!vision_report)
		return
	vision_report.turns[reason]++
	if(is_searching())
		vision_report.search_turn_at = world.time
	dummy_record?.event("观察转身", reason)

// 墙体、光照、隐形等条件优先。只有原本能看见而被方向遮挡时，才归为方向盲区。
/datum/z121_ai_fight/proc/incoming_sight()
	if(QDELETED(enemy) || enemy != duel.target || !isturf(enemy.loc) || !isturf(fighter.loc))
		return "未知"
	if(!z121_fight_enemy_awake(fighter) || !z121_visible_in_view(fighter, enemy, combat_view()))
		return "其他遮挡"
	if(!pawn_cone_contains(enemy))
		return "方向盲区"
	return enemy.InCone(fighter, pawn_step_facing || fighter.dir) ? "正面可见" : "侧后可见"

// 调用方已按本次意图和实际攻击回执去重。起手未获结果时，在下一击或归档时计为未知。
/datum/z121_ai_fight/proc/vision_incoming(result, list/row)
	if(!vision_report || !uses_pawn_vision() || (!dummy_record && istype(duel, /datum/z121_practice_round/combat_dummy)))
		return
	var/sight = incoming_sight()
	if(!result)
		if(vision_report.pending_sight)
			vision_report.end_sight["未知"]++
		vision_report.start_sight[sight]++
		vision_report.pending_sight = sight
		return
	var/began = vision_report.pending_sight
	vision_report.pending_sight = null
	if(!began)
		began = "未知"
		vision_report.start_sight[began]++
	vision_report.end_sight[sight]++
	if(row)
		row["来招起手"] = began
		row["来招结算"] = sight
	if(result == "hit")
		vision_report.hit_sight[sight]++
		// 与原生背后击昏同样只计正后方。倒地时背后可能可见，侧面也可能被头盔遮挡。
		if(sight != "未知" && fighter.dir == turn(get_dir(fighter, enemy), 180))
			vision_report.rear_hits++
			if(row)
				row["背后受击"] = "是"
	else if(sight == "正面可见" && (result in list("parry", "dodge", "bind")))
		vision_report.frontal_defenses++

/datum/z121_ai_fight/proc/vision_metrics()
	var/list/ends = vision_report.end_sight.Copy()
	if(vision_report.pending_sight)
		ends["未知"]++
	var/lost = recap_lost_time + (is_searching() ? world.time - lost_at : 0)
	var/tracked = world.time - recap_clock_start - lost
	var/swings = 0
	for(var/intent in recap_intents)
		swings += recap_intents[intent]
	var/defended = vision_report.frontal_defenses
	var/contests = defended + (vision_report.hit_sight["正面可见"] || 0)
	return list(
		"实际目击拍数" = vision_report.observations, "转身依据" = vision_report.turns.Copy(),
		"搜索转身同拍重获" = vision_report.found_on_turn, "凭记忆退步" = vision_memory_steps,
		"回看退路" = vision_report.turns["回看退路"] || 0,
		"失联" = recap_lost_count, "失联秒数" = z121_dummy_record_seconds(lost), "重新发现" = recap_reacquired,
		"平均重获秒数" = recap_reacquired ? z121_dummy_record_seconds(recap_lost_time / recap_reacquired) : "无样本",
		"因失联取消攻击" = recap_lost_attacks,
		"锁定期间每分钟普攻" = tracked > 0 ? round(swings * (1 MINUTES) / tracked, 0.1) : "无样本",
		"普攻来招起手" = vision_report.start_sight.Copy(), "普攻来招结算" = ends,
		"受击时可见性" = vision_report.hit_sight.Copy(), "背后受击" = vision_report.rear_hits,
		"正面可见来招招架闪避交缠成功" = defended,
		"正面可见来招防守成功率（仅计化解或命中，%）" = contests ? round(100 * defended / contests, 0.1) : "无样本",
	)

/datum/z121_ai_fight/proc/vision_recap_lines()
	var/list/stats = vision_metrics()
	return list(
		"感知　实际目击 [vision_report.observations] 拍，平均重获耗时 [stats["平均重获秒数"]]（秒），搜索转身同拍重获 [vision_report.found_on_turn] 次，凭记忆退步 [vision_memory_steps] 次。",
		"转身依据　[format_recap_counts(vision_report.turns)]。",
		"普攻来招起手　[format_recap_counts(vision_report.start_sight)]。结算时　[format_recap_counts(stats["普攻来招结算"])]。",
		"受击时可见性　[format_recap_counts(vision_report.hit_sight)]。背后受击 [vision_report.rear_hits] 次。",
	)
