// 每个身体只持有一个出手和移动调度器。非主攻对象只保留公开见闻与独立战果。
#include "ai_fight_group_position.dm"
#include "ai_fight_group_record.dm"

/datum/z121_fight_foe
	var/datum/weakref/body
	var/datum/z121_fight_condition/condition
	var/number
	var/selected = FALSE
	// 被扫描到不等于已经交手。此标记随本场的身体记录销毁。
	var/engaged = FALSE
	var/datum/weakref/pilot_session
	var/retired = FALSE
	var/departed_body = FALSE
	var/seen_now = FALSE
	var/turf/sighting
	var/seen_at
	var/course
	var/last_swing
	var/datum/weakref/swing
	var/swing_ends = 0
	var/exhausted_until = 0
	var/datum/intent/longest
	var/reach = 1
	var/priority = 0
	var/reason
	var/list/attempts = list()
	var/list/wear
	var/list/breaches
	var/list/avoid = list()
	var/list/shield_hits = list()
	var/datum/weakref/parrying_shield
	var/shield_streak_at
	var/shield_streak_number
	var/shield_until = 0
	var/absorbed_key
	var/absorbed_number
	var/absorbed_at
	var/list/slow
	var/list/late
	var/datum/z121_melee_attempt/trial
	var/policy
	var/identified
	var/recognized_silver = FALSE
	var/species_evidence
	var/identified_at
	var/unidentified_reason = "尚未辨认"
	var/armor_serial = 0
	var/list/last_motion

/datum/z121_fight_foe/New(mob/living/target, index, datum/z121_ai_fight/pilot_fight)
	..()
	number = index
	body = WEAKREF(target)
	condition = new(target)
	if(pilot_fight)
		pilot_session = WEAKREF(pilot_fight)
	RegisterSignal(target, list(COMSIG_QDELETING, COMSIG_MOB_LOGOUT), PROC_REF(departed))
	RegisterSignal(target, COMSIG_MOB_DEATH, PROC_REF(confirmed_death))

/datum/z121_fight_foe/proc/confirmed_death(mob/living/target, gibbed)
	SIGNAL_HANDLER
	var/datum/z121_ai_fight/session
	if(!retired && target.stat == DEAD)
		session = pilot_session?.resolve()
		session?.foe_died(src)
	departed()
	if(session && seen_curtain && !gibbed)
		session.note_curtain_death(src, target)

/datum/z121_fight_foe/proc/departed()
	SIGNAL_HANDLER
	if(!isnull(curtain_death_at))
		clear_curtain_window()
	stop_disabled_clock()
	departed_body = TRUE
	retired = TRUE
	learning = null
	seen_now = FALSE
	longest = null

/datum/z121_fight_foe/Destroy()
	QDEL_NULL(condition)
	longest = null
	return ..()

/datum/z121_ai_fight
	var/datum/z121_npc_pilot/npc_pilot
	var/list/opponents = list()
	var/datum/z121_fight_foe/primary_foe
	var/list/visible_threats = list()
	var/changing_focus = FALSE
	var/finishing = FALSE
	var/switch_after = 0
	var/last_group_scan
	var/next_native_scan = 0
	var/last_opposition_at
	var/group_visible_count = 0
	var/list/group_view
	var/turf/group_view_origin
	var/group_view_time
	var/combat_trigger

/datum/z121_ai_fight/proc/foe_entry(mob/living/target)
	if(!QDELETED(target))
		return opponents[WEAKREF(target)]

/datum/z121_ai_fight/proc/opponent_count()
	var/total = 0
	for(var/key in opponents)
		var/datum/z121_fight_foe/entry = opponents[key]
		if(!entry.retired && (!duel || entry == primary_foe))
			total++
	return total

/datum/z121_ai_fight/proc/group_can_see(mob/living/other, list/visible)
	if(QDELETED(fighter) || QDELETED(other) || other == fighter || !isturf(other.loc) || other.z != fighter.z)
		return FALSE
	if(!visible)
		return sees(other)
	// 复用同一次 view 的墙体与光照检查，视锥仍取当前朝向。
	if(!(other in visible) || !other.alpha || other.invisibility > fighter.see_invisible || is_blind(fighter))
		return FALSE
	var/turf/tile = other.loc
	if(fighter.lighting_alpha && get_dist(fighter, other) > fighter.see_in_dark && tile.get_lumcount() <= 0)
		return FALSE
	return in_fight_cone(other)

// 原生 should_target 会拒绝重危者，一些 NPC 还会提前拒绝非清醒者。
// 仅对本场已交手的伤者绕过状态限制，仍按原生顺序复核停战、朋友、仇恨和阵营。
/datum/z121_ai_fight/proc/npc_can_engage(datum/z121_fight_foe/entry, mob/living/other)
	if(!entry || entry.retired || QDELETED(other) || other.stat == DEAD || apparent_death(other))
		return FALSE
	// SOFT_CRIT 可以爬行和还击，仍应算作清醒威胁，但癫狂骑士等只对 CONSCIOUS 初次索敌。
	if(!entry.disabled(other) && !(entry.engaged && other.stat == SOFT_CRIT))
		return z121_fight_enemy_awake(other) && fighter.should_target(other)
	return entry.engaged && npc_still_hostile(other)

/datum/z121_ai_fight/proc/npc_still_hostile(mob/living/other)
	if(other == fighter || HAS_TRAIT(fighter, TRAIT_PACIFISM) || (!other.alpha && other.rogue_sneaking) || !is_in_zweb(fighter.z, other.z))
		return FALSE
	if((other.name in fighter.friends) || (istype(fighter, /mob/living/carbon/human/species/skeleton/npc) && z121_lich_skeleton_truce(fighter, other)))
		return FALSE
	return (other in fighter.enemies) || (fighter.aggressive && !fighter.faction_check_mob(other))

/datum/z121_ai_fight/proc/area_enemy(mob/living/other)
	if(!group_can_see(other))
		return FALSE
	if(duel)
		return other == enemy && can_engage_enemy()
	return permitted_foe(foe_entry(other), other)

// 范围预览、逐波结算与转火始终复核同一份名单，手动移除即时生效。
/datum/z121_ai_fight/proc/permitted_foe(datum/z121_fight_foe/entry, mob/living/other)
	if(npc_pilot)
		return npc_can_engage(entry, other)
	return entry && !entry.retired && player?.z121_fight_watch?.has_enemy(other) && other.stat != DEAD && !apparent_death(other) && (entry.engaged || z121_fight_enemy_awake(other))

/datum/z121_ai_fight/proc/add_watch_enemy(mob/living/target, designated = FALSE)
	if(finishing || changing_focus || !player?.z121_fight_watch?.has_enemy(target) || !group_can_see(target) || target.stat == DEAD || apparent_death(target))
		return
	var/datum/z121_fight_foe/entry = foe_entry(target)
	if(entry && !entry.retired)
		entry.selected |= designated
		return
	if(entry?.departed_body)
		return
	entry = register_foe(target, designated)
	entry.engaged = TRUE
	last_group_scan = null
	if(own_condition)
		schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/remove_watch_enemy(mob/living/target)
	var/datum/z121_fight_foe/entry = foe_entry(target)
	if(!player || !entry || entry.retired || finishing)
		return
	entry.retired = TRUE
	entry.learning = null
	entry.seen_curtain = null
	entry.engaged = FALSE
	entry.selected = FALSE
	entry.seen_now = FALSE
	entry.swing = null
	entry.stop_disabled_clock()
	visible_threats -= entry
	last_group_scan = null
	if(primary_foe == entry)
		if(releasing)
			swing_interrupted = TRUE
		else if(pressed_intent)
			cancel_press()
		interrupt_counter_setup("移出敌人名单")
	clear_turn_cache()
	dummy_record?.event("解除敌对", "对手[entry.number]")
	if(player.z121_fight_watch?.allows_actions())
		schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/register_foe(mob/living/target, designated = FALSE)
	var/datum/z121_fight_foe/entry = foe_entry(target)
	if(!entry)
		entry = new(target, length(opponents) + 1, duel ? null : src)
		opponents[entry.body] = entry
		if(!duel)
			entry.watch_exhaustion(src, target)
		entry.joined_at = world.time
		entry.engaged_at = world.time
		dummy_record?.event("发现威胁", "对手[entry.number]")
	if(!entry.departed_body && (z121_fight_enemy_awake(target) || player?.z121_fight_watch?.has_enemy(target)))
		if(entry.retired)
			entry.learning = null
			entry.seen_curtain = null
			entry.incoming_round = null
			entry.observed_state = null
			entry.reset_stall()
			entry.seen_at = null
		entry.retired = FALSE
	if(isnull(entry.seen_at))
		entry.sighting = target.loc
		entry.seen_at = world.time
		entry.seen_now = TRUE
	if(designated)
		entry.selected = TRUE
	return entry

/datum/z121_ai_fight/proc/setup_opponents(list/selected)
	var/datum/z121_fight_watch/watch = player?.z121_fight_watch
	if(watch)
		combat_trigger = watch.combat_trigger || "重新发现名单敌人"
		primary_foe = register_foe(enemy, WEAKREF(enemy) in watch.designated)
		for(var/mob/living/target in selected)
			var/datum/z121_fight_foe/entry = register_foe(target, WEAKREF(target) in watch.designated)
			entry.engaged = TRUE
	else
		combat_trigger = npc_pilot ? ((enemy in fighter.enemies) ? "原生仇恨目标" : (fighter.aggressive ? "原生主动索敌" : "原生受袭还击")) : "[dummy_level?.label || "大师"]挑战"
		primary_foe = register_foe(enemy, TRUE)
	last_opposition_at = world.time
	if(dummy_level)
		return
	RegisterSignal(fighter, COMSIG_MOB_ITEM_BEING_ATTACKED, PROC_REF(group_item_attack))
	RegisterSignal(fighter, COMSIG_MOB_ATTACKED_BY_HAND, PROC_REF(group_hand_attack))
	RegisterSignal(fighter, COMSIG_ATOM_BULLET_ACT, PROC_REF(group_projectile))

/datum/z121_ai_fight/proc/clear_opponents()
	if(fighter && !dummy_level)
		UnregisterSignal(fighter, list(COMSIG_MOB_ITEM_BEING_ATTACKED, COMSIG_MOB_ATTACKED_BY_HAND, COMSIG_ATOM_BULLET_ACT))
	primary_foe = null
	for(var/key in opponents)
		qdel(opponents[key])
	opponents.Cut()
	visible_threats.Cut()
	group_view = null

// 只采信明确指向自身的有害行为。右键交互、帮助、推挤和无来源伤害不会加入名单。
/datum/z121_ai_fight/proc/group_item_attack(mob/living/source, mob/living/victim, mob/living/attacker, obj/item/weapon)
	SIGNAL_HANDLER
	if(source == victim && isliving(attacker) && attacker.cmode && weapon?.force > 0 && !(weapon.item_flags & NOBLUDGEON) && !HAS_TRAIT(attacker, TRAIT_PACIFISM) && melee_intent(attacker.used_intent, weapon))
		observe_hostility(attacker, attacker.used_intent)

/datum/z121_ai_fight/proc/group_hand_attack(mob/living/source, mob/living/attacker)
	SIGNAL_HANDLER
	if(isliving(attacker) && attacker.cmode && !HAS_TRAIT(attacker, TRAIT_PACIFISM) && melee_intent(attacker.used_intent, null))
		observe_hostility(attacker, attacker.used_intent)

// living 的 attack_animal 自行等待挥击，不上调 atom 的通用交互信号。
/mob/living/carbon/human/attack_animal(mob/living/simple_animal/M)
	var/datum/z121_ai_fight/session = z121_combat_ai
	var/datum/z121_fight_foe/seen
	var/datum/z121_incoming_round/animal_round
	if(M && !M.swinging && M.melee_damage_upper > 0 && !HAS_TRAIT(M, TRAIT_PACIFISM))
		client?.z121_fight_watch?.animal_attack(M)
		if(!session)
			session = z121_combat_ai
		if(session && !session.dummy_level && session.melee_observer_active())
			seen = session.observe_hostility(M, M.used_intent)
			if(seen)
				session.animal_strike_started(seen)
				if(!session.duel && session.uses_rest_footwork() && M.used_intent)
					animal_round = session.observe_melee_round(seen, M, src, M.used_intent)
	. = ..()
	if(QDELETED(session) || session != z121_combat_ai || QDELETED(M) || !session.melee_observer_active())
		return .
	if(animal_round && (QDELETED(seen) || seen.incoming_round != animal_round || !animal_round.current_for(session)))
		return .
	// 坐骑转移也会返回 TRUE，脱距和失准则在 checkdefense 前退出。只有本体实际接招才刷新。
	if(. && (!animal_round || animal_round.defense_checked))
		session.group_received(M, TRUE)
	if(animal_round?.defense_checked && !animal_round.confirmed)
		// 进入防御后仍可能被盾拦下或完全吸收。两者均有交锋，不能据此推断实伤。
		session.confirm_incoming_round(M, . ? "命中" : "兽击被拦或吸收")
	if(!QDELETED(seen))
		session.animal_strike_ended(seen, M)

/datum/z121_ai_fight/proc/group_projectile(mob/living/source, obj/projectile/projectile)
	SIGNAL_HANDLER
	if(isliving(projectile?.firer) && projectile.original == source && !projectile.nodamage && projectile.damage > 0)
		observe_hostility(projectile.firer)

/datum/z121_ai_fight/proc/observe_hostility(mob/living/attacker, datum/intent/intent)
	if(finishing || QDELETED(src) || !group_can_see(attacker) || !z121_fight_enemy_awake(attacker))
		return
	if((npc_pilot && !fighter.should_target(attacker)) || (player && (!player.z121_fight_watch?.has_enemy(attacker) || !player.z121_fight_watch.allows_actions())))
		return
	var/datum/z121_fight_foe/entry = register_foe(attacker)
	if(entry.retired)
		return
	entry.engaged = TRUE
	entry.last_swing = world.time
	entry.exhausted_until = 0
	entry.swing = intent ? WEAKREF(intent) : null
	entry.swing_ends = world.time + (intent && (isanimal(attacker) || has_swing_delay(intent)) ? intent.swingdelay : 0)
	entry.incoming++
	if((get_dir(fighter, attacker) & turn(fighter.dir, 180)) && !(get_dir(fighter, attacker) & fighter.dir))
		entry.behind = TRUE
	else
		entry.behind = FALSE
	if(attacker != enemy && own_condition)
		schedule_extra_turn(urgent = TRUE)
	return entry

/datum/z121_ai_fight/proc/bind_focus()
	enemy_condition = primary_foe.condition
	if(can_track_levels())
		watch_level_evidence()
	if(group_can_see(enemy))
		remember_contact()
	else
		last_seen_at = primary_foe.seen_at
		last_seen_tile = primary_foe.sighting
		last_seen_direction = primary_foe.course
	watch_enemy_openings()
	RegisterSignal(enemy, COMSIG_MOVABLE_MOVED, PROC_REF(observe_enemy_step))
	RegisterSignal(enemy, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(level_changed))
	RegisterSignal(enemy, COMSIG_Z121_WEAPON_TELEGRAPH, PROC_REF(enemy_telegraphed))

/datum/z121_ai_fight/proc/save_foe_memory()
	primary_foe.attempts = recent_attack_intents
	primary_foe.wear = confirmed_armor_hits
	primary_foe.breaches = armor_breaches
	primary_foe.avoid = armor_avoid_until
	primary_foe.armor_serial = armor_attempt_number
	primary_foe.shield_hits = recent_shield_hits
	primary_foe.absorbed_key = last_absorbed_key
	primary_foe.absorbed_number = last_absorbed_attempt
	primary_foe.absorbed_at = last_absorbed_at
	primary_foe.parrying_shield = resisting_gear
	primary_foe.shield_streak_at = resisted_at
	primary_foe.shield_streak_number = resisted_attempt
	primary_foe.shield_until = pressure_until
	var/obj/item/shield = resisting_gear?.resolve()
	if(shield)
		primary_foe.watch_old_armor(shield)
	primary_foe.policy = construct_policy
	primary_foe.identified = recognized_species_name
	primary_foe.recognized_silver = recognized_silver
	primary_foe.species_evidence = species_evidence
	primary_foe.identified_at = species_seen_at
	primary_foe.unidentified_reason = species_unknown_reason
	primary_foe.slow = paused_swings
	primary_foe.late = late_guards
	primary_foe.trial = last_wear_trial
	primary_foe.last_motion = list(observed_step_at, observed_step_dir, previous_step_dir, observed_step_interval, straight_steps, alternating_steps, return_tile, last_seen_tile)
	recent_attack_intents = list()
	armor_avoid_until = list()
	recent_shield_hits = list()
	// 非当前目标的装备更换、修复仍要使旧进度失效，不能让旧装备重置新对手的学习。
	for(var/datum/weakref/ref as anything in armor_contacts)
		var/obj/item/item = ref.resolve()
		if(item)
			primary_foe.watch_old_armor(item)
	reset_equipment_streak()
	reset_helmet_pressure()

/datum/z121_fight_foe
	var/list/stored_armor = list()

/datum/z121_fight_foe/proc/watch_old_armor(obj/item/item)
	stored_armor += WEAKREF(item)
	RegisterSignal(item, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_OBJFIX, COMSIG_ITEM_BROKEN, COMSIG_QDELETING), PROC_REF(forget_armor))

/datum/z121_fight_foe/proc/forget_armor(obj/item/item)
	SIGNAL_HANDLER
	if(istype(item, /obj/item/rogueweapon/shield))
		learning?.forget_hands()
		parrying_shield = null
		return
	if(learning)
		learning.moves.Cut()
	absorbed_key = null
	wear = null
	avoid.Cut()
	for(var/datum/z121_melee_attempt/attempt as anything in attempts)
		attempt.absorbed_at = null
		attempt.worn_at = null

/datum/z121_fight_foe/proc/stop_armor_watch()
	for(var/datum/weakref/ref as anything in stored_armor)
		var/obj/item/item = ref.resolve()
		if(item)
			UnregisterSignal(item, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_OBJFIX, COMSIG_ITEM_BROKEN, COMSIG_QDELETING))
	stored_armor.Cut()

/datum/z121_ai_fight/proc/restore_foe_memory()
	recent_attack_intents = primary_foe.attempts
	confirmed_armor_hits = primary_foe.wear
	armor_breaches = primary_foe.breaches
	armor_avoid_until = primary_foe.avoid
	armor_attempt_number = primary_foe.armor_serial
	recent_shield_hits = primary_foe.shield_hits
	construct_policy = primary_foe.policy
	construct_revision++
	recognized_species_name = primary_foe.identified
	recognized_silver = primary_foe.recognized_silver
	species_evidence = primary_foe.species_evidence
	species_seen_at = primary_foe.identified_at
	species_unknown_reason = primary_foe.unidentified_reason
	paused_swings = primary_foe.slow
	late_guards = primary_foe.late
	last_wear_trial = primary_foe.trial
	primary_foe.stop_armor_watch()
	last_absorbed_key = primary_foe.absorbed_key
	last_absorbed_attempt = primary_foe.absorbed_number
	last_absorbed_at = primary_foe.absorbed_at
	var/obj/item/shield = primary_foe.parrying_shield?.resolve()
	if(shield && !shield.obj_broken && shield.loc == enemy && primary_foe.shield_streak_at + 8 SECONDS > world.time)
		resisting_gear = primary_foe.parrying_shield
		resisted_attempt = primary_foe.shield_streak_number
		resisted_at = primary_foe.shield_streak_at
		pressure_until = primary_foe.shield_until
		RegisterSignal(shield, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_OBJFIX), PROC_REF(reset_shield_progress))
	for(var/datum/z121_melee_attempt/attempt as anything in confirmed_armor_hits)
		watch_worn_layers(attempt)
	var/list/motion = primary_foe.last_motion
	if(length(motion) && !isnull(motion[1]) && world.time - motion[1] <= SSfastprocess.wait && motion[8] == primary_foe.sighting && primary_foe.seen_now)
		observed_step_at = motion[1]
		observed_step_dir = motion[2]
		previous_step_dir = motion[3]
		observed_step_interval = motion[4]
		straight_steps = motion[5]
		alternating_steps = motion[6]
		return_tile = motion[7]

// 只在完整决策之间换目标。已经支付的耐力、手部冷却和移动冷却均属于身体。
/datum/z121_ai_fight/proc/change_focus(datum/z121_fight_foe/next)
	var/mob/living/target = next.body.resolve()
	if(!target || next.retired || next == primary_foe)
		return
	changing_focus = TRUE
	cancel_special_wait("目标变化")
	// 转火作废原目标的拔刀计划。只保留原件已收好、空手待取的恢复请求，
	// 转火后仍必须重新通过手位、控制权、装备位置、威胁和读条检查。
	var/datum/z121_weapon_switch/restore
	if(next.seen_now && weapon_switch && !weapon_switch.committing)
		if(weapon_switch.finisher)
			recover_stowed_weapon(weapon_switch)
		if(weapon_switch?.restoring)
			restore = weapon_switch
			weapon_switch = null
	if(weapon_switch)
		cancel_weapon_switch()
	var/previous = primary_foe.number
	finish_attack_outcome()
	save_foe_memory()
	unwatch_level_evidence()
	unwatch_enemy_openings()
	if(watching_shield_push && enemy)
		UnregisterSignal(enemy, COMSIG_MOVABLE_POST_THROW)
	watching_shield_push = FALSE
	if(enemy)
		UnregisterSignal(enemy, list(COMSIG_MOVABLE_Z_CHANGED, COMSIG_MOVABLE_MOVED, COMSIG_Z121_WEAPON_TELEGRAPH))
	if(!is_searching())
		lose_contact(switching = TRUE)
	else
		leave_watch()
		recap_lost_time += world.time - lost_at
		lost_at = null
		vision_revision++
	level_recap_finish(level_route, "切换主攻目标")
	clear_level_tracking()
	level_witnessed_up = null
	level_confirmed_up = null
	level_watch_only = FALSE
	last_level_at = null
	last_reversal_at = null
	level_last_arrival = null
	search_points = null
	search_anchor = null
	search_path = null
	search_barriers = null
	search_until = null
	last_seen_direction = null
	last_seen_tile = null
	last_seen_at = null
	guard_until = null
	route_obstructed = FALSE
	blocked_since = null
	waiting_for_wake = FALSE
	last_approached_guard = null
	defensive_parry_until = 0
	clear_turn_cache()
	if(!duel && sustained_combat())
		if(next.seen_now)
			next.engaged = TRUE
		followup_switch(primary_foe, next)
	primary_foe = next
	enemy = target
	if(restore && restore.revision == control_revision && restore.expires > world.time)
		restore.target = target
		weapon_switch = restore
	restore_foe_memory()
	bind_focus()
	// 起手信号可能早于主攻切换。沿用真实起手时间，不能重算一次完整前摇。
	var/datum/intent/strike = next.live_swing()
	if(strike?.masteritem && !strike.noaa && enemy.get_held_index_of_item(strike.masteritem))
		follow_swing(strike.masteritem, fighter, strike, next.last_swing)
	if(next.seen_now && next.exhausted_until > world.time)
		fatigue_root_due = next.exhausted_until
		entry_wait_until = world.time
	switch_after = world.time + 0.5 SECONDS
	changing_focus = FALSE
	if(!next.seen_now)
		lose_contact()
	group_switches++
	next.switches++
	next.awaiting_followup = TRUE
	var/reason = next.seen_now ? next.reason : "按最后目击点搜索"
	ranged_focus = reason == "持续远程威胁" ? next.number : null
	if(ranged_focus)
		ranged_count("转火射手")
	group_reasons[reason]++
	dummy_record?.event("切换主攻", "对手[previous] → 对手[next.number]，[reason]")
	if(npc_pilot)
		fighter.target = target

// 与人形检视 status_effect_examines() 使用同一公开提示。只保存本次目击的效果实例。
/datum/z121_fight_foe
	var/datum/weakref/seen_curtain
	var/curtain_death_at
	var/curtain_revision
	var/turf/curtain_origin
	var/turf/curtain_tile
	var/datum/weakref/curtain_head

/datum/z121_ai_fight/proc/observe_curtain(datum/z121_fight_foe/entry, mob/living/other)
	if(!ishuman(other) || entry.retired || !z121_fight_enemy_awake(fighter) || knockout_pending())
		return
	var/datum/status_effect/buff/necra_death_curtain/veil = other.has_status_effect(/datum/status_effect/buff/necra_death_curtain)
	entry.seen_curtain = istype(veil) && veil.examine_text && !veil.triggered && !apparent_death(other) ? WEAKREF(veil) : null

/datum/z121_ai_fight/proc/observed_death_curtain()
	if(!primary_foe?.seen_curtain || primary_foe.retired || !primary_foe.seen_now || QDELETED(enemy) || enemy.stat == DEAD)
		return FALSE
	var/datum/status_effect/buff/necra_death_curtain/veil = primary_foe.seen_curtain.resolve()
	return veil && !veil.triggered && veil.owner == enemy && veil.examine_text && enemy.has_status_effect(/datum/status_effect/buff/necra_death_curtain) == veil && !apparent_death(enemy)

// COMSIG_MOB_DEATH 先于帷幕的 COMSIG_LIVING_DEATH。这里仅锁存目击，等原生致命攻击结束再判断。
/datum/z121_ai_fight/proc/note_curtain_death(datum/z121_fight_foe/entry, mob/living/carbon/human/target)
	if(duel || !sustained_combat() || (!player && !npc_pilot) || entry != primary_foe || target != enemy || !entry.engaged || !entry.death_recorded)
		return
	// 入选名单或直接指定主攻不足以授权死后补斩，双方至少有一次实际攻防记录。
	if(!entry.strikes && !entry.incoming && !entry.area_hits && !entry.received && !entry.special_received)
		return
	var/datum/status_effect/buff/necra_death_curtain/veil = entry.seen_curtain.resolve()
	if(!veil || veil.owner != target || veil.triggered || !veil.examine_text || !pilot_can_act() || !has_control(require_awake = FALSE))
		return
	if(is_searching() || changing_focus || !z121_fight_enemy_awake(fighter) || knockout_pending() || !can_observe_enemy())
		return
	entry.curtain_death_at = target.timeofdeath
	entry.curtain_revision = control_revision
	entry.curtain_origin = fighter.loc
	entry.curtain_tile = target.loc
	entry.curtain_head = WEAKREF(target.get_bodypart(BODY_ZONE_HEAD))
	entry.watch_curtain_body(target)

/datum/z121_fight_foe/proc/watch_curtain_body(mob/living/target)
	// 撤销后同拍复死、退回原格、重新登入都不能沿用旧机会。原有退场信号也会清空时间。
	RegisterSignal(target, list(COMSIG_LIVING_REVIVE, COMSIG_MOVABLE_MOVED, COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO), PROC_REF(departed))

/datum/z121_fight_foe/proc/clear_curtain_window()
	var/mob/living/target = body.resolve()
	if(target)
		UnregisterSignal(target, list(COMSIG_LIVING_REVIVE, COMSIG_MOVABLE_MOVED, COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO))
	curtain_death_at = null
	curtain_head = null
	curtain_origin = null
	curtain_tile = null
	seen_curtain = null
