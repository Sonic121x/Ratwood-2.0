// 法印可以被同一施法者重复使用。只标记显示轮次，不把施法对象、按键或法力传给观察者。
/obj/effect/spell_rune/var/tmp/z121_display_id = 0

/datum/action/cooldown/spell/show_cast_effect(mob/caster)
	var/obj/effect/spell_rune/rune = mob_charge_effect
	if(istype(rune) && !QDELETED(caster) && !(rune in caster.vis_contents))
		rune.z121_display_id++
	return ..()

/datum/z121_cast_sighting
	var/atom/sign
	var/display_id
	var/first_seen
	var/label
	var/disruptible = FALSE
	var/volley = FALSE
	var/stepped = FALSE
	var/attempted = FALSE
	var/confirmed = FALSE
	var/result

/datum/z121_ai_fight
	var/list/visible_casts = list()
	var/list/phalanx_front = list()
	var/list/seen_phalanxes
	var/datum/z121_cast_sighting/interrupt_attempt
	var/datum/z121_cast_sighting/kick_channel
	var/list/spell_tally = list()
	var/list/seen_cast_names = list()
	var/list/interrupt_problems = list()

// 仅凭图标能辨认的进攻法术。同图标的其他技能若不能同样打断，退回普通施法提示。
/proc/z121_offensive_rune(obj/effect/spell_rune/rune, ranged_only = FALSE)
	var/static/list/by_icon
	var/static/list/ranged_icons
	if(!by_icon)
		by_icon = list()
		ranged_icons = list()
		// 认出攻击法印只允许调整走位。是否可抢断仍由原有的独立名单和公开标记决定。
		var/list/ranged = typecacheof(list(
			/datum/action/cooldown/spell/projectile/arc_bolt, /datum/action/cooldown/spell/projectile/lightning_bolt,
			/datum/action/cooldown/spell/projectile/soulshot, /datum/action/cooldown/spell/projectile/spitfire,
			/datum/action/cooldown/spell/projectile/pyroclasm, /datum/action/cooldown/spell/projectile/fireball,
			/datum/action/cooldown/spell/projectile/arcyne_barrage, /datum/action/cooldown/spell/projectile/arcyne_lance,
			/datum/action/cooldown/spell/projectile/arcyne_volley, /datum/action/cooldown/spell/projectile/greater_arcyne_bolt,
			/datum/action/cooldown/spell/projectile/azurean_pilum, /datum/action/cooldown/spell/projectile/gravel_blast,
			/datum/action/cooldown/spell/projectile/stygian_efflorescence, /datum/action/cooldown/spell/projectile/frost_bolt,
			/datum/action/cooldown/spell/projectile/rimecast, /datum/action/cooldown/spell/void_beam))
		var/list/known = typecacheof(list(
			/datum/action/cooldown/spell/void_beam, /datum/action/cooldown/spell/mass_crush,
			/datum/action/cooldown/spell/frozen_mist, /datum/action/cooldown/spell/geas,
			/datum/action/cooldown/spell/greater_thunderstrike, /datum/action/cooldown/spell/levinstroke,
			/datum/action/cooldown/spell/projectile/stygian_efflorescence, /datum/action/cooldown/spell/projectile/fireball,
			/datum/action/cooldown/spell/projectile/lightning_bolt, /datum/action/cooldown/spell/projectile/rimecast,
			/datum/action/cooldown/spell/projectile/pyroclasm, /datum/action/cooldown/spell/blade_dance,
			/datum/action/cooldown/spell/meteor_strike, /datum/action/cooldown/spell/grenzel_meteor,
			/datum/action/cooldown/spell/verglas, /datum/action/cooldown/spell/fire_strike,
			/datum/action/cooldown/spell/silence_field, /datum/action/cooldown/spell/z121/self/explosion))
		for(var/datum/action/cooldown/spell/spell as anything in subtypesof(/datum/action/cooldown/spell))
			if(initial(spell.hide_charge_effect) || !initial(spell.button_icon_state))
				continue
			var/key = "[initial(spell.button_icon)]/[initial(spell.button_icon_state)]"
			if(!ranged[spell])
				ranged_icons[key] = FALSE
			else if(isnull(ranged_icons[key]))
				ranged_icons[key] = TRUE
			var/delay_type = initial(spell.charge_swingdelay_type)
			if(!known[spell] || (delay_type != SWINGDELAY_CANCEL && delay_type != SWINGDELAY_CANCELSLOW))
				by_icon[key] = FALSE
			else if(isnull(by_icon[key]))
				by_icon[key] = spell
			else if(by_icon[key])
				var/datum/action/cooldown/spell/other = by_icon[key]
				if(initial(other.name) != initial(spell.name))
					by_icon[key] = FALSE
	return ranged_only ? ranged_icons["[rune.icon]/[rune.icon_state]"] : by_icon["[rune.icon]/[rune.icon_state]"]

/datum/z121_ai_fight/proc/clear_cast_sightings()
	visible_casts.Cut()
	phalanx_front.Cut()
	seen_phalanxes = null

// 附着法印的 loc 可为空。只采样视野内角色实际显示的图层，不读 channeling_spell。
/datum/z121_ai_fight/proc/observe_spell_casters(list/visible, rear_check = FALSE)
	var/list/current = list()
	var/list/phalanxes
	if(!rear_check)
		phalanx_front.Cut()
	for(var/mob/living/caster in visible)
		var/running = caster != enemy && caster.m_intent == MOVE_INTENT_RUN && get_dist(fighter, caster) <= 5
		var/check_marks = length(caster.vis_contents) || caster == volley_caster
		if((!running && !check_marks) || caster.stat != CONSCIOUS || !group_can_see(caster, visible))
			continue
		if(running)
			sample_other_runner(caster)
		if(!check_marks)
			continue
		// 回看只补查长矛覆盖。保留正面正在引导的同一法印及首次目击时间。
		if(rear_check)
			for(var/obj/effect/gate_phalanx_spear/spear in caster.vis_contents)
				if(!QDELETED(spear) && spear.alpha && spear.invisibility <= fighter.see_invisible)
					mark_phalanx_front(caster)
					break
			continue
		var/atom/sign
		var/obj/effect/spell_rune/rune
		for(var/obj/effect/mark in caster.vis_contents)
			if(QDELETED(mark) || !mark.alpha || mark.invisibility > fighter.see_invisible)
				continue
			if(istype(mark, /obj/effect/gate_phalanx_spear))
				if(phalanxes?[caster])
					continue
				if(!seen_phalanxes?[caster])
					seen_cast_names["清算之门"]++
					dummy_record?.event("目击施法", "清算之门·幻影长矛")
				LAZYSET(phalanxes, caster, TRUE)
				mark_phalanx_front(caster)
			else if(istype(mark, /obj/effect/spell_rune) && mark.icon_state)
				rune = mark
			else if(istype(mark, /obj/effect/spell_rune_under))
				sign = mark
		var/volley = caster == volley_caster && caster.loc == volley_source
		if(volley)
			sign = volley_source
		else if(rune)
			sign = rune
		if(!sign)
			continue
		var/datum/z121_cast_sighting/cue = visible_casts[caster]
		if(!cue || cue.sign != sign || cue.display_id != rune?.z121_display_id)
			cue = new
			cue.sign = sign
			cue.display_id = rune?.z121_display_id
			cue.first_seen = world.time
			cue.volley = volley
			var/datum/action/cooldown/spell/profile = rune ? z121_offensive_rune(rune) : null
			cue.disruptible = !!profile
			cue.label = volley ? "万箭齐发" : (profile ? initial(profile.name) : "未辨明施法")
			if(volley || (rune && z121_offensive_rune(rune, TRUE)))
				observe_ranged_cue(caster, "法术", cast = cue)
			seen_cast_names[cue.label]++
			dummy_record?.event("目击施法", "[cue.label]·[volley ? "悬浮兵器" : (rune ? "头顶法印" : "脚下符文")]")
		current[caster] = cue
	if(!rear_check)
		visible_casts = current
		seen_phalanxes = phalanxes

/datum/z121_ai_fight/proc/mark_phalanx_front(mob/living/caster)
	var/turf/front = get_step(caster, caster.dir)
	if(!front)
		return
	var/weight = caster.is_swinging() ? 30 : 9
	phalanx_front[front] = max(phalanx_front[front], weight)
	if(!ISDIAGONALDIR(caster.dir))
		for(var/angle in list(90, -90))
			var/turf/side = get_step(front, turn(caster.dir, angle))
			if(side)
				phalanx_front[side] = max(phalanx_front[side], weight)

/datum/z121_ai_fight/proc/live_cast_cue(mob/living/caster)
	var/datum/z121_cast_sighting/cue = visible_casts[caster]
	if(!cue || QDELETED(caster) || caster.stat != CONSCIOUS || caster.z != fighter.z)
		return
	if(cue.volley)
		return (volley_caster == caster && caster.loc == volley_source) ? cue : null
	if(QDELETED(cue.sign) || !cue.sign.alpha || cue.sign.invisibility > fighter.see_invisible || !(cue.sign in caster.vis_contents))
		return
	if(istype(cue.sign, /obj/effect/spell_rune))
		var/obj/effect/spell_rune/rune = cue.sign
		if(cue.display_id != rune.z121_display_id)
			return
	return cue

/datum/z121_ai_fight/proc/can_interrupt_cue(mob/living/caster, datum/z121_cast_sighting/cue, step_delay = 0)
	if(!cue || live_cast_cue(caster) != cue)
		return FALSE
	if(cue.volley)
		var/datum/intent/kick/kick_type = INTENT_KICK
		return ishuman(caster) && (kick_channel == cue || world.time + step_delay + initial(kick_type.swingdelay) < cue.first_seen + 2 SECONDS)
	// 护甲会延长蓄力，蓄满后也能继续持法。以同轮可见法印和可打断标记为准。
	var/atom/disrupt = cue.disruptible ? pursuit_marker(/datum/status_effect/swingdelay/disrupt, caster) : null
	return disrupt && disrupt.icon_state == "eff_swingdelay_cancel"

// 多人粗选不切换 enemy 试算，不把陌生施法者加入敌人列表。
/datum/z121_ai_fight/proc/cast_interrupt_step(mob/living/caster, datum/z121_cast_sighting/cue, reserve)
	if(cue.stepped || world.time < movement_ready_at() || !can_walk_for_combat() || fighter.confused || fighter.pulling || fighter.pulledby)
		return
	if(cue.volley && !can_interrupt_cue(caster, cue, world.tick_lag))
		return
	var/turf/origin = fighter.loc
	var/turf/best
	var/best_risk = INFINITY
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!step || step == caster.loc || get_dist(step, caster) >= get_dist(origin, caster) || !safe_footwork_step(origin, step) || !safe_footwork_step(step, origin))
			continue
		if(!interrupt_in_range(caster, step, cue, reserve) || phalanx_front[step])
			continue
		var/list/danger = list()
		var/risk = group_exposure(step, danger)
		if(danger["swings"] || danger["flanked"] || risk >= best_risk)
			continue
		best = step
		best_risk = risk
	return best

/datum/z121_ai_fight/proc/interrupt_in_range(mob/living/caster, turf/position, datum/z121_cast_sighting/cue, reserve)
	if(cue.volley)
		var/turf/landing = guard_kick_landing(position, caster)
		return landing && landing != caster.loc && !warned_turfs[landing] && can_spend_stamina(20, reserve)
	var/obj/item/weapon = fighter.get_active_held_item()
	for(var/datum/intent/intent as anything in fighter.possible_a_intents)
		if(intent.cleave || !usable_attack_intent(intent, weapon, opponent = caster) || attack_windup(intent) || !attack_lane_clear(position, caster.loc, intent, fighter, caster))
			continue
		if(can_spend_stamina(next_attack_cost(intent, weapon, FALSE), reserve))
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/interrupt_priority(mob/living/caster)
	if(dummy_level || duel || recovering_stamina || evading || fighter.pulledby || fighter.pulling || fighter.doing || pressed_intent || !hand_ready() || world.time < special_recovery_until || warned_turfs[fighter.loc] || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	var/datum/z121_cast_sighting/cue = visible_casts[caster]
	if(!cue || cue.attempted || !can_interrupt_cue(caster, cue) || !usable_melee_index(fighter.active_hand_index) || pursuit_marker(/datum/status_effect/buff/clash, caster))
		return FALSE
	var/list/danger = list()
	group_exposure(fighter.loc, danger)
	if(danger["swings"] || danger["flanked"])
		return FALSE
	var/reserve = defense_reserve(0)
	return interrupt_in_range(caster, fighter.loc, cue, reserve) || cast_interrupt_step(caster, cue, reserve)

/datum/z121_ai_fight/proc/try_cast_interrupt(reserve)
	if(dummy_level || pressed_intent || fighter.pulledby || fighter.pulling || fighter.doing || moving || evading || releasing || recovering_stamina || recovering_from_clash() || world.time < special_recovery_until || !hand_ready() || known_enemy_guard() || !usable_melee_index(fighter.active_hand_index))
		return FALSE
	var/datum/z121_cast_sighting/cue = visible_casts[enemy]
	if(!cue || cue.attempted || !can_interrupt_cue(enemy, cue) || !can_observe_enemy())
		return FALSE
	var/list/danger = list()
	group_exposure(fighter.loc, danger)
	if(danger["swings"] || danger["flanked"])
		return FALSE
	var/turf/origin = fighter.loc
	if(!interrupt_in_range(enemy, origin, cue, reserve))
		var/turf/step = cast_interrupt_step(enemy, cue, reserve)
		if(!step)
			return FALSE
		if(!validate() || react_to_warnings())
			return TRUE
		if(!can_interrupt_cue(enemy, cue) || fighter.loc != origin || !interrupt_in_range(enemy, step, cue, reserve) || !safe_footwork_step(origin, step))
			return FALSE
		stop_short_chase()
		if(move_one(step, purpose = "打断补步") && !QDELETED(src))
			cue.stepped = TRUE
			spell_tally["打断补步"]++
			path = null
			schedule_extra_turn(urgent = TRUE)
		return TRUE
	if(!validate() || react_to_warnings())
		return TRUE
	if(!can_interrupt_cue(enemy, cue))
		return FALSE
	if(cue.volley)
		var/turf/landing = guard_kick_landing(origin)
		if(!landing || landing == enemy.loc || warned_turfs[landing] || !can_spend_stamina(20, reserve))
			return FALSE
		return try_guard_kick(null, landing, cue)
	var/list/plan = immediate_reply(get_dist(fighter, enemy), reserve, disrupt_cast = TRUE)
	if(!plan || !apply_attack_intent(plan))
		return FALSE
	if(!validate() || react_to_warnings())
		return TRUE
	if(!fighter.CanReach(enemy, fighter.get_active_held_item()) || !can_afford_attack(plan["mode"]) || !can_interrupt_cue(enemy, cue))
		return FALSE
	interrupt_attempt = cue
	attack(plan["zone"], plan["mode"], plan["strong_reply"], plan)
	if(!QDELETED(src))
		finish_interrupt_attempt(cue)
	return TRUE

/datum/z121_ai_fight/proc/record_cast_attack(datum/z121_cast_sighting/cue)
	if(!cue || cue.attempted)
		return
	cue.attempted = TRUE
	spell_tally[cue.volley ? "踢击打断尝试" : "快攻打断尝试"]++
	dummy_record?.event("尝试打断", cue.label)

/datum/z121_ai_fight/proc/finish_interrupt_attempt(datum/z121_cast_sighting/cue)
	interrupt_attempt = null
	if(!cue?.attempted || cue.confirmed)
		return
	var/reason = "未确认中断"
	if(cue.result && cue.result != "unknown" && cue.result != "hit")
		var/list/names = z121_fight_result_names()
		reason = names[cue.result] || reason
	else if(live_cast_cue(enemy) != cue)
		reason = "施法提示消失，归属未确认"
	else if(cue.volley)
		reason = kick_guard_verified ? "未确认击退" : "踢击未通过结算复核"
	else if(cue.result == "hit")
		reason = "命中后未确认中断"
	interrupt_problems[reason]++
	dummy_record?.event("打断未确认", reason)

/datum/z121_ai_fight/proc/confirm_spell_break(mob/living/caster, atom/sign)
	var/datum/z121_cast_sighting/cue = interrupt_attempt
	if(!cue || cue.confirmed || cue.sign != sign || enemy != caster)
		return
	record_cast_attack(cue)
	cue.confirmed = TRUE
	spell_tally[cue.volley ? "踢击确认打断" : "快攻确认打断"]++
	dummy_record?.event("确认打断", cue.label)

// 只在原生被攻击信号已经使对应法印消失时记账。主动松手、换手和他人的攻击不算。
/datum/action/cooldown/spell/signal_cancel()
	var/mob/living/attacker = length(args) >= 3 ? args[2] : null
	var/datum/z121_ai_fight/session = istype(attacker) ? attacker.z121_combat_ai : null
	var/mob/living/caster = owner
	var/obj/effect/rune = mob_charge_effect
	var/matched = session?.interrupt_attempt && session.releasing && !QDELETED(caster) && caster == args[1] && rune && (rune in caster.vis_contents)
	. = ..()
	if(matched && !QDELETED(session) && !QDELETED(caster) && !(rune in caster.vis_contents))
		session.confirm_spell_break(caster, rune)
