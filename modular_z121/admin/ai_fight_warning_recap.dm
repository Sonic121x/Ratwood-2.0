// 同一波各格共用这个凭据。预警与真实命中传递同一个对象，不按同名招式或相近时刻猜测来源。
/datum/z121_fight_wave
	var/label
	var/datum/weakref/caster
	var/cast_at
	var/ordinal
	var/expected_at
	var/resolved = FALSE
	var/cancelled = FALSE

/datum/z121_fight_wave/New(title, mob/living/source, start, wave_number, deadline)
	..()
	label = title
	if(source)
		caster = WEAKREF(source)
	cast_at = start
	ordinal = wave_number
	expected_at = deadline

// 奥术打击通过护盾/抗魔后、实际伤害前才发此信号，仅在这一击的调用栈内监听。
/datum/z121_fight_wave/proc/watch_spell_hit(mob/living/victim)
	var/datum/z121_ai_fight/session = victim.client?.z121_fight
	if(!session || session.fighter != victim || session.enemy != caster?.resolve())
		return FALSE
	RegisterSignal(victim, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(spell_landed))
	return TRUE

/datum/z121_fight_wave/proc/spell_landed(mob/living/victim, mob/living/attacker)
	SIGNAL_HANDLER
	if(attacker == caster?.resolve())
		victim.client?.z121_fight?.record_recap_hit(src)

/datum/z121_wave_observation
	var/seen_at
	var/lead_ticks
	var/move_ticks
	var/hit = FALSE
	var/list/decisions

/datum/z121_ai_fight
	/// 只供结束后的复盘读取。决策不查询这些记录。
	var/list/wave_history = list()
	var/list/waves_here = list()
	var/datum/z121_fight_wave/qingyun_recap_wave
	var/recap_clock_start

/datum/z121_ai_fight/proc/wave_observation(datum/z121_fight_wave/wave)
	var/datum/z121_wave_observation/record = wave_history[wave]
	if(!record)
		if(length(wave_history) >= 12)
			wave_history.Cut(1, 2)
		record = new()
		wave_history[wave] = record
	return record

/datum/z121_ai_fight/proc/see_recap_wave(datum/z121_fight_wave/wave, impact_at, at_fighter)
	if(!wave || wave.resolved || (wave.caster && wave.caster.resolve() != enemy))
		return
	var/datum/z121_wave_observation/record = wave_observation(wave)
	if(record.hit && isnull(record.seen_at))
		return
	if(isnull(record.seen_at))
		record.seen_at = world.time
		if(isnull(impact_at) || impact_at < 0)
			impact_at = wave.expected_at
		if(!isnull(impact_at) && impact_at >= world.time)
			record.lead_ticks = CEILING((impact_at - world.time) / world.tick_lag, 1)
		record.move_ticks = CEILING(max(0, player.move_delay - world.time) / world.tick_lag, 1)
	if(at_fighter)
		waves_here |= wave

/datum/z121_ai_fight/proc/record_recap_hit(datum/z121_fight_wave/wave)
	if(!wave || !enemy || wave.caster?.resolve() != enemy)
		return
	var/datum/z121_wave_observation/record = wave_observation(wave)
	record.hit = TRUE

/datum/z121_ai_fight/proc/record_incoming_special_hit(datum/special_intent/special)
	if(special.howner == enemy)
		record_recap_hit(special.z121_resolving_wave)

/datum/z121_ai_fight/proc/recap_evasion_step(action, list/affected = waves_here)
	for(var/datum/z121_fight_wave/wave as anything in affected)
		var/datum/z121_wave_observation/record = wave_history[wave]
		if(!record || isnull(record.seen_at))
			continue
		var/list/decisions = record.decisions
		if(!decisions)
			record.decisions = list()
			decisions = record.decisions
		if(length(decisions) && decisions[length(decisions)] == action)
			continue
		if(length(decisions) >= 3)
			decisions.Cut(2, 3)
		decisions += action

/datum/z121_ai_fight/proc/recap_blocked_exits(turf/origin)
	if(!length(waves_here))
		return
	var/open = 0
	var/warned = 0
	var/occupied = 0
	for(var/direction in GLOB.cardinals)
		var/turf/tile = get_step(origin, direction)
		if(!tile)
			continue
		if(tile != enemy.loc && origin.z121_fight_path_step(fighter, tile, null, TRUE))
			open++
			if(warned_turfs[tile])
				warned++
			continue
		for(var/mob/living/body in tile)
			if(group_mindlink_visible(fighter, body) && !body.CanPass(fighter, origin))
				occupied++
				break
	if(open && warned == open)
		recap_evasion_step("相邻可走格均在预警范围")
	else if(!open && occupied)
		recap_evasion_step("四向均无可走格，其中 [occupied] 格有可见角色阻挡")
	else
		recap_evasion_step(open ? "未找到能及时离开的路线" : "四向均无可走格")

/datum/z121_ai_fight/proc/warning_recap_lines()
	var/list/lines = list()
	if(!length(wave_history))
		return lines
	lines += "<b>范围技规避（最近 12 波）</b>"
	for(var/datum/z121_fight_wave/wave as anything in wave_history)
		var/datum/z121_wave_observation/record = wave_history[wave]
		var/title = "+[round(max(0, wave.cast_at - recap_clock_start) / (1 SECONDS), 0.1)]秒 [html_encode(wave.label)]"
		if(!isnull(wave.ordinal))
			title += " 第[wave.ordinal]波"
		var/sight = "受击前未记录到可见预警"
		if(!isnull(record.seen_at))
			var/lead = isnull(record.lead_ticks) ? "落点结算时间未知" : "预计 [record.lead_ticks] 拍后结算"
			sight = "首次观察时[lead]，[record.move_ticks ? "[record.move_ticks] 拍后可移动" : "可立即移动"]"
		var/movement = length(record.decisions) ? jointext(record.decisions, " → ") : "无规避动作记录"
		var/outcome = record.hit ? "确认命中本体" : (wave.resolved ? "已结算，未记录到命中" : "命中未确认")
		if(!record.hit && wave.cancelled)
			outcome = "施放中断"
		lines += "[title]　[sight]；[movement]；[outcome]"
	return lines
