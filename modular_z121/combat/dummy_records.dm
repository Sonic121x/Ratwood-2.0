// 内存索引供管理员查找。账号和角色名不进入匿名报告、时间线及日志。
GLOBAL_LIST_EMPTY(z121_dummy_records)

#include "ai_records_weapons.dm"

/datum/z121_practice_round/combat_dummy
	var/record_challenge = FALSE

/datum/z121_ai_fight
	var/datum/z121_dummy_record/dummy_record

/datum/z121_melee_attempt
	var/list/dummy_strike

/datum/z121_dummy_record
	var/datum/weakref/session_ref
	var/archived = FALSE
	var/sustained = FALSE
	var/list/phase_totals
	var/account
	var/character_name
	var/started
	var/list/report
	var/list/events = list()
	var/omitted = 0
	var/list/vitals = list("回气次数" = 0, "力竭次数" = 0)
	var/list/steps = list("接近" = 0, "后撤" = 0, "横移" = 0)
	var/clashes = 0
	var/failed_casts = 0
	var/damaging_casts = 0
	var/wave_hits = 0
	var/knockouts = 0
	var/challenger_knockouts = 0
	var/armor_drops = 0
	var/aim_changes = 0
	var/last_aim
	var/next_exhaustion = 0
	var/reserve
	var/parry_failures = 0
	var/parry_ineligible = 0
	var/dodge_failures = 0
	var/list/cast_event
	var/list/incoming_event
	var/track_rest_footwork = FALSE
	var/list/rest_hold_event
	var/rest_hold_end
	var/list/rest_decisions = list()
	var/last_rest_action
	var/last_rest_reason
	var/last_rest_action_at

// 统计的异常不能阻止 AI 启动或安全对练归还生命状态。
/datum/z121_practice_round/combat_dummy/proc/start_challenge_record()
	if(!record_challenge || countdown || ending || !fight || fight.dummy_record)
		return
	try
		fight.dummy_record = new
		fight.dummy_record.start(fight, src)
	catch(var/exception/error)
		QDEL_NULL(fight.dummy_record)
		log_runtime("战斗人偶记录初始化失败：[error]")

/datum/z121_practice_round/combat_dummy/proc/archive_challenge_record(reason)
	var/datum/z121_dummy_record/record = fight.dummy_record
	try
		// 父级 finish 已收齐普通攻击和伤害回执。与管理员复盘一致，只收尾一次。
		fight.finish_pursuit_metrics(reason)
		fight.finish_recap_actions()
		record.archive(fight, reason, src)
	catch(var/exception/error)
		log_runtime("战斗人偶记录归档失败：[error]")
	QDEL_NULL(fight.dummy_record)

/datum/z121_ai_fight/proc/start_combat_record()
	if(duel || dummy_record)
		return
	try
		dummy_record = new
		dummy_record.start(src)
	catch(var/exception/error)
		QDEL_NULL(dummy_record)
		log_runtime("AI战斗记录初始化失败：[error]")

/datum/z121_ai_fight/proc/archive_combat_record(reason)
	if(duel || !dummy_record || dummy_record.archived)
		return
	try
		finish_attack_outcome()
		finish_pursuit_metrics(reason)
		finish_recap_actions()
		dummy_record.archive(src, reason)
	catch(var/exception/error)
		log_runtime("AI战斗记录归档失败：[error]")

/datum/z121_dummy_record/proc/start(datum/z121_ai_fight/fight, datum/z121_practice_round/combat_dummy/practice)
	session_ref = WEAKREF(fight)
	started = fight.recap_clock_start
	var/mob/living/carbon/human/body = fight.fighter
	var/mob/living/participant = practice ? practice.target : body
	account = fight.npc_pilot ? fight.npc_pilot.assigned_by : participant.ckey
	character_name = participant.real_name
	sustained = fight.sustained_combat()
	// 离线、换身或人偶被删除时，结算阶段可能已失去控制权。按开场资格保留本场统计。
	track_rest_footwork = fight.uses_rest_footwork()
	report = list("版本" = 19, "来源" = practice ? "[practice.difficulty.label]人偶" : (fight.npc_pilot ? "点化NPC" : "AI代打"))
	if(sustained)
		phase_totals = list("正常交锋" = empty_phase(), "失能追击" = empty_phase())
	if(practice)
		var/datum/z121_practice_config/combat_dummy/config = practice.settings.config
		report["模板"] = config.preset_name()
		report["流派"] = config.tier ? report["模板"] : "不适用"
		report["角色实力"] = config.tier_name()
		report["配置"] = config.is_customized() ? "已调整" : "原始"
		report["难度"] = practice.difficulty.label
		if(practice.mirror_opening_report)
			report["镜像核对"] = practice.mirror_opening_report
		report["模式"] = practice.lethal ? "真实厮杀" : "安全对练"
		report["人偶开场"] = z121_dummy_record_config(body)
		report["挑战者开场"] = z121_dummy_record_config(practice.target, fight)
	else
		report["模板"] = fight.npc_pilot ? "[body.type]" : "管理员当前身体"
		report["配置"] = "现有装备"
		report["模式"] = fight.npc_pilot ? "点化持续进攻" : "实战"
		report["AI开场"] = z121_dummy_record_config(body)
	report["进攻策略"] = "保留防御，择机破防"
	report["作战风格"] = fight.style_name()
	record_hands(body, TRUE)
	sample(body)
	vitals["开场耐力"] = vitals["结束耐力"]
	vitals["开场精力"] = body.energy
	vitals["开场耐力上限"] = body.max_stamina
	vitals["开场精力上限"] = body.max_energy
	RegisterSignal(body, COMSIG_ITEM_DROPPED, PROC_REF(equipment_dropped))

/datum/z121_dummy_record/proc/equipment_dropped(mob/source, obj/item/item)
	SIGNAL_HANDLER
	// 手持武器走原有的掉落、找回回执，不把换手或收纳算成缴械。
	if(istype(item, /obj/item/clothing) && item.loc != source)
		armor_drops++
		event("装备脱落", initial(item.name))

/datum/z121_dummy_record/proc/ai_result(reason, practice)
	if(!practice)
		if(findtext(reason, "平局") == 1)
			return "平局"
		if(findtext(reason, "自身") == 1)
			return "落败"
		if(reason == "敌人呈现死亡表象，停止交战。")
			return "表观死亡停手"
		if(reason == "已交战的敌人均已死亡。" || reason == "所有敌人均已失去战斗能力。" || (findtext(reason, "目标") == 1 && !findtext(reason, "离场")))
			return "胜利"
		if(findtext(reason, "失去全部敌人视野") == 1)
			return "失联"
		if(findtext(reason, "已接回") || findtext(reason, "手动") || findtext(reason, "已退出战斗模式"))
			return "主动中止"
		return "中止"
	// 场次的结束文案从挑战者视角书写。弃战与正常击败分开。
	if(findtext(reason, "违规中止，") == 1)
		return "违规中止"
	if(findtext(reason, "胜利，") == 1)
		return "落败"
	if(findtext(reason, "落败，") == 1)
		return "胜利"
	if(findtext(reason, "平局，") == 1)
		return "平局"
	if(findtext(reason, "弃战，") == 1)
		return "挑战者弃战"
	if(findtext(reason, "主动结束，") == 1)
		return "主动中止"
	return "中止"

/datum/z121_dummy_record/proc/archive(datum/z121_ai_fight/fight, reason, datum/z121_practice_round/combat_dummy/practice)
	if(archived)
		return
	archived = TRUE
	var/static/serial = 0
	fight.cancel_special_wait("战斗结束")
	fight.close_rest_observation()
	fight.finish_early_bind("结束时未确认", restore_posture = FALSE)
	sample(fight.fighter)
	// 最后一击可能在下一次 AI 轮询前结束场次，补记尚未消费的状态信号。
	knockout(fight.own_condition?.pending, !sustained && fight.enemy_condition?.pending)
	var/elapsed = world.time - started
	var/minutes = round(elapsed / (1 MINUTES))
	var/seconds = round((elapsed % (1 MINUTES)) / (1 SECONDS))
	report["结束时间"] = time_stamp()
	report["时长"] = "[minutes < 10 ? "0" : ""][minutes]:[seconds < 10 ? "0" : ""][seconds]"
	report["时长秒"] = elapsed / (1 SECONDS)
	report["场次"] = ++serial
	report["AI结果"] = ai_result(reason, practice)
	if(practice?.wrestling_violation)
		report["违规动作"] = practice.wrestling_violation
	report[practice ? "结束原因（挑战者视角）" : "结束原因"] = reason
	report[practice ? "人偶体力" : "AI体力"] = vitals
	report["实际使用武器"] = used_weapons
	if(sustained)
		report["持续进攻"] = fight.pursuit_metrics
		report["按出手时主攻目标状态统计"] = phase_summary()
	report["全场统计"] = fight.dummy_record_metrics(practice)
	report["多人交战"] = fight.group_metrics()
	report["事件省略数"] = omitted
	report["时间线"] = ordered_events()
	// 战果以恢复前的身体为准。恢复完成后再封存匿名结果，避免重复执行恢复。
	if(practice?.safety)
		practice.restore_player()
	if(practice?.limb_stress_report)
		report["安全对练断肢心情"] = practice.limb_stress_report
	// deep_copy_list 会把顺序表里的子表重新写成关联键。只编码一次，计时器之后改写
	// 回执也不会变更归档。管理员查询所需的身份、索引均不进入匿名快照。
	var/payload = json_encode(report)
	var/list/item = list("id" = serial, "account" = account, "character" = character_name, "index" = z121_combat_record_index(report), "payload" = payload, "ended_at" = world.time)
	// 以来源分别淘汰最早一场，仍按全局递增编号查询，避免旧窗口串场。
	var/count = 0
	for(var/i = length(GLOB.z121_dummy_records), i >= 1, i--)
		var/list/prior = GLOB.z121_dummy_records[i]
		if((prior["index"]?["source"] || prior["data"]?["来源"] || "大师人偶") != report["来源"])
			continue
		count++
		if(count >= 100)
			GLOB.z121_dummy_records.Cut(i, i + 1)
			break
	GLOB.z121_dummy_records += list(item)
	if(!GLOB.log_directory)
		log_runtime("AI战斗记录未写入，当前没有可用的本局日志目录。")
		return
	// 跟随本局日志目录，原始日志模式不加时间戳前缀，确保每一行都是独立 JSON。
	var/error = rustg_log_write("[GLOB.log_directory]/z121_ai_combat.jsonl", "[payload]\n", "false")
	if(error)
		log_runtime("AI战斗记录写入失败：[error]")

// 耐力原生字段表示已消耗的部分，精力原生字段表示剩余量。
/datum/z121_dummy_record/proc/sample(mob/living/body)
	if(!body)
		return
	if(!archived && ishuman(body))
		record_hands(body)
	var/available = max(0, body.max_stamina - body.stamina)
	vitals["结束耐力"] = available
	vitals["结束精力"] = body.energy
	vitals["结束耐力上限"] = body.max_stamina
	vitals["结束精力上限"] = body.max_energy
	if(isnull(vitals["最低观测耐力"]) || available < vitals["最低观测耐力"])
		vitals["最低观测耐力"] = available
	if(isnull(vitals["最低观测精力"]) || body.energy < vitals["最低观测精力"])
		vitals["最低观测精力"] = body.energy

/datum/z121_dummy_record/proc/exhausted(mob/living/body)
	if(world.time >= next_exhaustion)
		vitals["力竭次数"]++
		event("力竭")
	next_exhaustion = body.last_fatigued

/datum/z121_dummy_record/proc/event(kind, detail)
	var/list/row = list("秒" = (world.time - started) / (1 SECONDS), "事件" = kind)
	var/datum/z121_ai_fight/fight = session_ref?.resolve()
	if(fight)
		row[sustained ? "可见威胁数" : "可见敌人数"] = fight.group_visible_count
		row["交锋阶段"] = fight.pace_phase
		if(fight.enemy)
			row["当前目标"] = fight.foe_label(fight.enemy)
		if(kind == "重新发现目标" && fight.vision_report && fight.is_searching())
			row["失联秒数"] = z121_dummy_record_seconds(world.time - fight.lost_at)
	if(detail)
		row["说明"] = detail
	var/mob/living/body = fight?.fighter
	row["剩余耐力"] = body ? round(max(0, body.max_stamina - body.stamina), 0.1) : vitals["结束耐力"]
	row["剩余精力"] = vitals["结束精力"]
	if(!isnull(reserve))
		row["最近防御储备"] = reserve
	// 前 32 条固定，余下 224 条原位循环覆盖。只在归档时还原顺序。
	if(length(events) == 256)
		events[33 + omitted % 224] = row
		omitted++
	else
		events += list(row)
	return row

/datum/z121_dummy_record/proc/ordered_events()
	var/oldest = 33 + omitted % 224
	if(oldest == 33)
		return events
	return events.Copy(1, 33) + events.Copy(oldest) + events.Copy(33, oldest)

/datum/z121_dummy_record/proc/recovery(threshold, previous, current)
	reserve = threshold
	if(previous != current)
		if(current)
			vitals["回气次数"]++
		var/list/row = event("体力管理", current ? "开始回气" : "结束回气")
		if(track_rest_footwork)
			last_rest_action = null
			rest_hold_event = null
			record_rest_action(current ? "开始回气" : "重新接敌", current ? "预留防守耐力" : "已达到复攻门槛", row)

// 事件按时间截断，原因按整场累计。只接受有限的动作、原因名称，不拼入角色名或实时数值。
/datum/z121_ai_fight/proc/note_rest_decision(action, reason)
	if(!dummy_record?.track_rest_footwork || dummy_record.archived || !recovering_stamina)
		return
	if(action == dummy_record.last_rest_action && reason == dummy_record.last_rest_reason && dummy_record.last_rest_action_at == world.time)
		return
	dummy_record.last_rest_action = action
	dummy_record.last_rest_reason = reason
	dummy_record.last_rest_action_at = world.time
	dummy_record.record_rest_action(action, reason, dummy_record.event("回气[action]", reason))

/datum/z121_dummy_record/proc/record_rest_action(action, reason, list/row)
	var/list/causes = rest_decisions[action]
	if(!causes)
		causes = list()
		rest_decisions[action] = causes
	causes[reason]++
	if(row["说明"] != reason)
		row["决策原因"] = reason
	var/datum/z121_ai_fight/fight = session_ref?.resolve()
	if(!fight)
		return
	row["复攻门槛"] = round(fight.rest_resume_budget, 0.1)
	if(!fight.is_searching() && fight.entry_enemy_reach && fight.last_seen_tile && isturf(fight.fighter?.loc) && fight.last_seen_tile.z == fight.fighter.z)
		row["观测距离"] = get_dist(fight.fighter, fight.last_seen_tile)
		row["观测射程"] = fight.entry_enemy_reach

// 只合并前后连续、原因相同且确实未移动的样本，避免每拍新增一条留步事件。
/datum/z121_dummy_record/proc/rest_hold_sample(reason, sample_start)
	if(!rest_hold_event || rest_hold_end != sample_start || rest_hold_event["说明"] != reason)
		rest_hold_event = event("回气留步", reason)
		record_rest_action("守位", reason, rest_hold_event)
		rest_hold_event["开始秒"] = z121_dummy_record_seconds(sample_start - started)
	rest_hold_end = world.time
	rest_hold_event["留步秒数"] = round((world.time - started) / (1 SECONDS) - rest_hold_event["开始秒"], 0.01)

/datum/z121_dummy_record/proc/step_taken(turf/origin, turf/destination, turf/contact, running, evading, purpose, ready_before, ready_after)
	if(!contact || contact.z != origin.z)
		return
	var/before = get_dist(origin, contact)
	var/after = get_dist(destination, contact)
	var/motion = after == before ? "横移" : (after < before ? "接近" : "后撤")
	steps[motion]++
	var/list/row = event("走位", "[evading ? "避险" : ""][running ? "短跑" : "步行"]·[motion]")
	row["移动前距离"] = before
	row["移动后距离"] = after
	row["移动目的"] = purpose
	if(purpose == "一步断线" || purpose == "连续断线")
		var/datum/z121_ai_fight/session = session_ref?.resolve()
		if(length(session?.rest_escape_path))
			row["计划步数"] = session.rest_escape_length
			row["已走步数"] = session.rest_escape_walked + 1
			row["剩余步数"] = max(0, length(session.rest_escape_path) - 1)
	row["移动前可主动后退"] = ready_before ? "是" : "否"
	row["移动后可主动后退"] = ready_after ? "是" : "否"

// 选招表本身含武器 REF 和意图对象。只从复核通过的选择复制评分和现有的依据说明。
/datum/z121_dummy_record/proc/choice(list/row, list/choice)
	if(!choice)
		return
	row["评分"] = choice["评分"]
	row["预计命中用时秒"] = choice["预计命中用时秒"]
	row["选择与备选"] = html_decode(choice["summary"])

/datum/z121_dummy_record/proc/strike(datum/z121_melee_attempt/attempt, datum/intent/intent, paired)
	var/list/row
	if(paired)
		row = event("双持追加", initial(intent.name))
	else
		row = event("普攻", initial(intent.name))
		choice(row, attempt.choice_row)
	if(sustained)
		if(attempt.after_death)
			row["交战阶段"] = "死亡后出手"
			if(!phase_totals["死亡后出手"])
				phase_totals["死亡后出手"] = empty_phase()
		else
			row["交战阶段"] = attempt.disabled_target ? "失能追击" : "正常交锋"
	record_swing(row, attempt.weapon_ref?.resolve(), paired)
	var/datum/rmb_intent/mode = attempt.mode_type
	if(mode)
		row["姿态"] = initial(mode.name)
	row["距离"] = attempt.distance
	row["开场手位"] = attempt.side_hand ? "副手" : "主手"
	if(attempt.aimed_zone)
		row["瞄准"] = parse_zone(attempt.aimed_zone)
		if(last_aim && last_aim != attempt.aimed_zone)
			aim_changes++
		last_aim = attempt.aimed_zone
	if(attempt.counter_window)
		row["反击"] = "是"
	if(attempt.strike_kind)
		row["预期收益"] = attempt.strike_kind
	if(attempt.after_parries)
		row["对手近期防守"] = "频繁招架"
	else if(attempt.after_dodges)
		row["对手近期防守"] = "频繁闪避"
	row["结果"] = "未确认"
	attempt.dummy_strike = row

/datum/z121_dummy_record/proc/start_cast(datum/special_intent/special, list/selection, distance, obj/item/weapon)
	cast_event = event("进攻战技", initial(special.name))
	describe_weapon(cast_event, weapon)
	var/datum/z121_ai_fight/fight = session_ref?.resolve()
	if(sustained)
		cast_event["交战阶段"] = fight?.cast_disabled_target ? "失能追击" : "正常交锋"
	var/path = special.custom_skill || (weapon ? weapon.associated_skill : /datum/skill/combat/unarmed)
	if(fight?.fighter && path)
		var/datum/skill/skill = GetSkillRef(path)
		cast_event["技能"] = initial(skill.name)
		cast_event["有效等级"] = fight.fighter.get_skill_level(path)
	cast_event["距离"] = distance
	cast_event["结果"] = "未确认"
	choice(cast_event, selection)

/datum/z121_dummy_record/proc/finish_cast(succeeded)
	if(!cast_event)
		return
	cast_event["结果"] = succeeded ? "已发动，未确认命中" : "未成功发动"
	if(!succeeded)
		failed_casts++
		cast_event = null
	else
		weapon_stat(cast_event, "进攻战技")

/datum/z121_dummy_record/proc/knockout(own, opponent)
	if(own)
		knockouts++
		event("AI晕厥")
	if(opponent)
		challenger_knockouts++
		event("目标晕厥")

/datum/z121_dummy_record/proc/defended(kind)
	if(kind == "架反")
		clashes++
	return event("成功防御", kind)

// 只记原生实际走到判定的招架和闪避，不能把所有受击都反推成一次防守失败。
/datum/z121_dummy_record/proc/failed_defense(parry)
	if(parry)
		parry_failures++
	else
		dodge_failures++
	event("防守判定未通过", parry ? "招架" : "闪避")

/datum/z121_dummy_record/proc/received(zone)
	incoming_event = event("AI被普攻命中", parse_zone(zone))
	return incoming_event

/datum/z121_dummy_record/proc/wave_hit()
	wave_hits++
	event("被预警波次命中")
