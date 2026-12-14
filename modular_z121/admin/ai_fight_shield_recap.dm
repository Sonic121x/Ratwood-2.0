/datum/z121_ai_fight
	var/shield_round_at
	var/shield_round_reason
	var/shield_round_available = FALSE
	var/shield_round_used = FALSE
	var/shield_activated_at
	var/recap_shield_available = 0
	var/recap_shield_started = 0
	var/recap_shield_active = 0
	var/recap_shield_time = 0
	var/recap_shield_blocks = 0
	var/recap_shield_reprisals = 0
	var/recap_shield_parried = 0
	var/recap_weapon_parried = 0
	var/list/recap_shield_choices = list()
	var/list/recap_shield_declines = list()
	var/list/recap_shield_skills = list()
	var/list/recap_shield_strikes = list()
	var/list/recap_shield_intents = list()
	var/list/recap_shield_skips = list()
	var/planned_shield_skip
	var/watching_shield_push = FALSE
	var/turf/shield_push_origin
	var/datum/weakref/shield_push_partner
	var/shield_push_revision
	var/recap_shield_pushes = 0
	var/recap_shield_in_range = 0
	var/datum/z121_intent_recap/covered_strikes = new
	var/datum/z121_intent_recap/shield_replies = new

/datum/z121_melee_attempt
	var/datum/z121_intent_recap/shield_stats

/datum/z121_counter_window
	var/shield_reply = FALSE

// 每一轮只保留一个未发动原因。过了冷却、预警解除或成功举盾时撤回暂记的原因。
/datum/z121_ai_fight/proc/shield_declined(reason)
	if(reason == shield_round_reason || (reason && shield_round_reason && shield_round_available))
		return FALSE
	if(shield_round_reason)
		recap_shield_declines[shield_round_reason]--
		if(!recap_shield_declines[shield_round_reason])
			recap_shield_declines -= shield_round_reason
	shield_round_reason = reason
	if(reason)
		recap_shield_declines[reason]++
	return FALSE

/datum/z121_ai_fight/proc/note_shield_skill(obj/item/rogueweapon/shield/shield)
	var/skill = istype(shield.special, /datum/special_intent/limbguard) ? special_skill_label(shield.special, shield) : null
	recap_shield_skills |= html_encode("[shield.name]·[skill || "无可用部位防护"]")
	var/list/intents = fighter.get_active_held_item() == shield ? fighter.possible_a_intents : fighter.possible_offhand_intents
	for(var/datum/intent/intent as anything in intents)
		if(melee_intent(intent, shield))
			recap_shield_intents |= html_encode("[shield.name]·[istype(intent, /datum/intent/shield/bash/metal) ? "金属盾击" : intent.name]")

// 只在另一招实际出手时计数。先判通用限制，再检查盾牌是否真的有即时攻击。
/datum/z121_ai_fight/proc/skipped_shield_strike()
	var/obj/item/rogueweapon/shield/shield = fighter.get_inactive_held_item()
	if(!istype(shield))
		return
	if(weapon_before_shield || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return "维持盾护"
	if(get_dist(fighter, enemy) > 1)
		return "尚未贴身"
	if(evading || warned_turfs[fighter.loc])
		return "范围预警"
	if(enemy_attack_pending() || enemy_hand_may_answer())
		return "来招或反击风险"
	if(counter_hand_ready_at(fighter.get_inactive_hand_index()) > world.time)
		return "副手冷却"
	if(!shield_strike_ready())
		return "盾牌或换手受限"
	var/reason = "没有攻击意图"
	for(var/datum/intent/intent as anything in fighter.possible_offhand_intents)
		if(!melee_intent(intent, shield))
			continue
		if(!shield_attack_safe(shield, attack_windup(intent)))
			reason = "安全蓄力时间不足"
			continue
		if(istype(intent, /datum/intent/mace/smash/shield) && !shield_push_useful(fighter.loc, fighter.a_intent))
			reason = "击退条件或落点不合适"
			continue
		if(!can_spend_stamina(next_attack_cost(intent, shield, swapping = TRUE), defense_reserve(opening_time_left())))
			reason = "耐力储备不足"
			continue
		return "其他招式优先"
	return reason

/datum/z121_ai_fight/proc/record_parrying_item(obj/item/weapon)
	dummy_record?.parried_with(weapon)
	if(!can_observe_enemy())
		return
	if(istype(weapon, /obj/item/rogueweapon/shield))
		note_shield_skill(weapon)
		recap_shield_parried++
	else if(weapon == fighter.get_active_held_item())
		recap_weapon_parried++

/datum/z121_ai_fight/proc/start_shield_watch(datum/status_effect/buff/clash/limbguard/guard)
	dummy_record?.guarded_with(guard.shield_origin)
	recap_shield_started++
	shield_quiet_since = null
	RegisterSignal(guard, COMSIG_QDELETING, PROC_REF(finish_shield_watch))

/datum/z121_ai_fight/proc/note_shield_active(datum/status_effect/buff/clash/limbguard/guard)
	if(guard.is_active && isnull(shield_activated_at) && istype(guard.shield_origin, /obj/item/rogueweapon/shield))
		shield_activated_at = world.time
		recap_shield_active++

/datum/z121_ai_fight/proc/finish_shield_watch(datum/status_effect/buff/clash/limbguard/guard)
	SIGNAL_HANDLER
	if(guard != prepared_guard)
		return
	note_shield_active(guard)
	if(!isnull(shield_activated_at))
		recap_shield_time += world.time - shield_activated_at
		shield_activated_at = null
	prepared_guard = null
	shield_quiet_since = null

/datum/z121_ai_fight/proc/add_shield_strike_stats(list/stats, datum/z121_melee_attempt/attempt, datum/intent/intent)
	if(istype(intent.masteritem, /obj/item/rogueweapon/shield))
		if(!watching_shield_push && istype(intent, /datum/intent/mace/smash/shield))
			watching_shield_push = TRUE
			RegisterSignal(enemy, COMSIG_MOVABLE_POST_THROW, PROC_REF(start_shield_push))
		var/datum/z121_intent_recap/entry = recap_shield_strikes[intent.type]
		if(!entry)
			entry = new
			entry.label = istype(intent, /datum/intent/shield/bash/metal) ? "金属盾击" : intent.name
			recap_shield_strikes[intent.type] = entry
		attempt.shield_stats = entry
		stats += entry
	else if(intent.masteritem && prepared_guard?.is_active && fighter.get_inactive_held_item() == prepared_guard.shield_origin)
		stats += covered_strikes

// 猛砸可能被招架或没有触发击退。仅跟踪本次攻击引发的原生投掷，落地时核对主武器和实际攻击线。
/datum/z121_ai_fight/proc/start_shield_push(mob/living/source, datum/thrownthing/flight)
	SIGNAL_HANDLER
	if(!releasing || !istype(fighter.used_intent, /datum/intent/mace/smash/shield) || flight.get_thrower() != fighter || !can_observe_enemy())
		return
	var/obj/item/partner = fighter.get_inactive_held_item()
	shield_push_partner = partner ? WEAKREF(partner) : null
	shield_push_origin = source.loc
	shield_push_revision = vision_revision
	RegisterSignal(flight, COMSIG_QDELETING, PROC_REF(finish_shield_push))

/datum/z121_ai_fight/proc/finish_shield_push(datum/thrownthing/flight)
	SIGNAL_HANDLER
	if(shield_push_revision != vision_revision || flight.thrownthing != enemy || !can_observe_enemy() || enemy.throwing || enemy.loc == shield_push_origin)
		return
	recap_shield_pushes++
	if(shield_followup_reaches(fighter.loc, enemy.loc, shield_push_partner?.resolve()))
		recap_shield_in_range++

/datum/z121_ai_fight/proc/record_shield_wear(datum/z121_melee_attempt/attempt)
	if(attempt.shield_stats)
		attempt.shield_stats.results["wear"]++

/datum/z121_ai_fight/proc/shield_recap_lines()
	var/list/lines = list()
	if(!length(recap_shield_skills) && !length(recap_shield_strikes))
		return lines
	var/active_time = recap_shield_time + (isnull(shield_activated_at) ? 0 : world.time - shield_activated_at)
	lines += "盾牌资格（有效等级/要求）　[jointext(recap_shield_skills, "、")]。被动招架　盾牌 [recap_shield_parried] 次，主武器 [recap_weapon_parried] 次。"
	lines += "副手盾护　受到实伤 [recap_shield_samples] 轮，护甲吸收 [recap_shield_absorbs] 轮。可用 [recap_shield_available] 轮，发动 [recap_shield_started] 次，生效 [recap_shield_active] 次，维持 [active_time / 10] 秒。护位　[format_recap_counts(recap_shield_zones)]。"
	lines += "举盾原因　[format_recap_counts(recap_shield_choices)]。未举盾（按来招轮次）　[format_recap_counts(recap_shield_declines)]。"
	lines += "拦截锁定目标 [recap_shield_blocks] 次，确认反制 [recap_shield_reprisals] 次。反制后[shield_replies.attack_summary()]。护位中主手[covered_strikes.attack_summary()]。"
	if(!length(recap_shield_strikes))
		lines += "主动盾击　未出手。"
	var/list/skips = list()
	for(var/reason in recap_shield_skips)
		var/datum/z121_intent_recap/decision = recap_shield_skips[reason]
		if(decision.attempts)
			skips[reason] = decision.attempts
	lines += "盾牌攻击意图　[jointext(recap_shield_intents, "、") || "无"]。普攻或战技出手时未用盾击　[format_recap_counts(skips)]。"
	if(recap_shield_pushes)
		lines += "盾击确认击退 [recap_shield_pushes] 次，落地后仍在主手快攻范围内 [recap_shield_in_range] 次。"
	for(var/path in recap_shield_strikes)
		var/datum/z121_intent_recap/entry = recap_shield_strikes[path]
		lines += "主动盾击·[html_encode(entry.label)]　[entry.attack_summary()]，确认磨甲 [entry.results["wear"] || 0] 次。"
	return lines
