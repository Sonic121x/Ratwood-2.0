// 法印可以被同一施法者重复使用。只标记显示轮次，不把施法对象、按键或法力传给观察者。
/obj/effect/spell_rune/var/tmp/z121_display_id = 0
/obj/effect/spell_rune/var/tmp/z121_cancelled_by_move_at

/datum/action/cooldown/spell/show_cast_effect(mob/caster)
	var/obj/effect/spell_rune/rune = mob_charge_effect
	if(istype(rune) && !QDELETED(caster) && !(rune in caster.vis_contents))
		rune.z121_display_id++
		rune.z121_cancelled_by_move_at = null
	return ..()

/datum/z121_cast_sighting
	var/atom/sign
	var/display_id
	var/display_state
	var/kick_contact_at
	var/first_seen
	var/label
	var/disruptible = FALSE
	var/volley = FALSE
	var/staff = FALSE
	var/support = FALSE
	var/stepped = FALSE
	var/attempted = FALSE
	var/confirmed = FALSE
	var/result

/datum/z121_cast_sighting/proc/kick_interrupt()
	return volley || staff

// 同一法印可能对应不同动作。只按实际图案分组，不读敌方法术栏、法力、选点或充能进度。
/datum/z121_cast_sighting/proc/classify_support(obj/effect/spell_rune/rune)
	var/static/list/signs
	var/static/list/disruptible_signs
	if(!signs)
		signs = list()
		disruptible_signs = list()
		var/list/modern = list(
			/datum/action/cooldown/spell/z121/invoked/lich_soul,
			/datum/action/cooldown/spell/conjure_arcyne_ward = "奥术结界召唤或再生",
			/datum/action/cooldown/spell/conjure_arcyne_ward/dragonhide = "龙鳞或晶肤结界",
			/datum/action/cooldown/spell/conjure_arcyne_ward/barrier, /datum/action/cooldown/spell/conjure_aegis,
			/datum/action/cooldown/spell/bestow_ward, /datum/action/cooldown/spell/battle_ward,
			/datum/action/cooldown/spell/arrow_ward, /datum/action/cooldown/spell/arcyne_fortress,
			/datum/action/cooldown/spell/bonemend, /datum/action/cooldown/spell/circumdatum,
			/datum/action/cooldown/spell/ink_blessing, /datum/action/cooldown/spell/paint_attunement,
			/datum/action/cooldown/spell/dreamwakers_bow, /datum/action/cooldown/spell/ink_presence,
			/datum/action/cooldown/spell/wake_dreamfiend = "梦魇魔神术",
			/datum/action/cooldown/spell/oneiric_sanctuary = "深渊治疗或庇护",
			/datum/action/cooldown/spell/undine_projection = "水精投影或深渊潜行",
			/datum/action/cooldown/spell/projectile/z121_spatial_slash,
			/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture,
			/datum/action/cooldown/spell/z121_spatial_barrier)
		modern |= subtypesof(/datum/action/cooldown/spell/conjure_summon)
		for(var/datum/action/cooldown/spell/profile as anything in modern)
			if(initial(profile.hide_charge_effect) || !initial(profile.button_icon_state))
				continue
			var/key = "[initial(profile.button_icon)]/[initial(profile.button_icon_state)]"
			var/title = modern[profile] || initial(profile.name)
			signs[key] = signs[key] && signs[key] != title ? "同类施法提示" : title
			var/mode = initial(profile.charge_swingdelay_type)
			disruptible_signs[key] = (isnull(disruptible_signs[key]) || disruptible_signs[key]) && (mode == SWINGDELAY_CANCEL || mode == SWINGDELAY_CANCELSLOW)
		var/datum/action/cooldown/spell/barrier = /datum/action/cooldown/spell/z121_spatial_barrier
		signs["[initial(barrier.button_icon)]/spatial_barrier_wall"] = "空间屏障·立墙"
		disruptible_signs["[initial(barrier.button_icon)]/spatial_barrier_wall"] = TRUE
		var/list/legacy = list(/obj/effect/proc_holder/spell/invoked/lesser_heal, /obj/effect/proc_holder/spell/invoked/heal,
			/obj/effect/proc_holder/spell/invoked/wound_heal, /obj/effect/proc_holder/spell/invoked/blood_heal,
			/obj/effect/proc_holder/spell/invoked/pestra_heal, /obj/effect/proc_holder/spell/invoked/revive,
			/obj/effect/proc_holder/spell/invoked/raise_undead_guard, /obj/effect/proc_holder/spell/invoked/summon_dreamfiend_curse,
			/obj/effect/proc_holder/spell/invoked/bonemend, /obj/effect/proc_holder/spell/invoked/abyssheal,
			/obj/effect/proc_holder/spell/invoked/call_dreamfiend)
		legacy |= typesof(/obj/effect/proc_holder/spell/invoked/resurrect)
		for(var/obj/effect/proc_holder/spell/old as anything in legacy)
			if(initial(old.chargetime) <= 0)
				continue
			var/key = "[initial(old.action_icon)]/[initial(old.overlay_state)]"
			signs[key] = signs[key] && signs[key] != initial(old.name) ? "同类施法提示" : initial(old.name)
	var/sign_key = "[rune.icon]/[rune.icon_state]"
	var/seen = signs[sign_key]
	if(!seen)
		return
	label = seen
	staff = rune.icon_state == "lichstaff_soul"
	support = !staff && rune.icon_state != "spatial_slash" && rune.icon_state != "spatial_fracture"
	// 后续仍须看到红色可打断标记。旧式引导无此标记时仅尝试有实际命中证据的诱招。
	disruptible = !!disruptible_signs[sign_key]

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
/proc/z121_offensive_rune(obj/effect/spell_rune/rune, ranged_only = FALSE, limited = FALSE)
	var/static/list/by_icon
	var/static/list/ranged_icons
	var/static/list/chrono_icons
	if(!by_icon)
		by_icon = list()
		ranged_icons = list()
		chrono_icons = list()
		// 认出攻击法印只允许调整走位。是否可抢断仍由原有的独立名单和公开标记决定。
		var/list/ranged = typecacheof(list(
			/datum/action/cooldown/spell/projectile/arc_bolt, /datum/action/cooldown/spell/projectile/lightning_bolt,
			/datum/action/cooldown/spell/projectile/soulshot, /datum/action/cooldown/spell/projectile/spitfire,
			/datum/action/cooldown/spell/projectile/pyroclasm, /datum/action/cooldown/spell/projectile/fireball,
			/datum/action/cooldown/spell/projectile/arcyne_barrage, /datum/action/cooldown/spell/projectile/arcyne_lance,
			/datum/action/cooldown/spell/projectile/arcyne_volley, /datum/action/cooldown/spell/projectile/greater_arcyne_bolt,
			/datum/action/cooldown/spell/projectile/azurean_pilum, /datum/action/cooldown/spell/projectile/gravel_blast,
			/datum/action/cooldown/spell/projectile/stygian_efflorescence, /datum/action/cooldown/spell/projectile/frost_bolt,
			/datum/action/cooldown/spell/projectile/z121_spatial_slash,
			/datum/action/cooldown/spell/chrono/bolt, /datum/action/cooldown/spell/chrono/ashes,
			/datum/action/cooldown/spell/chrono/dust,
			/datum/action/cooldown/spell/projectile/rimecast, /datum/action/cooldown/spell/void_beam))
		var/list/known = typecacheof(list(
			/datum/action/cooldown/spell/chrono/freeze, /datum/action/cooldown/spell/chrono/stabilize,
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
			if(ispath(spell, /datum/action/cooldown/spell/chrono))
				chrono_icons[key] = TRUE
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
	var/sign_key = "[rune.icon]/[rune.icon_state]"
	if(limited && chrono_icons[sign_key])
		return null
	return ranged_only ? ranged_icons[sign_key] : by_icon[sign_key]

/datum/z121_ai_fight/proc/clear_cast_sightings()
	refresh_soul_watch(null)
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
		if(!cue || cue.sign != sign || cue.display_id != rune?.z121_display_id || cue.display_state != rune?.icon_state)
			cue = new
			cue.sign = sign
			cue.display_id = rune?.z121_display_id
			cue.display_state = rune?.icon_state
			cue.first_seen = world.time
			cue.volley = volley
			var/datum/action/cooldown/spell/profile = rune ? z121_offensive_rune(rune, limited = !!dummy_level) : null
			cue.disruptible = !!profile
			cue.label = volley ? "万箭齐发" : (profile ? initial(profile.name) : "未辨明施法")
			if(rune && !volley && !profile)
				cue.classify_support(rune)
			if(cue.staff && self_soul_lock())
				spell_event(cue.label, "目击索魂引导", "自身收到锁定提示")
			if(volley || (rune && z121_offensive_rune(rune, TRUE, limited = !!dummy_level)))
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
		if(cue.display_id != rune.z121_display_id || cue.display_state != rune.icon_state)
			return
	return cue

/datum/z121_ai_fight/proc/can_interrupt_cue(mob/living/caster, datum/z121_cast_sighting/cue, step_delay = 0)
	if(!cue || live_cast_cue(caster) != cue)
		return FALSE
	if(cue.kick_interrupt())
		if(!ishuman(caster) || !(INTENT_KICK in fighter.possible_mmb_intents) || HAS_TRAIT(fighter, TRAIT_PACIFISM))
			return FALSE
		if(cue.staff && (!self_soul_lock() || HAS_TRAIT(fighter, TRAIT_ANTIMAGIC) || fighter.z121_has_spatial_barrier()))
			return FALSE
		if(kick_channel == cue)
			return TRUE
		var/datum/intent/kick/kick_type = INTENT_KICK
		// 索魂可受地脉加速。给未知的施法修正保留余量，不查询施法者的实际进度。
		var/window = cue.staff ? (1.5 SECONDS * 0.75) : 2 SECONDS
		return world.time + step_delay + initial(kick_type.swingdelay) + world.tick_lag < cue.first_seen + window
	// 护甲会延长蓄力，蓄满后也能继续持法。以同轮可见法印和可打断标记为准。
	var/atom/disrupt = cue.disruptible ? pursuit_marker(/datum/status_effect/swingdelay/disrupt, caster) : null
	return disrupt && disrupt.icon_state == "eff_swingdelay_cancel"

// 多人粗选不切换 enemy 试算，不把陌生施法者加入敌人列表。
/datum/z121_ai_fight/proc/cast_interrupt_step(mob/living/caster, datum/z121_cast_sighting/cue, reserve)
	if(saving_stamina() || cue.stepped || world.time < movement_ready_at() || !can_walk_for_combat() || fighter.confused || fighter.pulling || fighter.pulledby)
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
		if(cue.kick_interrupt() && !can_interrupt_cue(caster, cue, max(0.1 SECONDS, evasion_step_interval(origin, direction))))
			continue
		if(enters_charge_lane(origin, step) || steps_into_swing(origin, step))
			continue
		var/list/danger = list()
		var/risk = group_exposure(step, danger)
		if(danger["swings"] || danger["flanked"] || risk >= best_risk)
			continue
		best = step
		best_risk = risk
	return best

/datum/z121_ai_fight/proc/interrupt_in_range(mob/living/caster, turf/position, datum/z121_cast_sighting/cue, reserve)
	if(cue.kick_interrupt())
		var/turf/landing = guard_kick_landing(position, caster)
		var/datum/intent/kick/kick_type = INTENT_KICK
		return landing && landing != caster.loc && !warned_turfs[landing] && can_spend_stamina(max(20, initial(kick_type.misscost)), reserve) && !(saving_stamina() && rest_gain_near())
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
	if(!cue || cue.attempted || !can_observe_enemy() || live_cast_cue(enemy) != cue)
		return FALSE
	var/list/danger = list()
	group_exposure(fighter.loc, danger)
	if(danger["swings"] || danger["flanked"])
		return FALSE
	if(!can_interrupt_cue(enemy, cue))
		if(!cue.support || !fighter.Adjacent(enemy))
			return FALSE
		var/before = recap_bait_attempts
		if(!try_predictive_bait(reserve))
			return FALSE
		if(!QDELETED(src) && recap_bait_attempts > before)
			cue.attempted = TRUE
			spell_event(cue.label, "施法期间诱招", bait_confirmed ? "确认破绽，打断归属未确认" : "未制造破绽")
		return TRUE
	var/turf/origin = fighter.loc
	if(!interrupt_in_range(enemy, origin, cue, reserve))
		var/turf/step = cast_interrupt_step(enemy, cue, reserve)
		if(!step)
			return FALSE
		if(!validate() || react_to_warnings())
			return TRUE
		if(fighter.loc != origin || !can_interrupt_cue(enemy, cue, max(0.1 SECONDS, evasion_step_interval(origin, get_dir(origin, step)))) || !interrupt_in_range(enemy, step, cue, reserve) || !safe_footwork_step(origin, step))
			return FALSE
		if(!switch_to_walk() || !pilot_can_act() || saving_stamina() || fighter.loc != origin || !can_observe_enemy() || live_cast_cue(enemy) != cue)
			return TRUE
		if(move_one(step, purpose = "打断补步") && !QDELETED(src))
			cue.stepped = TRUE
			spell_event(cue.label, "打断补步", "已移动一步，重新核对引导和攻击线")
			path = null
			schedule_extra_turn(urgent = TRUE)
		return TRUE
	if(!validate() || react_to_warnings())
		return TRUE
	if(!can_interrupt_cue(enemy, cue))
		return FALSE
	if(cue.kick_interrupt())
		var/turf/landing = guard_kick_landing(origin)
		if(!interrupt_in_range(enemy, origin, cue, reserve))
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
	spell_event(cue.label, cue.kick_interrupt() ? "踢击打断尝试" : "快攻打断尝试", "已出手，等待原生回执")

// 原生踢击在目标防御失败后才向施力者发出带目标参数的信号。再核对同拍击退与法印撤销，
// 避免把挥腿时对方自己走动、他人推开或对方主动取消引导算成成功。
/datum/z121_ai_fight/proc/finish_interrupt_attempt(datum/z121_cast_sighting/cue)
	if(cue?.staff && cue.attempted && cue.kick_contact_at == world.time && !QDELETED(enemy) && enemy.loc == planned_kick_landing)
		var/obj/effect/spell_rune/rune = cue.sign
		if(istype(rune) && rune.z121_display_id == cue.display_id && rune.z121_cancelled_by_move_at == world.time)
			confirm_spell_break(enemy, rune)
	interrupt_attempt = null
	if(!cue?.attempted || cue.confirmed)
		return
	var/reason = "未确认中断"
	if(cue.result && cue.result != "unknown" && cue.result != "hit")
		var/list/names = z121_fight_result_names()
		reason = names[cue.result] || reason
	else if(live_cast_cue(enemy) != cue)
		reason = "施法提示消失，归属未确认"
	else if(cue.kick_interrupt())
		reason = kick_guard_verified ? "未确认击退" : "踢击未通过结算复核"
	else if(cue.result == "hit")
		reason = "命中后未确认中断"
	interrupt_problems[reason]++
	spell_event(cue.label, "打断未确认", reason)

/datum/z121_ai_fight/proc/confirm_spell_break(mob/living/caster, atom/sign)
	var/datum/z121_cast_sighting/cue = interrupt_attempt
	if(!cue || cue.confirmed || cue.sign != sign || enemy != caster)
		return
	record_cast_attack(cue)
	cue.confirmed = TRUE
	spell_event(cue.label, cue.kick_interrupt() ? "踢击确认打断" : "快攻确认打断", cue.staff ? "确认击退并中断引导" : "收到对应施法的中断回执")

// 只在原生被攻击信号已经使对应法印消失时记账。主动松手、换手和他人的攻击不算。
/datum/action/cooldown/spell/signal_cancel()
	var/mob/living/attacker = length(args) >= 3 ? args[2] : null
	var/datum/z121_ai_fight/session = istype(attacker) ? attacker.z121_combat_ai : null
	var/mob/living/caster = owner
	var/obj/effect/spell_rune/rune = mob_charge_effect
	var/moving_soul = istype(src, /datum/action/cooldown/spell/z121/invoked/lich_soul) && length(args) >= 2 && isturf(args[2]) && !QDELETED(caster) && istype(rune) && (rune in caster.vis_contents)
	var/matched = session?.interrupt_attempt && session.releasing && !QDELETED(caster) && caster == args[1] && rune && (rune in caster.vis_contents)
	. = ..()
	if(moving_soul && !QDELETED(caster) && !QDELETED(rune) && !(rune in caster.vis_contents))
		rune.z121_cancelled_by_move_at = world.time
	if(matched && !QDELETED(session) && !QDELETED(caster) && !(rune in caster.vis_contents))
		session.confirm_spell_break(caster, rune)
