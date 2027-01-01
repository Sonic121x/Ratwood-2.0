#include "ai_fight_timing.dm"
#include "ai_fight_progress.dm"
#include "ai_fight_consciousness.dm"
#include "ai_fight_slow_attacks.dm"
#include "ai_fight_rhythm.dm"
#include "ai_fight_angles.dm"
#include "ai_fight_charge_avoidance.dm"
#include "ai_fight_animals.dm"
#include "ai_fight_railings.dm"
#include "ai_fight_obstacles.dm"
#include "ai_fight_bait.dm"
#include "ai_fight_recovery.dm"
#include "ai_fight_pursuit.dm"
#include "ai_fight_duel_range.dm"
#include "ai_fight_pressure.dm"
#include "ai_fight_search.dm"
#include "ai_fight_parry.dm"
#include "ai_fight_guard_watch.dm"
#include "ai_fight_fire.dm"
#include "ai_fight_traps.dm"
#include "ai_fight_levels.dm"
#include "ai_fight_pilot.dm"
#include "ai_fight_npc_profile.dm"
#include "ai_fight_species.dm"
#include "ai_fight_exchange.dm"
#include "ai_fight_pacing.dm"
#include "ai_fight_rest_pressure.dm"
#include "ai_fight_rest_route.dm"
#include "ai_fight_trials.dm"
#include "ai_fight_stationary.dm"
#include "ai_fight_group.dm"
#include "ai_fight_learning.dm"
#include "ai_fight_adaptation.dm"
#include "ai_fight_special_wait.dm"
#include "ai_fight_commitment.dm"
#include "ai_fight_area.dm"

/client/var/datum/z121_ai_fight/z121_fight

/datum/z121_ai_fight
	var/defense = INTENT_PARRY
	var/client/player
	var/mob/living/carbon/human/fighter
	var/mob/living/enemy
	var/counter_ready = FALSE
	var/guard_until
	var/next_footwork = 0
	var/turf/last_footwork_origin
	var/walked_for_combat = FALSE
	var/busy = FALSE
	var/releasing = FALSE
	var/swing_interrupted = FALSE
	var/datum/intent/pressed_intent
	var/list/path
	var/turf/path_goal
	var/datum/intent/path_intent
	var/repath_at = 0
	var/turf/failed_origin
	var/failed_reach
	var/list/failed_edges
	var/list/failed_positions
	var/route_obstructed = FALSE
	var/blocked_since
	var/original_defense
	var/original_hand
	var/original_offhand_active
	var/list/original_items
	var/hands_changed = FALSE
	var/list/original_indices
	var/list/original_unarmed_indices

/datum/z121_ai_fight/New(client/controller, mob/living/carbon/human/pawn, mob/living/opponent, datum/z121_practice_round/practice, datum/z121_npc_pilot/pilot, list/selected)
	..()
	player = controller
	if(controller && !practice && !pilot)
		pilot_choices = list()
	fighter = pawn
	enemy = opponent
	recap_clock_start = world.time
	start_stamina_sample()
	duel = practice
	npc_pilot = pilot
	fighter.z121_combat_ai = src
	if(npc_pilot)
		npc_pilot.fight = src
	else if(duel)
		duel.fight = src
		if(uses_pawn_vision())
			fighter.update_fov_angles()
		var/datum/z121_practice_round/combat_dummy/practice_dummy = duel
		if(istype(practice_dummy) && practice_dummy.difficulty?.attack_interval)
			dummy_level = practice_dummy.difficulty
	else
		player.z121_fight = src
	original_zone = fighter.zone_selected
	original_aimheight = fighter.aimheight
	last_strike_mode = fighter.rmb_intent?.type
	original_defense = fighter.d_intent
	original_hand = fighter.active_hand_index
	original_offhand_active = fighter.oactive
	original_items = fighter.held_items.Copy()
	init_weapon_memory()
	original_indices = list(fighter.l_index, fighter.r_index)
	original_unarmed_indices = list(fighter.l_ua_index, fighter.r_ua_index)
	RegisterSignal(fighter, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING, COMSIG_MOB_DEATH), PROC_REF(body_lost))
	setup_opponents(selected)
	initialize_commitment()
	start_pacing()
	RegisterSignal(fighter, COMSIG_MOVABLE_BUMP, PROC_REF(observe_structure_bump))
	RegisterSignal(fighter, COMSIG_ATOM_BUMPED, PROC_REF(record_running_bump))
	RegisterSignal(fighter, COMSIG_CARBON_SWAPHANDS, PROC_REF(clear_turn_cache))
	RegisterSignal(fighter, COMSIG_MOVABLE_HEAR, PROC_REF(hear_spatial_invocation))
	RegisterSignal(fighter, COMSIG_LIVING_MIRACLE_SEAR, PROC_REF(miracle_sear_check))
	RegisterSignal(fighter, COMSIG_MOB_ITEM_ATTACK_POST_SWINGDELAY, PROC_REF(check_swing_target))
	RegisterSignal(fighter, list(COMSIG_MOB_ITEM_ATTACK, COMSIG_HUMAN_MELEE_UNARMED_ATTACK), PROC_REF(record_attack_intent))
	if(!validate())
		return
	var/starting_blocked = observe_ground_state() || fighter.pulledby == enemy
	if(starting_blocked)
		// 双臂可能暂时都被抓住，起身或挣脱后再检查哪只手能出招。
		needs_backup_hand = TRUE
	try_wield_weapon()
	if(!validate())
		return
	if(!starting_blocked && !prepare_hands() && !length(weapon_losses) && !has_weapon_backup())
		finish("手中没有可用的近战攻击。")
		return
	if(!validate())
		return
	// 管理员只在启用待命时开战斗模式。创建会话不能抵消本人关战斗模式的操作。
	if(!fighter.cmode && !player)
		fighter.cmode = TRUE
		fighter.on_cmode()
		if(QDELETED(src))
			return
	if(!fighter.cmode)
		finish("当前身体无法进入战斗模式。")
		return
	fighter.def_intent_change(defense)
	settle_combat_posture()
	RegisterSignal(fighter, COMSIG_LIVING_STATUS_IMMOBILIZE, PROC_REF(observe_bait_result))
	if(fighter.m_intent == MOVE_INTENT_RUN)
		fighter.toggle_rogmove_intent(MOVE_INTENT_WALK, TRUE)
		walked_for_combat = fighter.m_intent == MOVE_INTENT_WALK
	if(!validate())
		return
	if(istype(duel, /datum/z121_practice_round/combat_dummy))
		var/datum/z121_practice_round/combat_dummy/arena = duel
		arena.apply_mirror_opening()
		if(QDELETED(src) || !validate())
			return
	recap_target = "[enemy]"
	own_condition = new(fighter)
	bind_focus()
	watch_duel_sounds()
	if(!duel)
		start_combat_record()
	RegisterSignal(fighter, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(level_changed))
	watch_spell_warnings()
	START_PROCESSING(SSfastprocess, src)
	next_regular_at = world.time + SSfastprocess.wait
	schedule_extra_turn()
	if(!player)
		return
	var/datum/z121_fight_watch/watch = player.z121_fight_watch
	if(watch)
		watch.start_problem = null
		watch.retry_delay = 0
		watch.combat_trigger = null
		watch.begin_readout()
	to_chat(player, span_notice("AI代打开始交战，当前目标为[enemy]。手动操作时暂让控制，关闭战斗模式或在「AI代打」中停止。"))
	log_admin("[key_name(player)] 使用近战 AI 代打，敌人 [opponent_count()] 名，首要目标为 [key_name(enemy)]。")

/datum/z121_ai_fight/proc/body_lost()
	SIGNAL_HANDLER
	finish(fighter?.stat == DEAD && !duel ? "自身已死亡。" : "原身体已失效。")

// 原生武器前摇会让出执行权。结算前再查一次本场交战资格。
/datum/z121_ai_fight/proc/check_swing_target(datum/source, mob/living/victim)
	SIGNAL_HANDLER
	if(!releasing)
		return
	if(!can_resolve_swing(victim, committed = TRUE))
		return COMPONENT_ITEM_NO_ATTACK
	if(istype(outcome_intent, /datum/intent/effect/hobble))
		// 在原生前摇结束后采样，避免把别人趁前摇施加的减速算给本次攻击。
		hobble_pending = !enemy.has_status_effect(/datum/status_effect/debuff/hobbled)
	// 前摇期间可能有旁人走入顺势劈。原生第三击的两次挥击会分别经过此信号。
	var/datum/cleave_pattern/pattern = fighter.used_intent?.cleave
	if(pattern && !cleave_safe(pattern, victim, pattern.get_cleave_turfs(fighter, get_turf(victim))))
		swing_interrupted = TRUE
		return COMPONENT_ITEM_NO_ATTACK

// 失去行动资格时仍要处理断线、接管、离场、胜负及已经提交的跨层落地。
/datum/z121_ai_fight/proc/session_active(committed = FALSE)
	if(QDELETED(src) || finishing || changing_focus)
		return FALSE
	// 伤害、删除、追加击回调只封住旧动作，目标切换统一在决策入口执行。
	if(!duel && own_condition && (primary_foe?.retired || QDELETED(enemy) || (!sustained_combat() && enemy_condition.defeat_reason(enemy))))
		if(primary_foe?.retired || opponent_count() > 1 || npc_pilot)
			return FALSE
	// 睡眠会直接关闭战斗模式。先同时检查双方，避免把失能误认成主动退出或控制权变化。
	if(own_condition && !QDELETED(fighter) && !QDELETED(enemy))
		var/result = defeat_result()
		if(result)
			finish(result)
			return FALSE
	if(!has_control(require_awake = FALSE) || QDELETED(enemy))
		finish("当前身体、对手或管理员权限已失效。")
		return FALSE
	// 换手、换握后重新验证身体，避免在准备期间重伤仍注册调度并留下空战报。
	if(!own_condition)
		if(player?.z121_fight_watch?.wait_for_body())
			finish("身体暂时无法交战。")
			return FALSE
		if(!z121_fight_enemy_awake(fighter) || !(player ? permitted_foe(primary_foe, enemy) : z121_fight_enemy_awake(enemy)))
			finish("开战前参战者已失去意识。")
			return FALSE
	if(player && !fighter.cmode && player.z121_fight_watch)
		player.z121_fight_watch.stop("已关闭战斗模式。", FALSE)
		return FALSE
	if(!isnull(last_seen_at) && !fighter.cmode)
		finish("已退出战斗模式。")
		return FALSE
	// 已提交动作只复核本场资格和命中安全。暂停不能授权后续动作，也不能撤销已经出手的攻击。
	if(player)
		return committed || pilot_can_act()
	if(fighter.in_throw_mode || fighter.z121_dash || fighter.channeling_spell || fighter.click_intercept || player?.click_intercept)
		finish("其他操作已接管身体。")
		return FALSE
	if(!pressed_intent && (is_charging() || fighter.atkswinging))
		finish("已接回当前攻击。")
		return FALSE
	return TRUE

// 行动协程被中断时不能停掉 SSfastprocess。紧急避险只要求自身清醒。
/datum/z121_ai_fight/proc/session_valid(evacuating = FALSE, committed = FALSE)
	if(!session_active(committed) || !z121_fight_enemy_awake(fighter))
		return FALSE
	return evacuating || (!knockout_pending() && can_engage_enemy())

/datum/z121_ai_fight/proc/validate(committed = FALSE)
	if(!session_valid(committed = committed) || is_searching())
		return FALSE
	if(can_observe_enemy())
		if(profile_in_use && !committed && !profile_still_allowed(visible = TRUE))
			return FALSE
		return !npc_pilot || npc_can_engage(primary_foe, enemy)
	if(isnull(last_seen_at))
		finish("开战前已看不见目标。")
	else
		lose_contact()
	return FALSE

/datum/z121_ai_fight/proc/melee_intent(datum/intent/intent, obj/item/weapon)
	if(!intent || intent.no_attack || intent.tranged || intent.tshield)
		return FALSE
	if(!weapon)
		return istype(intent, /datum/intent/unarmed/punch) || istype(intent, /datum/intent/unarmed/claw)
	return weapon.force && !(weapon.item_flags & (ABSTRACT|NOBLUDGEON)) && intent.masteritem == weapon

/datum/z121_ai_fight/proc/intent_index(list/intents, obj/item/weapon, datum/intent/current)
	if(melee_intent(current, weapon))
		return intents.Find(current)
	for(var/i in 1 to length(intents))
		if(melee_intent(intents[i], weapon))
			return i
	return 0

/datum/z121_ai_fight/proc/prepare_hands()
	var/obj/item/weapon = fighter.get_active_held_item()
	var/index = usable_melee_index(fighter.active_hand_index)
	if(prefer_other_hand(weapon, index))
		hands_changed = TRUE
		if(fighter.swap_hand())
			if(!pilot_can_act())
				return FALSE
			interrupt_counter_setup("装备变化")
			index = usable_melee_index(fighter.active_hand_index)
	if(!index)
		return FALSE
	if(fighter.a_intent != fighter.possible_a_intents[index] || fighter.used_intent != fighter.a_intent)
		hands_changed = TRUE
		fighter.rog_intent_change(index)
	return TRUE

/datum/z121_ai_fight/proc/restore_hands()
	var/hand_to_restore = restore_hand || original_hand
	var/list/items_to_restore = restore_items || original_items
	if(fighter.active_hand_index != hand_to_restore)
		// 换手在更新双手后可能触发会等待的架势惩罚，不能阻塞接回身体的输入。
		INVOKE_ASYNC(fighter, TYPE_PROC_REF(/mob, swap_hand), hand_to_restore)
	if(fighter.active_hand_index != hand_to_restore)
		return
	for(var/hand in 1 to min(2, length(items_to_restore)))
		if(fighter.get_item_for_held_index(hand) != items_to_restore[hand])
			continue
		var/index = original_indices[hand]
		if(index != (hand == 1 ? fighter.l_index : fighter.r_index))
			fighter.rog_intent_change(index, hand != hand_to_restore)
		if(hand == 1)
			fighter.l_ua_index = original_unarmed_indices[hand]
		else
			fighter.r_ua_index = original_unarmed_indices[hand]
	var/other_hand = fighter.get_inactive_hand_index()
	if(original_offhand_active != fighter.oactive && other_hand && other_hand <= length(items_to_restore) && fighter.get_inactive_held_item() == items_to_restore[other_hand])
		fighter.oactive = original_offhand_active
		fighter.hud_used?.action_intent?.switch_intent(fighter.r_index, fighter.l_index, fighter.oactive)

/datum/z121_ai_fight/proc/finish(reason)
	if(QDELETED(src) || finishing)
		return
	if(duel)
		duel.finish(reason)
		return
	finishing = TRUE
	cancel_special_wait("战斗结束")
	var/datum/z121_fight_watch/watch = player?.z121_fight_watch
	var/notify = !watch || watch.end_encounter(reason, !!own_condition)
	if(dummy_record)
		archive_combat_record(reason)
	if(player && recap_target && check_rights_for(player, R_ADMIN))
		finish_attack_outcome()
		player.z121_last_fight_recap = build_recap(reason)
		to_chat(player, span_notice("[watch ? "本场结束，AI继续待命" : "AI代打已停止"]。[reason] 可用「AI代打复盘」查看本场记录。"))
	else if(player && notify)
		to_chat(player, span_notice("[watch ? "准备中断，AI继续待命" : "AI代打已停止"]。[reason]"))
	qdel(src)

/datum/z121_ai_fight/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	cancel_weapon_switch()
	reset_pawn_observation()
	unwatch_rest_lock()
	reset_rest_route()
	QDEL_NULL(dummy_record)
	QDEL_NULL(own_condition)
	enemy_condition = null
	ready_opportunity = null
	clear_opponents()
	unwatch_attack_entry()
	reset_guard_contact()
	unwatch_clash_recovery()
	unwatch_level_evidence()
	clear_level_tracking()
	unwatch_spell_warnings()
	clear_fire_route()
	clear_trap_route()
	clear_bench_route()
	clear_obstacle_memory()
	trap_sites.Cut()
	trap_tiles.Cut()
	contact_fire_origin = null
	known_boulders.Cut()
	burning_tiles.Cut()
	avoided_fires.Cut()
	fire_warnings.Cut()
	other_unknown_warnings.Cut()
	cancel_extra_turn()
	clear_turn_cache()
	clear_equipment_watch()
	reset_equipment_streak()
	reset_helmet_pressure()
	close_weapon_memory()
	if(player)
		if(player.z121_fight == src)
			player.z121_fight = null
			if(recap_target)
				player.z121_fight_watch?.finish_readout(melee_guard ? guard_tactic_sequence : null)
	unwatch_enemy_openings()
	if(enemy)
		UnregisterSignal(enemy, list(COMSIG_MOVABLE_Z_CHANGED, COMSIG_MOVABLE_MOVED, COMSIG_Z121_WEAPON_TELEGRAPH))
	if(fighter)
		if(fighter.z121_combat_ai == src)
			fighter.z121_combat_ai = null
			if(releasing)
				invalidate_pending_swing()
		UnregisterSignal(fighter, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOVABLE_Z_CHANGED, COMSIG_MOVABLE_BUMP, COMSIG_ATOM_BUMPED, COMSIG_CARBON_SWAPHANDS, COMSIG_LIVING_STATUS_IMMOBILIZE, COMSIG_MOB_ITEM_ATTACK_POST_SWINGDELAY, COMSIG_MOB_ITEM_ATTACK, COMSIG_HUMAN_MELEE_UNARMED_ATTACK))
		UnregisterSignal(fighter, COMSIG_MOVABLE_HEAR)
		UnregisterSignal(fighter, COMSIG_LIVING_MIRACLE_SEAR)
		cancel_press()
		if(!QDELETED(fighter))
			release_reactive_guard()
			restore_tactics()
		if(!QDELETED(fighter) && !duel && !manual_equipment && (!player || (player.mob == fighter && fighter.client == player)) && (!npc_pilot || (!fighter.client && !fighter.key && !fighter.mind?.key && !fighter.rts_order)))
			restore_starting_grip()
			if(releasing && fighter.is_swinging())
				fighter.swing_state = FALSE
			if(hands_changed || fighter.active_hand_index != (restore_hand || original_hand))
				restore_hands()
			if(fighter.d_intent == defense)
				fighter.def_intent_change(original_defense)
			var/restore_move_intent
			if(walked_for_combat && fighter.m_intent == MOVE_INTENT_WALK)
				restore_move_intent = MOVE_INTENT_RUN
			else if(!walked_for_combat && fighter.m_intent == MOVE_INTENT_RUN)
				restore_move_intent = pre_chase_intent
			if(restore_move_intent && !fighter.buckled)
				INVOKE_ASYNC(fighter, TYPE_PROC_REF(/mob, toggle_rogmove_intent), restore_move_intent, TRUE)
	dummy_level = null
	duel = null
	npc_pilot?.released(src)
	npc_pilot = null
	original_items = null
	restore_items = null
	path = null
	path_intent = null
	warned_turfs = null
	warning_impacts = null
	observed_wave_starts = null
	qingyun_pierce_mark = null
	enemy = null
	fighter = null
	player = null
	return ..()

/datum/z121_ai_fight/process()
	next_regular_at = world.time + SSfastprocess.wait
	return poll_fight("regular")

/datum/z121_ai_fight/proc/poll_fight(reason)
	if(uses_pawn_vision())
		fighter.update_fov_angles()
	if(!update_opponents())
		return QDELETED(src) ? PROCESS_KILL : null
	if(!session_active())
		return QDELETED(src) ? PROCESS_KILL : null
	// 预警与起身可跳过本轮选招，不能因此长期停在预判用的精确选区。
	if(!isnull(bind_window_at) && (world.time > bind_window_at || evading || warned_turfs[fighter.loc]))
		finish_bind_window()
	dummy_record?.sample(fighter)
	if(continue_combat && duel)
		if(can_observe_enemy())
			observe_foe_state(primary_foe, enemy)
		else
			primary_foe.stop_disabled_clock()
	var/waiting = update_knockout_wait()
	// 换层信号先于 Entered / Crossed，落地复核前不能提前恢复攻击。
	if(QDELETED(src) || level_landing_timer)
		return
	if(waiting)
		cancel_special_wait("受控或失能")
		finish_stall("等待恢复意识")
		observe_ground_state()
		if(!QDELETED(src) && z121_fight_enemy_awake(fighter))
			react_to_warnings()
		return
	refresh_contact()
	if(QDELETED(src))
		return PROCESS_KILL
	if(pawn_cue && is_searching())
		follow_pawn_cue()
		if(QDELETED(src))
			return PROCESS_KILL
	if(last_combat_turn_at == world.time && !busy)
		schedule_extra_turn()
		return
	var/sample_time = world.time
	var/revision = vision_revision
	observe_exchange()
	if(QDELETED(src))
		return
	var/mobility_only = FALSE
	if(react_to_warnings())
		if(QDELETED(src))
			return
		cancel_special_wait("紧急避险")
		finish_stall("紧急避险")
		end_ready_opportunity(TRUE)
		// 撤离由预警计时器优先处理。退路被堵或正在等移动冷却时也能开始起身。
		if((isnull(grounded_at) || rise_blocker()) && !cornered_by_blades())
			if((fighter.mobility_flags & MOBILITY_MOVE) && !fighter.buckled)
				return
			mobility_only = TRUE
	// 起身协程占用本轮，预警撤离和面对来招的防御仍可独立响应。
	if(!isnull(rising_hand))
		if(!moving && !evading && !fighter.pulledby)
			world.PushUsr(fighter, CALLBACK(src, PROC_REF(ground_defense)))
		return
	if(!busy && !moving && !evading && last_combat_turn_at != world.time && pawn_look_at != world.time)
		busy = TRUE
		turn_control_revision = control_revision
		INVOKE_ASYNC(src, PROC_REF(take_turn), reason, sample_time, revision, mobility_only)

/datum/z121_ai_fight/proc/observe_exchange()
	if(pilot_choices)
		sample_pilot_risk()
	observe_ground_state()
	sample_weapon_recovery()
	check_opening_door()
	if(recovering_stamina && !dummy_level?.basic && !(fighter.mobility_flags & MOBILITY_MOVE))
		watch_rest_lock()
	if(!is_searching())
		if(stationary_tile && !stationary_target_mobile())
			reset_stationary_target()
		observe_enemy_windup()
		// 挥击协程让出执行权时也保留目击记录。已经挥出的攻击不能撤回。
		guard_stops_preparation()
		handle_offhand_shield()

/datum/z121_ai_fight/proc/take_turn(reason, sample_time, revision, mobility_only = FALSE)
	if(QDELETED(src) || last_combat_turn_at == world.time || pawn_look_at == world.time || evading || moving || !session_valid())
		busy = FALSE
		return
	// 常规、补拍、反击和战技唤醒共用同一决策间隔。安全校验和预警撤离始终在此之前处理。
	// 已完成的蓄力可以按原生节奏松键，蓄力期间仍按档位限制新决策。
	if(dummy_level && !(pressed_intent && charge_percent() >= 100))
		if(world.time < dummy_level.next_decision_at)
			busy = FALSE
			return
		dummy_level.next_decision_at = world.time + dummy_level.decision_interval
	cancel_extra_turn()
	// 独立计时器唤醒及跨拍恢复不复用上一次轮询的观察。
	var/fresh = !isnull(sample_time) && sample_time == world.time && revision == vision_revision
	if(!fresh)
		observe_exchange()
		if(QDELETED(src))
			return
	begin_turn(reason, fresh)
	world.PushUsr(fighter, CALLBACK(src, PROC_REF(dispatch_fight_turn), mobility_only))
	if(QDELETED(src))
		return
	if(!pilot_can_act())
		clear_turn_cache()
		busy = FALSE
		return
	if(!is_searching())
		settle_combat_posture(end_of_turn = TRUE)
	end_turn()
	busy = FALSE
	resume_counter_wake()

/datum/z121_ai_fight/proc/dispatch_fight_turn(mobility_only)
	if(review_mobility() || QDELETED(src) || mobility_only)
		return
	if(is_searching())
		search_step()
	else if(validate())
		sample_contact()
		if(!dummy_level?.basic)
			sample_angle_exchange()
		combat_step()

/datum/z121_ai_fight/proc/hand_ready()
	return fighter.next_move <= world.time && (fighter.active_hand_index == 1 ? fighter.next_lmove : fighter.next_rmove) <= world.time && fighter.next_click < world.time && !fighter.is_swinging()

// 主动换手只为本拍能出的招。未够到的主手普攻仍只决定接近距离。
/datum/z121_ai_fight/proc/choose_offense(distance, threatened, opening, reserve, other_hand_ready, ready, side_ready)
	var/list/ratings = turn_ratings()
	var/list/plans = list()
	var/list/approach_plan
	if(ready)
		var/list/main = rank_attack_intents(fighter.possible_a_intents, fighter.get_active_held_item(), distance, threatened, opening, reserve, other_hand_ready, ratings)
		if(length(main))
			var/list/nearest = main[1]
			if(nearest["gap"])
				approach_plan = best_attack_plan(main)
			else
				plans += main
	var/list/side = offhand_counter_plans(opening, reserve, other_hand_ready, ratings)
	if(length(side))
		plans += side
	if(!opening && !other_hand_ready && distance <= 1)
		var/list/bash = shield_strike_plans(distance, reserve, ratings, threatened)
		if(length(bash))
			plans += bash
	if(side_ready)
		var/list/pressure = rank_attack_intents(fighter.possible_offhand_intents, fighter.get_inactive_held_item(), distance, threatened, 0, reserve, FALSE, ratings, swapping = TRUE, require_contact = TRUE)
		for(var/list/option as anything in pressure)
			if(!option["gap"])
				option["switch_hand"] = TRUE
				plans += list(option)
		var/list/specials = weapon_special_plans(reserve, 0, swapping = TRUE)
		if(length(specials))
			plans += specials
	var/list/utility
	if(ready && !other_hand_ready)
		for(var/list/special as anything in weapon_special_plans(reserve, opening))
			if(special["utility"])
				utility = special
			else
				plans += list(special)
	if(targeting_disabled())
		var/list/options = followup_options(plans, !duel && group_visible_count)
		var/list/follow = choose_safe_attack(options, approach_plan)
		if(follow?["try_sidestep"])
			follow = follow["fallback"]
		return remember_attack_choice(follow, options) || approach_plan
	if(!opening && !other_hand_ready && !threatened)
		weigh_attack_rhythm(plans)
		if(!dummy_level && ready && !pursuit_time_left())
			prepare_wear_options(plans)
	// 普攻首选同时作为佯攻的比较基准。只有新增了可行后招才重排。
	var/list/direct = pressure_choice(plans)
	if(!other_hand_ready && !threatened && !pursuit_time_left() && (!opening || can_pressure_parry() || contest_feint(direct)))
		var/list/feint = feint_plan(direct, reserve)
		if(feint)
			plans += list(feint)
			direct = prefer_defense_feint(direct, feint) ? feint : pressure_choice(plans)
	var/list/choice = direct?["special"] ? choose_safe_attack(plans, approach_plan, preferred_plan = direct) : direct
	// 只重排正常交锋的合法候选，反击、追击及已确认破绽沿用现场判断。
	if(!dummy_level && ready && !opening && !other_hand_ready && !threatened && !recovering_stamina && !pursuit_time_left())
		choice = adapt_offense(choice, plans, reserve)
	if(!dummy_level && ready && !opening && !other_hand_ready && !threatened && !recovering_stamina && choice?["short_wear"])
		var/hold = pressure_reserve(choice, reserve)
		if(hold && !can_spend_stamina(choice["cost"] + hold, reserve))
			// 不用低收益磨甲挤掉即将恢复的破防机会；仍能承担的轻招可正常出手。
			var/list/affordable = list()
			for(var/list/option as anything in plans)
				if(option["short_wear"] && can_spend_stamina(option["cost"] + hold, reserve))
					affordable += list(option)
			choice = best_pressure_plan(affordable)
			if(!choice)
				return
	if(ready && !other_hand_ready)
		note_stationary_decision(choice, plans)
	return remember_attack_choice(choice, plans) || utility || approach_plan

// 先找能伤及本体的招式。两手收益接近时不为抢几拍反复换手；同手内仍按速度、耐力决胜。
/datum/z121_ai_fight/proc/pressure_choice(list/plans)
	// 失能追击已单独筛过安全性。满伤头部的合法斩首仍可胜过打四肢的普通实伤。
	if(targeting_disabled())
		var/list/effective = list()
		for(var/list/plan as anything in plans)
			if(plan["score"] > 0 && !plan["gap"] && !plan["uncertain"] && (plan["terminal"] || plan["body_chance"] >= 50))
				effective += list(plan)
		return best_attack_plan(length(effective) ? effective : plans)
	if(stationary_active)
		var/list/cast = stationary_cast(plans)
		if(cast)
			return cast
	var/list/reliable = list()
	var/list/timely = list()
	var/waiting = pursuit_waiting_for_root()
	var/stable = stable_target_time()
	for(var/list/plan as anything in plans)
		if(plan["score"] <= 0 || plan["uncertain"] || plan["gap"])
			continue
		reliable += list(plan)
		if((!waiting && !stable) || (plan["armor_stops"] && !plan["quick_wear"] && !plan["control_followup"] && !plan["npc_effect"] && !plan["npc_ward"]))
			continue
		// 飘字阶段优先立即命中。定身末尾优先能在恢复移动前落下的整组攻击。
		var/datum/intent/second = plan["paired"]
		var/impact = plan["start_delay"] + plan["windup"] + (has_swing_delay(second) ? second.swingdelay : 0)
		if((waiting && !impact) || impact + world.tick_lag <= stable)
			timely += list(plan)
	if(length(reliable))
		plans = length(timely) ? timely : reliable
		var/list/direct = list()
		var/list/stable_damage = list()
		var/list/control_candidates
		for(var/list/plan as anything in plans)
			if(counter_strike_reliable(plan) && !plan["feint"] && !plan["parry_risk"])
				stable_damage += list(plan)
			else if(!waiting && !stable && plan["control_followup"] && valuable_art(plan))
				// 首击被甲挡下时，仍比较能在控制窗口内接上的实伤；不挤占现成破绽。
				LAZYADD(control_candidates, list(plan))
			if(!plan["armor_stops"] || plan["control_followup"] || plan["hobble_value"] || plan["quick_wear"] || plan["short_wear"] || plan["pressure_wear"] || plan["area_value"] || plan["npc_effect"] || plan["npc_ward"])
				direct += list(plan)
		// 仍有高频闪避反馈时保留原来的佯攻比较。弱点快攻、控制和磨甲按各自预期收益竞争。
		if(length(stable_damage) && !frequent_defense_intent("dodge"))
			plans = compare_head_options(direct, stable_damage)
			if(length(control_candidates))
				plans += control_candidates
		else if(length(direct))
			plans = direct
			if(construct_policy == /datum/species/construct/metal)
				// 混合候选先过弱点门槛，不能让略高分的冒险攻击在换手前挤掉另一手的稳定方案。
				plans = filter_head_gambles(plans)
	var/main_peak = 0
	var/side_peak = 0
	var/main_damage = FALSE
	var/has_bash = FALSE
	for(var/list/plan as anything in plans)
		if(plan["switch_hand"] || plan["shield_strike"])
			if(plan["shield_strike"])
				has_bash = TRUE
			side_peak = max(side_peak, plan["score"])
		else
			main_peak = max(main_peak, plan["score"])
			if(!plan["feint"] && !plan["offhand"] && secure_strike(plan))
				main_damage = TRUE
	if(!side_peak)
		return best_pressure_plan(plans)
	var/switching = !(has_bash && main_damage) && main_peak < side_peak * 0.9
	var/list/choices = list()
	for(var/list/plan as anything in plans)
		if(!!(plan["switch_hand"] || plan["shield_strike"]) == switching)
			choices += list(plan)
	return best_pressure_plan(choices)

// 每种战技分别预算脱身时间。两手同轮参选时，一手长时间定身不能连带降低另一手的分数。
/datum/z121_ai_fight/proc/choose_safe_attack(list/plans, list/approach_plan, preview = FALSE, turf/position, list/preferred_plan)
	var/list/best = preferred_plan || pressure_choice(plans)
	var/datum/special_intent/preferred = best?["special"]
	if(!preferred || !preferred.z121_self_commit() || !can_read_melee_cues())
		return best
	var/list/impacts = possible_weapon_impacts()
	var/turf/origin = position || fighter.loc
	var/first_hit = impacts?[origin]
	if(isnull(first_hit))
		return best
	var/preferred_blocked = FALSE
	var/list/quick = list()
	var/list/alternatives = list()
	for(var/list/plan as anything in plans)
		var/datum/special_intent/special = plan["special"]
		if(special)
			var/weight = special.z121_self_commit() ? special_safety_weight(special, origin, impacts, first_hit, plan["start_delay"] || 0) : 1
			if(!weight)
				if(plan == best)
					preferred_blocked = TRUE
				continue
			if(weight != 1)
				var/list/rated = plan.Copy()
				rated["score"] *= weight
				alternatives += list(rated)
				continue
		else if(plan["intent"] && quick_reply_fits(plan["intent"], plan["mode"], plan["windup"], first_hit, plan["offhand"] || plan["switch_hand"], paired = plan["paired"]))
			quick += list(plan)
		alternatives += list(plan)
	var/list/selected = pressure_choice(alternatives)
	if(!preview && selected?["special"] != preferred)
		recap_unsafe_attacks++
	if(preferred_blocked && !selected?["special"])
		return pressure_choice(quick) || list("try_sidestep" = TRUE, "fallback" = selected || approach_plan)
	return selected

/datum/z121_ai_fight/proc/special_safety_weight(datum/special_intent/special, turf/origin, list/impacts, first_hit, start_delay)
	if(!turn_cache_valid() || impacts != cached_impacts)
		return evaluate_special_risk(special, origin, impacts, first_hit, start_delay)
	var/key = "risk_[REF(special)]_[REF(origin)]_[start_delay]"
	var/list/ratings = turn_ratings()
	if(isnull(ratings[key]))
		ratings[key] = evaluate_special_risk(special, origin, impacts, first_hit, start_delay)
	return ratings[key]

/datum/z121_ai_fight/proc/evaluate_special_risk(datum/special_intent/special, turf/origin, list/impacts, first_hit, start_delay)
	var/click_lock = special.z121_click_lock()
	if(click_lock)
		click_lock = estimate_action_cooldown(click_lock)
	var/move_lock = special.z121_movement_lock()
	var/ready_in = max(0, movement_ready_at() - world.time, start_delay + move_lock)
	if(origin != fighter.loc)
		ready_in = max(ready_in, evasion_step_interval(fighter.loc, get_dir(fighter.loc, origin)))
	if(!can_walk_for_combat() || fighter.pulledby)
		ready_in = INFINITY
	var/steps = forecast_exit_steps(origin, impacts, ready_in)
	var/vulnerable_for = special.z121_vulnerability()
	var/exposed = vulnerable_for > 0 && start_delay + vulnerable_for >= first_hit
	var/unsafe = steps == INFINITY && (move_lock || exposed)
	// 即使贴墙无路，确认能在对方收招期间恢复行动和防御时也可抢攻。
	if(unsafe && !dummy_level && !enemy_hand_may_answer() && opening_time_left(FALSE) >= max(ready_in, start_delay + vulnerable_for, start_delay + click_lock) + world.tick_lag)
		return 1
	if(unsafe)
		return 0
	if(steps == 2 || exposed || (click_lock && start_delay + click_lock >= first_hit))
		return 0.75
	return 1

// 每个会话只分配一次，只在本轮内传递标量。位置、装备及攻击资格在实际提交时重新核对。
/datum/z121_exchange_state
	var/disabled
	var/distance
	var/threatened
	var/pressing
	var/opening
	var/other_hand_ready
	var/reserve
	var/press_charge
	var/give_ground
	var/pressure_parry
	var/guarding
	var/ready
	var/spacing

/datum/z121_ai_fight
	var/datum/z121_exchange_state/exchange_state = new

/datum/z121_ai_fight/proc/combat_step()
	if(counter_window && (world.time >= counter_window.deadline || !opening_time_left()))
		close_counter_window()
	if(charged_reply && (charged_reply != counter_window || remaining_press_windup() >= opening_time_left()))
		cancel_press()
	if(!isnull(grounded_at))
		recover_on_ground()
		return
	if(!isnull(interrupt_swing_at) && !interrupt_swing_active())
		cancel_press()
	if(fighter.pulledby == enemy)
		respond_to_grab()
		return
	if(!dummy_level && isliving(fighter.pulledby) && fighter.pulledby.grab_state > GRAB_PASSIVE && can_resist_grab(fighter.pulledby, defense_reserve(0)))
		cancel_press()
		stop_short_chase()
		resist_combat_grab()
		return
	if(fighter.incapacitated() || fighter.restrained() || fighter.notransform)
		cancel_press()
		return
	if(cornered_by_blades())
		ground_defense()
		stationary_reply(blade_reply = TRUE)
		return
	var/obj/item/active = fighter.get_active_held_item()
	var/hand_blocked = active?.obj_broken || !fighter.has_hand_for_held_index(fighter.active_hand_index, !!active) || fighter.check_arm_grabbed(fighter.active_hand_index)
	if(pressed_intent && (hand_blocked || pressed_intent != fighter.a_intent || pressed_intent.masteritem != active))
		cancel_press()
		if(QDELETED(src) || !length(weapon_losses) || !validate())
			return
	var/datum/z121_exchange_state/state = exchange_state
	state.disabled = targeting_disabled()
	state.opening = state.disabled ? 0 : opening_time_left()
	state.reserve = defense_reserve(state.opening)
	var/resting = !dummy_level?.basic && should_conserve_stamina(state.reserve)
	if(avoid_running_charge(state.reserve))
		return
	// 刚进入回气时清掉尚未提交的进攻，避免旧蓄力挡住退步。已挥出的攻击仍等原生结算。
	if(resting && uses_full_rest_tactics() && pressed_intent && !releasing)
		cancel_press()
		if(QDELETED(src) || !pilot_can_act())
			return
	if(holding_reactive_guard())
		// 持架不妨碍步行。先处理侧后方新增的夹击或挥击，无安全出口时保留原生架势。
		if(handle_flank(state.reserve, guarding = TRUE))
			return
		// 回气时持架也要寻找退路，不等预判落空再起步。
		if(resting && uses_rest_footwork())
			rest_route_step(walk_only = TRUE)
		else if(forecast_guard && world.time > forecast_attempt_at + 0.3 SECONDS && !state.disabled && !enemy_attack_pending())
			state.distance = get_dist(fighter, enemy)
			try_angle_step(state, guarding = TRUE)
		return
	var/review_hand = needs_backup_hand || hand_blocked || (!active && fighter.get_inactive_held_item()) || istype(active, /obj/item/rogueweapon/shield) || !melee_intent(fighter.a_intent, active)
	// 收起旧武器后，原生换手或双握可能占用为新武器预留的手。
	if(!weapon_switch && !pressed_intent && review_hand && (!resting || prefer_other_hand(active, usable_melee_index(fighter.active_hand_index))))
		if(!prepare_hands())
			if(QDELETED(src))
				return
			needs_backup_hand = TRUE
			// 断手、失械或武器损坏不应迫使有移动能力的角色留在攻击线内。
			if(resting && uses_full_rest_tactics() && rest_route_step(escape_only = TRUE))
				return
			// 手部可能仍可触碰物品，即使当前没有可用的徒手攻击。
			if((dummy_level && world.time < dummy_level.open_until) || enemy_attack_pending() || react_to_warnings())
				return
			if(!resting && try_priority_cover(state.reserve))
				return
			if(length(weapon_losses) && try_recover_weapon(state.opening, first_only = TRUE, adjacent_only = resting && uses_full_rest_tactics()))
				return
			if(resting && uses_full_rest_tactics())
				recover_in_motion(get_dist(fighter, enemy), state.reserve, enemy_attack_pending())
				return
			try_weapon_switch(state.opening, TRUE)
			return
		needs_backup_hand = FALSE
		if(!validate() || evading || warned_turfs[fighter.loc])
			return
	// 换握会重建原生招式列表。本拍结束后再选招，包含入门和普通档。
	if(!weapon_switch && (dummy_level || length(pickup_grips)) && !resting && try_wield_weapon())
		return
	fighter.face_atom(enemy)
	if(!resting && state.disabled && !weapon_switch && !has_secondary_threat() && (followup_delayed() || (dummy_level?.basic && known_enemy_guard())))
		cancel_press()
		stop_short_chase()
		if(!QDELETED(src) && !group_visible_count)
			try_recover_weapon(state.opening, first_only = needs_first_weapon(), adjacent_only = TRUE)
		return
	if(dummy_level?.basic)
		dummy_basic_step()
		return
	state.distance = get_dist(fighter, enemy)
	state.threatened = enemy_attack_pending()
	state.pressing = !state.threatened && (state.disabled || pursuit_time_left() > 0)
	if(state.pressing)
		entry_wait_until = world.time
		guard_until = null
	state.other_hand_ready = !state.disabled && enemy_hand_may_answer()
	if(!state.opening)
		counter_ready = FALSE
	var/datum/intent/incoming
	if(state.threatened)
		if(dummy_level?.basic)
			incoming = enemy.used_intent
		else
			incoming = isanimal(enemy) ? primary_foe?.live_swing() : observed_charge_threat()
	var/datum/intent/visible_swing
	if(enemy.is_swinging() && observed_victim?.resolve() == fighter)
		visible_swing = observed_intent?.resolve()
	// 原生防御姿态可能在本拍恢复招架资格。先切姿态，再决定能否迎蓄力压近。
	state.press_charge = update_defense(visible_swing || incoming, state.reserve, state.threatened && !resting)
	state.give_ground = state.threatened && !state.press_charge && !discount_enemy_windup()
	if(!visible_swing && !isnull(windup_seen_at) && state.give_ground && world.time < windup_seen_at + 1 SECONDS)
		visible_swing = windup_intent?.resolve()
	if(avoid_incoming(visible_swing, state))
		return
	if(!resting && try_priority_cover(state.reserve))
		return
	// 手边失械和换装也可能占掉这一拍。先提交能走的退步，无出口时仍允许原地取回武器。
	if(resting && (weapon_switch || length(weapon_losses)) && uses_rest_footwork() && rest_route_step(escape_only = TRUE))
		return
	if(restore_combat_loadout(state.opening))
		return
	if(!resting && !weapon_switch && !state.disabled && !state.threatened && !pressed_intent)
		if(!dummy_level && visible_casts[enemy] && try_cast_interrupt(state.reserve))
			return
		if(!state.opening && !state.other_hand_ready && (try_ward_push(state.reserve) || try_field_position(state.distance)))
			return
	// 回气时不另起换装。已收起旧件时允许在安全空档完成取物，不能一直空手等复攻。
	var/rearming = weapon_switch && !weapon_switch.stowing && !rest_escape_priority()
	if((weapon_switch || !state.threatened) && (!resting || !uses_rest_footwork() || rearming) && try_weapon_switch(state.opening))
		return
	if(resting)
		recover_in_motion(state.distance, state.reserve, state.give_ground)
		return
	// 有清醒威胁时只允许本手就地立即出招。预选过后位置、装备或防守需要仍可能改变。
	if(state.disabled && !duel && group_visible_count)
		try_contested_followup(state.distance, state.reserve, state.threatened)
		return
	choose_exchange(state)

/datum/z121_ai_fight/proc/avoid_incoming(datum/intent/visible_swing, datum/z121_exchange_state/state)
	if(handle_flank(state.reserve, visible_swing) || try_animal_defense(state) || react_to_committed_strike(visible_swing, state.reserve))
		end_ready_opportunity(TRUE)
		return TRUE
	if(recovering_from_clash())
		stop_short_chase()
		if(recovering_stamina)
			return FALSE
		if(can_walk_for_combat())
			strafe_player(weapon_spacing(), state.threatened, hold_range = TRUE)
		return TRUE
	if(protected_swing(pressed_intent) && !slow_swing_fits(pressed_intent, remaining_press_windup()))
		cancel_press()
	if(state.other_hand_ready && pressed_intent)
		var/remaining = pressed_intent.swingdelay_type ? pressed_intent.swingdelay : 0
		if(is_charging())
			remaining += max(0, pressed_intent.get_chargetime() - (world.time - charge_started_at()))
		if(!quick_reply_fits(pressed_intent, fighter.rmb_intent?.type, remaining, state.opening))
			cancel_press()
	// 尚未挥出的蓄力没有命中期限。普通避蓄力不持有回气断线许可，只能等距侧移，
	// 因而回气时交回完整退路判断。已挥出的攻击仍由上面的紧急避击优先处理。
	if(visible_swing && !visible_swing.parriable_intent && !committed_threat() && !(recovering_stamina && uses_rest_footwork()))
		// 已走出双方的触及距离时等这一击收招。仅蓄力未挥出的对手最多牵制一秒。
		if(state.distance > max(visible_swing.reach, fighter.a_intent?.reach))
			cancel_press()
			return !recovering_stamina
		if(step_before_unparriable(visible_swing) || QDELETED(src))
			return TRUE
	return FALSE

// 只在紧急行动、失能追击和回气均未接管时进行选招。
/datum/z121_ai_fight/proc/choose_exchange(datum/z121_exchange_state/state)
	if(resume_after_exit(state))
		return
	// 先检查本轮能否争取交缠。保留可以立即兑现的攻击，不在预判阶段更改攻击选区。
	var/bind_window = !dummy_level && !state.disabled && !state.pressing && !pressed_intent && !has_secondary_threat() && predict_bind(attack_unresolved(), TRUE)
	// 已迈出的诱步先复核第二步或回切；能在当前位置打到时直接让给正常反击。
	var/continuing = !!rhythm_origin
	if(continuing && try_tempo_action(state))
		return
	if(angle_return && rejoin_angle(state))
		return
	if(!bind_window && !state.threatened && !state.other_hand_ready && !state.disabled && retry_stalled_exchange(state.distance, state.reserve))
		return
	var/prioritize_hit = !dummy_level && !state.threatened && !state.other_hand_ready && !pressed_intent
	// 进阶在两轮攻击之间仍可移动和布防，但不能预先用换手、反击或蓄力绕过间隔。
	if(dummy_level && !dummy_level.attack_ready())
		state.ready = FALSE
		interrupt_counter_setup("难度间隔")
		if(try_defensive_step(state))
			return
		if(!continuing && try_tempo_action(state))
			return
		if(!state.disabled && (try_offhand_shield(state.opening, state.reserve, null) || try_recover_weapon(state.opening)))
			return
		if(!state.threatened && !state.pressing && state.distance <= fighter.a_intent.reach && try_ranged_approach(state.distance, state.reserve))
			return
		if(cooldown_footwork(state))
			return
		if(!state.give_ground && try_press_contact(state.distance))
			return
		if(!state.give_ground && hold_attack_range(state.distance))
			return
		if(state.distance > fighter.a_intent.reach && !state.give_ground)
			approach()
		else if(!state.disabled && (state.give_ground || (enemy_has_controls() && !state.pressing)))
			strafe_player(weapon_spacing(), state.give_ground, hold_range = TRUE)
		return
	var/datum/status_effect/buff/clash/enemy_guard = known_enemy_guard()
	if(enemy_guard)
		if(state.disabled)
			return
		if(state.distance <= max(2, fighter.a_intent.reach, pressure_reach()))
			play_against_guard(enemy_guard, state.distance, state.reserve)
		else if(!state.give_ground)
			approach()
		return
	// 预警、挣脱及已挥出的攻击先处理。可靠的反击不让位给普通换握、补盾或绕步。
	var/list/attack_aim
	var/datum/z121_counter_window/reply = state.disabled ? null : pending_counter()
	var/checked_shield = FALSE
	state.pressure_parry = !state.disabled && !pressed_intent && !state.threatened && !state.other_hand_ready && !state.pressing && can_pressure_parry()
	if(reply && !pressed_intent)
		attack_aim = choose_counter_reply(state.opening, state.reserve, state.other_hand_ready, state.pressing)
		mark_ready_opportunity(attack_aim)
		var/can_yield = counter_can_yield_step(attack_aim)
		if(can_yield && try_defensive_step(state, bind_window))
			return
		if(bind_window && attack_aim && !secure_strike(attack_aim) && !attack_aim["control_followup"] && prefer_bind_now())
			defense_hold_at = world.time
			return
		// 普通收招不等于破防。没有能兑现的反击时，也可根据实际受击部位主动诱招。
		if(can_yield && !secure_strike(attack_aim) && try_forecast_guard(state, bind_window))
			end_ready_opportunity(TRUE)
			return
		var/can_probe = !state.threatened && !state.other_hand_ready && !state.pressing && state.distance == 1 && !reply.is_feint && !reply.setup_spent && !reply.wait_until && !attack_aim?["step"]
		var/baits_before = recap_bait_attempts
		if(can_probe && !secure_strike(attack_aim) && !attack_aim?["special"] && !attack_aim?["control_followup"] && !attack_aim?["try_sidestep"] && try_predictive_bait(state.reserve))
			if(!QDELETED(src) && counter_window == reply && recap_bait_attempts > baits_before)
				reply.miss_reason = "改用诱招"
				give_up_counter_for_chase(TRUE)
			return
		// 反击选完再比较护位。不能等到已改为追击或已经为纯磨甲出手后才考虑举盾。
		checked_shield = TRUE
		if(try_offhand_shield(state.opening, state.reserve, attack_aim))
			end_ready_opportunity(TRUE)
			return
		// 已有控制可持续追击时，不因先前的短窗口等待手部冷却或取消新的蓄力。
		if((state.pressing || state.press_charge) && !state.other_hand_ready && (!attack_aim || attack_aim["preparing"]))
			give_up_counter_for_chase(TRUE)
			reply = null
			attack_aim = null
		if(reply && can_probe && !dummy_level && ((!secure_strike(attack_aim) && (state.pressure_parry || feint_defense_signal())) || contest_feint(attack_aim)) && try_counter_feint(attack_aim, state.reserve, reply))
			return
		if(reply && state.pressure_parry && !secure_strike(attack_aim) && try_parry_adjustment(attack_aim, state.reserve, reply, state.opening))
			return
		if(attack_aim?["preparing"] && !state.threatened && !reply.setup_spent && !reply.wait_until && !reply.needs_approach && try_press_contact(state.distance))
			return
		if(attack_aim && prepare_counter_reply(attack_aim))
			return
		if(!attack_aim && reply && !reply.needs_approach && !state.threatened && (!dummy_level?.basic || !state.other_hand_ready) && give_up_counter_for_chase(TRUE))
			reply = null
	if(!prioritize_hit && !state.pressing && !attack_aim && !pressed_intent && try_recover_weapon(state.opening))
		return
	if(reply && !pressed_intent && !attack_aim && !state.threatened && (!dummy_level || !state.other_hand_ready) && give_up_counter_for_chase())
		entry_wait_until = world.time
		approach()
		return
	if(!state.pressing && !attack_aim && !pressed_intent && !counter_window?.pursuing)
		var/followup = state.opening && (counter_ready || guard_reply_available() || world.time < feint_opening_until || counter_wake_timer)
		if(!prioritize_hit && !followup && try_combat_grip(state.distance, state.opening, state.other_hand_ready, state.threatened))
			return
		if(reply)
			// 仍在等合法出手或需要防守，不能把它当成普通追击。
			if(!dummy_level?.basic && !hand_ready() && !state.threatened)
				cooldown_footwork(state)
			return
	state.spacing = clamp(fighter.a_intent.reach, 2, 3)
	// 只为同一轮起手短暂留出招架或侧移的时间，敌人一直蓄力也会重新进攻。
	if(!state.give_ground || state.distance > state.spacing)
		guard_until = null
	else if(isnull(guard_until))
		guard_until = (isnull(windup_seen_at) ? world.time : windup_seen_at) + 1 SECONDS
	state.guarding = !state.opening && !pressed_intent && world.time < guard_until
	state.ready = world.time >= special_recovery_until && hand_ready()
	var/attack_window = (counter_window?.pursuing || (state.pressing && !attack_aim)) ? 0 : state.opening
	if(!dummy_level?.basic && state.other_hand_ready)
		// 即使本轮已经放弃反击准备，另一手仍可能还击。保留快攻时限，避免把零窗口传给 quick_reply_fits。
		attack_window = state.opening
	var/idle = !pressed_intent && !state.guarding
	var/alternate = idle && !attack_window && !state.other_hand_ready
	var/side_ready = alternate && pressure_hand_ready()
	var/choosing = idle && (state.ready || attack_window || side_ready || (alternate && ((state.distance <= 1 && shield_strike_ready()) || can_attempt_feint())))
	if(choosing && !attack_aim)
		attack_aim = choose_offense(state.distance, state.threatened, attack_window, state.reserve, state.other_hand_ready, state.ready, side_ready)
		mark_ready_opportunity(attack_aim)
	// 两手与战技只选一次。已确认的窗口和能立即兑现的实伤优先于让出先手。
	var/datum/intent/paired = attack_aim?["paired"]
	var/timely = secure_strike(attack_aim) && !attack_aim["start_delay"] && !attack_aim["windup"] && !attack_aim["rhythm_risk"] && (!paired || !attack_windup(paired))
	if(!timely && !reply && !attack_aim?["control_followup"] && !attack_aim?["feint"] && !attack_aim?["break_parry"] && try_defensive_step(state, bind_window))
		return
	if(bind_window && !timely && !attack_aim?["control_followup"] && prefer_bind_now())
		defense_hold_at = world.time
		end_ready_opportunity(TRUE)
		return
	// 原地即可执行的反制不依赖能否走诱步。先给已确认破绽、控制追击和安全实伤让路。
	if(!timely && !state.disabled && !reply && !attack_aim?["feint"] && !attack_aim?["control_followup"] && !attack_aim?["break_parry"] && !valuable_art(attack_aim))
		if(try_forecast_guard(state, bind_window))
			end_ready_opportunity(TRUE)
			return
		if(!dummy_level?.basic && !state.threatened && !state.pressing && !state.other_hand_ready && !secure_strike(attack_aim) && try_predictive_bait(state.reserve))
			return
	if(!dummy_level && !reply && !timely && try_special_wait(state, attack_aim))
		return
	if(!timely && !state.disabled && !state.threatened && !pressed_intent && defer_costly_trade(attack_aim))
		if(!reply)
			cooldown_footwork(state)
		return
	if(!continuing && !reply && !timely && !attack_aim?["feint"] && !attack_aim?["break_parry"] && try_tempo_action(state))
		return
	if(prioritize_hit && !reply && (!attack_aim || attack_aim["gap"]) && try_wield_weapon())
		return
	// 普通出招先比较当前两手，再决定是否值得花掉这一拍诱招、补捡第二件装备或切换握法。
	if(prioritize_hit && !state.disabled && !reply && !state.pressing && !secure_strike(attack_aim) && !valuable_art(attack_aim) && !attack_aim?["feint"])
		if(try_recover_weapon(state.opening))
			return
		if(!counter_window?.pursuing && !state.opening && try_combat_grip(state.distance, state.opening, state.other_hand_ready, state.threatened))
			return
	if(!state.disabled && !checked_shield && try_offhand_shield(state.opening, state.reserve, attack_aim))
		end_ready_opportunity(TRUE)
		return
	var/adjusting = !state.ready && !attack_aim && !reply && !state.guarding
	if(adjusting && cooldown_footwork(state))
		return
	if(attack_aim && (!validate() || evading || warned_turfs[fighter.loc]))
		return
	if(!adjusting && state.pressure_parry && !reply && !state.guarding && !secure_strike(attack_aim) && !attack_aim?["feint"] && try_parry_adjustment(attack_aim, state.reserve, null, attack_window))
		return
	if(choosing && avoid_defended_trade(state, attack_aim))
		return
	if(choosing)
		if(attack_aim?["try_sidestep"])
			if(!parry_hold_this_turn() && strafe_player(weapon_spacing(), state.give_ground, safer_only = TRUE))
				return
			attack_aim = attack_aim["fallback"]
			if(reply && !attack_aim)
				return
		if(attack_aim && submit_alternate(attack_aim, state.reserve, attack_window))
			return
	resolve_exchange(state, attack_aim, choosing && attack_aim && !attack_aim["gap"])

// 进阶的难度间隔和普通手部冷却共用同一次走位机会。没选中反招架落点仍可截步或接敌。
/datum/z121_ai_fight/proc/cooldown_footwork(datum/z121_exchange_state/state)
	if(state.disabled || state.pressing || state.threatened || (dummy_level?.basic && state.other_hand_ready) || known_enemy_guard())
		return FALSE
	// 多波战技在首波之后仍有未结算的覆盖区。紧急避险已在上游处理。
	if(attack_unresolved())
		return TRUE
	if(try_defensive_step(state))
		return TRUE
	if(exit_home && fighter.loc == exit_landing && enemy.loc == exit_target && !enemy_lane_to(fighter.loc) && exchange_reach(TRUE))
		return TRUE
	// 无断线位置时仍可在冷却中改善角度，不为换角主动迎向另一把武器。
	if(state.other_hand_ready)
		return try_angle_step(state)
	if(try_animal_spacing(state) || try_defense_flank(state))
		return TRUE
	if(!angle_finish && !dummy_level && !state.opening && try_stationary_shift(state.reserve))
		return TRUE
	if(try_angle_step(state))
		return TRUE
	return try_parry_adjustment(null, state.reserve, null, state.opening)

/datum/z121_ai_fight/proc/resolve_exchange(datum/z121_exchange_state/state, list/attack_aim, attack_selected)
	// 冷却中仍按下一击能用的距离走位，不能被上一击的短招或慢招固定在错误射程。
	var/datum/intent/travel_intent = (!state.ready && !pressed_intent && !attack_aim && !state.guarding) ? spacing_attack_intent(visible_enemy_reach()) : fighter.a_intent
	var/in_reach = !attack_aim?["gap"] && state.distance <= travel_intent.reach
	if(in_reach)
		in_reach = travel_intent == fighter.a_intent ? fighter.CanReach(enemy, fighter.get_active_held_item()) : attack_lane_clear(fighter.loc, enemy.loc, travel_intent)
	if(in_reach)
		blocked_since = null
		if(!evading)
			resume_approach()
	if(pressed_intent && !state.threatened && !state.other_hand_ready)
		var/adjust_range = in_reach && range_penalty(pressed_intent, state.distance)
		if((!in_reach || adjust_range) && follow_charged_attack(charged_reply?.deadline, adjust_range))
			return
		if(adjust_range && should_replace_charge(state.distance, state.reserve))
			recap_range_cancels++
			cancel_press()
			return
	if(pressed_intent && (!in_reach || pressed_intent != fighter.a_intent || fighter.atkswinging != LEFT_CLICK))
		cancel_press()
		if(pending_counter())
			return
	if(pressed_intent && !can_afford_attack())
		cancel_press()
		stop_short_chase()
		return
	if(exchange_footwork(state, attack_aim, in_reach, state.ready && attack_selected))
		return
	if(!in_reach)
		counter_ready = FALSE
		cancel_press()
		approach(travel_intent)
		return
	blocked_since = null
	path = null
	if(!state.ready || state.guarding)
		return
	if(!pressed_intent && !attack_selected)
		if(!state.threatened && !state.other_hand_ready && !state.disabled)
			no_candidate_at = world.time
		if(!state.disabled && !parry_hold_this_turn() && visible_shield_zone())
			strafe_player(weapon_spacing(), FALSE, TRUE)
		return
	if(validate() && !evading && !warned_turfs[fighter.loc] && can_afford_attack(attack_aim?["mode"]) && get_dist(fighter, enemy) <= fighter.a_intent.reach && fighter.CanReach(enemy, fighter.get_active_held_item()))
		attack(attack_aim?["zone"], attack_aim?["mode"], attack_aim?["strong_reply"], attack_aim)

// 换手、佯攻和战技自行完成提交。已尝试的动作即使被原生限制拦下，也不在同拍改出第二招。
/datum/z121_ai_fight/proc/submit_alternate(list/attack_aim, reserve, attack_window)
	if(attack_aim["shield_strike"])
		use_shield_strike(attack_aim)
		return TRUE
	if(attack_aim["switch_hand"])
		perform_pressure_switch(attack_aim)
		return TRUE
	if(attack_aim["offhand"])
		last_offhand_opening = counter_window
		use_offhand_counter(attack_aim["index"], allow_wear = attack_aim["quick_wear"], fallback_plan = attack_aim)
		return TRUE
	if(attack_aim["feint"])
		if(!try_offensive_feint() && !QDELETED(src))
			reject_attack("佯攻未发动", attack_aim)
		return TRUE
	if(attack_aim["special"])
		if(!try_weapon_special(reserve, attack_window, attack_aim) && !QDELETED(src))
			reject_attack("战技未发动", attack_aim)
		return TRUE
	if(!apply_attack_intent(attack_aim))
		reject_attack("意图失效", attack_aim)
		return TRUE
	return FALSE

/datum/z121_ai_fight/proc/exchange_footwork(datum/z121_exchange_state/state, list/attack_aim, in_reach, can_hit)
	if(pressed_intent)
		return FALSE
	if(in_reach && !can_hit && !state.ready && !state.threatened && !state.pressing && try_ranged_approach(state.distance, state.reserve))
		return TRUE
	// 已有一击就先打。留守、诱招、另一手可能反击都不能长期占用接敌空档。
	if(!state.give_ground && !can_hit && try_press_contact(state.distance))
		return TRUE
	if(state.other_hand_ready && (!can_hit || !in_reach) && (dummy_level || in_reach || state.threatened))
		strafe_player(weapon_spacing(), dummy_level || state.threatened, hold_range = !dummy_level && !state.threatened)
		return TRUE
	if(!state.ready && stationary_shift_ready)
		if(in_reach && state.distance <= preferred_contact_distance() && !state.threatened && !state.other_hand_ready && stationary_attack_window() && stationary_special_reaches(state.distance))
			return TRUE
		stationary_shift_ready = FALSE
	if(!state.pressing && try_matchup_step(state.distance, state.opening, state.other_hand_ready, in_reach, can_hit, state.threatened))
		return TRUE
	if(!state.disabled && in_reach && !state.opening && state.ready && !state.guarding && !state.threatened && !state.other_hand_ready)
		if(!secure_strike(attack_aim) && try_contact_step(attack_aim, state.distance, state.reserve))
			return TRUE

	if(!state.pressing && !state.ready && !state.opening && !state.threatened)
		if(try_intercept_step() || (in_reach && hold_attack_range(state.distance)))
			return TRUE
	// 玩家可以点地格瞄准。在等待出手或观察敌人起手的时间里绕位，到反击时照常出招。
	if(!state.pressing && enemy_has_controls() && (!state.ready || state.guarding) && (in_reach || (state.give_ground && state.distance <= state.spacing)))
		if(strafe_player(weapon_spacing(), state.give_ground && !state.opening) || QDELETED(src))
			return TRUE
	if(!state.pressing && !state.opening && (!state.ready || (state.guarding && defense == INTENT_DODGE)))
		if(!state.give_ground && in_reach)
			return TRUE
		// 短兵还差一格时，可在本手攻击冷却中贴近，不能被两格防守间距卡住。
		if((in_reach || state.give_ground) && state.distance < state.spacing && (make_space(state.spacing) || QDELETED(src)))
			return TRUE
		if(state.distance <= state.spacing && (in_reach || state.give_ground) && (!state.ready || (state.guarding && !in_reach)))
			return TRUE

	return FALSE

/datum/z121_ai_fight/proc/update_defense(datum/intent/incoming, reserve, consider_entry = FALSE)
	if(!pilot_can_act() || dummy_level?.beginner || empty_stamina_defense())
		return FALSE
	var/desired = INTENT_PARRY
	var/hold_parry = FALSE
	var/distance = get_dist(fighter, enemy)
	if(defense_available() && (incoming || !fighter.mob_can_parry || distance <= 1 || distance <= visible_enemy_reach() || live_cast_cue(enemy)))
		prepare_parry_mode(incoming, distance, reserve)
		var/can_parry = can_parry_incoming(incoming)
		hold_parry = consider_entry && can_parry && can_press_windup()
		if((!can_parry || (!hold_parry && prefer_light_dodge(reserve))) && can_dodge_incoming(incoming, can_parry))
			desired = INTENT_DODGE
		if(is_admin_pilot() && saving_stamina())
			desired = pilot_defense_choice(incoming, desired, can_parry)
			if(desired != INTENT_PARRY)
				hold_parry = FALSE
	if(desired != defense || fighter.d_intent != desired)
		defense = desired
		fighter.def_intent_change(defense)
		dummy_record?.event("防守切换", defense == INTENT_DODGE ? "闪避" : "招架")
	return hold_parry

/datum/z121_ai_fight/proc/make_space(limit)
	if(world.time < max(next_footwork, movement_ready_at()))
		return FALSE
	var/turf/best_step = spacing_step(limit)
	next_footwork = world.time + 1 SECONDS
	if(!best_step && last_seen_tile && get_dist(fighter, last_seen_tile) < limit && check_rear_ground())
		return TRUE
	return best_step && move_one(best_step, purpose = recovering_stamina ? "回气" : "射程控制", urgent = committed_threat())

/datum/z121_ai_fight/var/list/press_spell_choice

/datum/z121_ai_fight/proc/attack(zone, mode, strong_reply = FALSE, list/plan, ground_reply = FALSE, blade_reply = FALSE)
	if(!pilot_can_act() || !profile_still_allowed())
		return
	if(!dummy_level?.basic && !spell_attack_useful(pressed_intent ? press_spell_choice : plan))
		cancel_press()
		return
	if((dummy_level && !dummy_level.attack_ready()) || followup_delayed())
		cancel_press()
		return
	if(guard_stops_preparation() || recovering_from_clash())
		if(watched_guard)
			hold_guard_attack()
		cancel_press()
		return
	if(!ground_reply && (fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND)))
		cancel_press()
		return
	if(charged_reply && (charged_reply != counter_window || remaining_press_windup() >= opening_time_left()))
		cancel_press()
		return
	if(pressed_intent && (!strong_charge_still_fits() || !guard_charge_still_fits()))
		cancel_press()
		return
	// 主副手都在松键前核对双方姿势、实际可打部位和可见盾护。
	zone = review_attack_zone(pressed_intent ? fighter.zone_selected : zone, mode)
	if(!zone)
		reject_attack("选区失效", plan)
		cancel_press()
		return
	if(pressed_intent && zone != fighter.zone_selected)
		aim_at_zone(zone)
	if(!pressed_intent)
		stop_short_chase()
		aim_at_zone(zone)
		if(QDELETED(src) || evading || unsafe_for_reply(blade_reply))
			return
		if(!apply_attack_mode(mode, strong_reply))
			reject_attack("姿态失败", plan, mode, zone)
			return
		cancel_counter_wake()
		charged_reply = pending_counter()
		track_pressure_plan(plan)
		press_spell_choice = plan
		pressed_intent = fighter.a_intent
		guard_counter_press = guard_reply_available()
		press_attack(enemy)
		if(QDELETED(src) || !pressed_intent)
			return
	if(fighter.atkswinging != LEFT_CLICK || fighter.used_intent != pressed_intent)
		reject_attack("按下未生效", plan, mode, zone)
		cancel_press()
		return
	if(pressed_intent.get_chargetime())
		if(!is_charging())
			reject_attack("蓄力未建立", plan, mode, zone)
			cancel_press()
			return
		if(charge_percent() < 100)
			// 副手反击在自己的蓄力循环里等待，期间也要响应对方重新起手。
			if(protected_swing(pressed_intent) && !slow_swing_fits(pressed_intent, remaining_press_windup()))
				cancel_press()
				return
			if(charged_reply && !offhand_reply_active)
				schedule_counter_wake(charge_started_at() + pressed_intent.get_chargetime())
			return
		// 蓄力中对手可能已折返或绕到障碍后，松键前重算剩余前摇的攻击线。
		var/coverage = strike_coverage(pressed_intent, remaining_press_windup())
		if(!isnull(coverage) && !coverage)
			cancel_press()
			return
	// 从按下到松开可能换了装备、跨过连段期限，或者有旁人进入追加击范围。
	var/impact = remaining_press_windup()
	var/datum/intent/paired = planned_paired_intent(fighter.get_active_held_item(), FALSE, impact)
	if(!slow_swing_fits(pressed_intent, impact) || (paired && !pair_fits(pressed_intent, paired, FALSE, impact)) || !can_afford_attack())
		cancel_press()
		return
	if(!validate() || guard_stops_preparation() || evading || unsafe_for_reply(blade_reply))
		if(!QDELETED(src))
			cancel_press()
		return
	if(!dummy_level?.basic && !spell_attack_useful(press_spell_choice))
		cancel_press()
		return
	counter_ready = FALSE
	swing_interrupted = FALSE
	releasing = TRUE
	watch_attack_entry()
	var/prior_commit = last_commit_at
	fighter.ClickOn(enemy, "left=1")
	if(QDELETED(src))
		return
	unwatch_attack_entry()
	finish_attack_outcome()
	if(prior_commit == last_commit_at && !swing_interrupted && !is_searching() && !watched_guard && !evading)
		reject_attack("原生拒绝", plan, mode, zone)
	dummy_level?.finish_strike(fighter, enemy)
	releasing = FALSE
	cancel_press()

/datum/z121_ai_fight/proc/cancel_press(restore_posture = TRUE)
	press_spell_choice = null
	QDEL_NULL(npc_charge)
	clear_pressure_plan()
	charged_reply = null
	charge_stepped = FALSE
	cancel_guard_kick()
	interrupt_swing_at = null
	guard_counter_press = FALSE
	confirmed_strong_attack = FALSE
	if(!pressed_intent)
		return
	pressed_intent = null
	if(player && (fighter?.channeling_spell || (manual_equipment && press_mouse_revision != player.z121_fight_watch?.mouse_revision)))
		return
	if(!QDELETED(fighter) && fighter.client == player)
		fighter.stop_attack()
		if(restore_posture && pilot_can_act())
			settle_combat_posture()
		return
	// 身体被删除或客户端已换身时，旧身体的 stop_attack 无法清理原连接的蓄力。
	if(player && (player.mob == fighter || !player.mob?.atkswinging))
		STOP_PROCESSING(SSmousecharge, player)
		player.charging = 0
		player.chargedprog = 0
		player.tcompare = null
		player.mouse_pointer_icon = 'icons/effects/mousemice/human.dmi'
	if(!QDELETED(fighter) && !fighter.client)
		fighter.stop_attack()

/datum/z121_ai_fight/proc/can_step(turf/destination)
	var/turf/origin = get_turf(fighter)
	return destination && origin && get_dist(origin, destination) == 1 && origin.z121_fight_path_step(fighter, destination, null)

/datum/z121_ai_fight/proc/can_walk_for_combat()
	if(!pilot_can_act())
		return FALSE
	if(!(fighter.mobility_flags & MOBILITY_MOVE) || player?.movement_blocked || player?.movement_locked || fighter.force_moving || fighter.throwing || fighter.incorporeal_move || fighter.shifting || fighter.notransform)
		return FALSE
	if(HAS_TRAIT(fighter, TRAIT_IN_FRENZY) || HAS_TRAIT(fighter, TRAIT_MOVEMENT_BLOCKED))
		return FALSE
	// 互抓时，即使挣开了对方，自己仍拖不动站稳的战斗角色。
	var/mob/living/held = fighter.pulling
	if(isliving(held) && !issimple(held) && held.cmode && !held.resting && !held.compliance && fighter.grab_state <= GRAB_PASSIVE && !held.incapacitated())
		return FALSE
	return TRUE

/datum/z121_ai_fight/proc/move_one(turf/destination, allow_fire = FALSE, escaping_trap = FALSE, purpose, urgent = FALSE, obj/structure/mineral_door/push_door)
	if(knockout_pending() && !evading && !escaping_trap)
		return FALSE
	if(moving || last_stop_at == world.time || world.time < movement_ready_at() || (fighter.pulledby && fighter.pulledby != fighter) || !can_walk_for_combat())
		return FALSE
	var/turf/origin = get_turf(fighter)
	if(!origin || !destination)
		return FALSE
	if(!evading && !escaping_trap && !urgent && length(visible_spell_locks) && leaves_spell_cover(destination, turn_view()))
		return FALSE
	// 记忆只用于挑选退路。实际落脚仍受原生碰撞、楼梯、移动代价及本场通行限制。
	var/by_memory = uses_pawn_vision() && !sees(destination)
	if(by_memory)
		if(!pawn_memory_edge(origin, destination) || push_door)
			return FALSE
		if(!walk_surface_safe(destination) || destination.z121_automatic_transfer() || !origin.z121_walk_edge(fighter, destination))
			pawn_ground -= destination
			path = null
			return FALSE
		for(var/obj/structure/stairs/stairs in origin)
			if(stairs.get_target_loc(get_dir(origin, destination)))
				pawn_ground -= destination
				return FALSE
		if(!switch_to_walk() || fighter.loc != origin)
			return FALSE
	var/on_fire = fire_at_step(origin)
	if(on_fire && !evading)
		queue_warning_scan()
		return FALSE
	// 仅完整脱困路线的第一个正交步可以过火。原格已熄灭或原定干地临时起火都要重算。
	var/crossing = allow_fire && evading && on_fire && (get_dir(origin, destination) in GLOB.cardinals) && sees(origin)
	var/turf/blocked_fire = blocking_fire(origin, destination)
	if(!blocked_fire && !evading && player && fighter.confused && length(burning_tiles))
		blocked_fire = confused_fire_risk(origin, destination)
	if(blocked_fire && !crossing)
		note_fire_avoidance(blocked_fire)
		return FALSE
	// 规划后可能有人放下巨石。先确认已经收步，再按实际姿态复核同格机关及斜移子步。
	if(fighter.m_intent == MOVE_INTENT_RUN && boulder_on_step(origin, destination, live = TRUE, check_confusion = TRUE))
		if(!slow_for_boulder() || fighter.loc != origin)
			return FALSE
	if(trap_move_risk(origin, destination) || !origin.z121_fight_path_step(fighter, destination, null, evading, crossing, plan_door = !!push_door))
		if(fighter.m_intent == MOVE_INTENT_RUN)
			var/obj/structure/blocker = origin.z121_step_obstacle(fighter, destination)
			if(blocker)
				brake_at_structure(blocker)
		return FALSE
	var/turf/contact = !is_searching() ? last_seen_tile : null
	var/short_escape = purpose == "连续断线"
	var/buffer_step = purpose == "回气加退"
	var/detour_step = purpose == "回气绕行"
	var/resting_step = recovering_stamina && !dummy_level?.basic && (purpose == "一步断线" || short_escape || buffer_step || detour_step)
	var/picking_up = purpose == "拾回武器" || purpose == "争夺增益"
	var/own
	var/other
	if(evading || escaping_trap)
		urgent = TRUE
		purpose = escaping_trap ? (contact_fire_on(origin) ? "离开接触火源" : "撤离陷阱") : (on_fire ? "撤离火区" : "范围预警")
	else if(urgent)
		purpose = purpose || "规避挥击"
	else if(contact && !picking_up && !resting_step && keep_ward_side(origin, destination))
		return FALSE
	else if(contact && purpose && !picking_up && !push_door && get_dist(destination, contact) > get_dist(origin, contact))
		if(!can_open_distance(origin, destination, purpose))
			hold_retreat()
			return FALSE
		if(!dummy_level?.basic && !resting_step)
			own = exchange_reach()
			other = max(1, visible_enemy_reach())
	if(recovering_stamina && !urgent && (!rest_walk_edge(origin, destination) || fighter.m_intent == MOVE_INTENT_RUN))
		return FALSE
	var/planned_exit = resting_step && uses_rest_footwork()
	if(contact && !urgent && !planned_exit && defer_rest_entry(origin, destination))
		return FALSE
	if(short_escape || planned_exit || buffer_step || detour_step)
		if(!has_control() || !can_observe_enemy() || fighter.pulling || evading || urgent || fighter.doing || attack_unresolved())
			return FALSE
		if(detour_step)
			if(!rest_detour_matches(origin, destination, contact))
				return FALSE
		else if(buffer_step)
			if(!planned_exit || !rest_buffer_matches(origin, destination, contact))
				return FALSE
		else
			if(!rest_escape_matches(origin, destination, contact))
				return FALSE
			var/reach = max(1, visible_enemy_reach())
			var/datum/intent/longest = rest_longest_intent(reach)
			if(rest_clearance(origin, reach, longest) || (length(rest_escape_path) == 1 && !rest_clearance(destination, reach, longest)))
				return FALSE
	else if(resting_step && (!rest_cut_ready() || !contact || !rest_clearance(destination, max(1, visible_enemy_reach()), rest_longest_intent(visible_enemy_reach()))))
		return FALSE
	if(purpose == "预判避击过渡" || purpose == "远程掩体")
		if(!contact || !uses_full_rest_tactics() || recovering_stamina || !has_control() || !can_observe_enemy() || enemy.loc != contact || fighter.doing || attack_unresolved() || pawn_ground_danger(destination))
			return FALSE
		if(purpose == "预判避击过渡" && (!retreat_ready() || fighter.m_intent == MOVE_INTENT_RUN))
			return FALSE
	if(purpose == "预防下一击" && (!contact || !retreat_ready() || recovering_stamina || enemy_lane_to(destination) || fighter.m_intent == MOVE_INTENT_RUN))
		return FALSE
	if(!urgent && ((contact && steps_into_swing(origin, destination)) || enters_charge_lane(origin, destination)))
		return FALSE
	if(push_door && (evading || fighter.m_intent == MOVE_INTENT_RUN || fighter.confused || push_door != walkable_door(destination) || push_door.isSwitchingStates))
		return FALSE
	var/guarded_step = !evading && !is_searching() && last_seen_tile && (get_dir(origin, last_seen_tile) & get_dir(origin, destination)) && can_press_windup()
	var/remembered_exit = recovering_stamina && (urgent || planned_exit) && rest_memory_edge(origin, destination) && (by_memory || !sees(destination))
	moving = TRUE
	var/step_revision = vision_revision
	var/ready_before = retreat_ready()
	door_action = push_door
	attempted_tile = destination
	move_actor(origin, destination)
	attempted_tile = null
	door_action = null
	moving = FALSE
	if(QDELETED(src))
		return FALSE
	if(fighter.loc != origin)
		finish_stall("实际移动")
		if(urgent && length(weapon_losses))
			interrupt_pickup_routes("紧急避让")
	var/ran = fighter.m_intent == MOVE_INTENT_RUN
	face_last_contact()
	if(resolve_structure_bump(purpose || (is_searching() ? "搜索" : "接近寻路")))
		return fighter.loc != origin
	if(push_door && opening_door)
		check_opening_door()
		return FALSE
	if(fighter.loc == origin)
		if(by_memory)
			LAZYREMOVE(pawn_ground, destination)
		if(!fighter.incapacitated() && can_walk_for_combat() && !fighter.pulledby)
			remember_stopped_step(origin, destination)
		return FALSE
	if(isturf(fighter.loc))
		if(uses_pawn_vision() && origin.z == fighter.z && get_dist(origin, fighter) == 1)
			if(!pawn_ground_danger(origin))
				LAZYSET(pawn_ground, origin, world.time)
			if(by_memory && fighter.loc == destination)
				vision_memory_steps++
		structure_step_taken(origin, fighter.loc)
		recap_fire_position(fire_at_step(fighter.loc), TRUE, crossing && fighter.loc == destination)
		record_trap_exit(origin, fighter.loc)
	if(fighter.loc == destination)
		if(remembered_exit)
			rest_escape_totals["按目击续走"]++
		if(pilot_fatigue)
			pilot_fatigue_step()
		var/phase = urgent ? "紧急规避" : (is_searching() ? "失联搜索" : (recovering_stamina ? "交锋回气" : "正常交锋"))
		movement_phases[phase]++
		if(recovering_stamina && !dummy_level?.basic)
			note_rest_followup(urgent, purpose, origin, destination, contact)
			note_rest_move(urgent, purpose, origin, destination, contact)
		else if(recovering_stamina && !urgent && !ran && contact && get_dist(destination, contact) < get_dist(origin, contact))
			rest_walks++
		if(urgent && !evading && !escaping_trap)
			note_strike_escape(origin, destination)
		if(contact)
			note_spacing_move(origin, destination, contact, purpose, urgent, own, other, ran, ready_before)
			if(!urgent && !dummy_level?.basic && ((resting_step && !planned_exit) || purpose == "预防下一击"))
				note_defensive_landing(origin, destination, contact, purpose, step_revision)
		if(ran)
			ran_steps++
		else
			walked_steps++
		record_chase_step(origin)
		if(!is_searching() && can_observe_enemy())
			if(guarded_step && defense == INTENT_PARRY)
				recap_guarded_steps++
			sample_contact(origin)
			if(!evading && (pressed_intent || counter_window))
				guard_stops_preparation()
			if(!evading && get_dist(origin, enemy) > 1 && get_dist(fighter, enemy) == 1)
				schedule_extra_turn(urgent = TRUE)
		if(!evading && !is_searching() && get_dist(fighter, last_seen_tile) > 1)
			move_requested = TRUE
	clear_turn_cache()
	last_footwork_origin = origin
	return TRUE

/datum/z121_ai_fight/proc/range_penalty(datum/intent/intent, distance)
	if(!intent.effective_range || !(enemy.mobility_flags & MOBILITY_STAND))
		return 0
	switch(intent.effective_range_type)
		if(EFF_RANGE_EXACT)
			return abs(distance - intent.effective_range)
		if(EFF_RANGE_ABOVE)
			return max(0, intent.effective_range - distance)
		if(EFF_RANGE_BELOW)
			return max(0, distance - intent.effective_range)
	return 0

// 从假想落点只读检查沿途的墙、窗和转角；实际出手仍由角色自己的 CanReach 决定。
/datum/z121_ai_fight/proc/attack_lane_clear(turf/position, turf/target, datum/intent/intent, mob/living/attacker = fighter, mob/living/victim = enemy)
	var/distance = get_dist(position, target)
	if(position.z != target.z || !distance || distance > intent.reach || (distance > 1 && !intent.masteritem && !isanimal(attacker)))
		return FALSE
	while(position != target)
		var/direction = get_dir(position, target)
		var/turf/next = get_step(position, direction)
		// 试算只检查点击线。传入 mover 会对沿途家具执行带交互副作用的 CanPass。
		if(!next || !position.Adjacent(next, victim))
			return FALSE
		if(next != target)
			if(next.density || !next.ClickCross(GLOB.reverse_dir[direction], FALSE, victim) || !next.ClickCross(direction, FALSE, victim))
				return FALSE
			for(var/mob/living/occupant in next)
				if(occupant != attacker && occupant != victim && occupant.density && !occupant.is_wallpressed() && (occupant.mobility_flags & MOBILITY_STAND))
					return FALSE
		position = next
	return TRUE

// 只在接近的最后两步比较短路线。保留原路线作兜底，不把尚未发动的招式写进预警或寻路障碍。
/datum/z121_ai_fight/proc/safer_entry_route(turf/first, turf/second, datum/intent/intent)
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	if(!first || !enemy_has_controls() || get_dist(origin, target) > intent.reach + 2)
		return
	var/list/impacts = possible_weapon_impacts()
	var/best_cost = step_exposure(origin, first, impacts)
	if(second)
		best_cost += step_exposure(first, second, impacts) + 8
	if(best_cost <= (second ? 8 : 0))
		return
	var/allowed_penalty = range_penalty(intent, get_dist(second || first, target))
	var/list/visible = turn_view()
	var/list/best
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(step == last_footwork_origin || !safe_footwork_step(origin, step) || !chase_tile_visible(step, visible))
			continue
		if(get_dist(step, target) > get_dist(origin, target))
			continue
		var/cost = step_exposure(origin, step, impacts)
		if(cost >= best_cost)
			continue
		if(range_penalty(intent, get_dist(step, target)) <= allowed_penalty && attack_lane_clear(step, target, intent))
			best_cost = cost
			best = list(step)
			continue
		if(cost + 8 >= best_cost)
			continue
		for(var/next_dir in GLOB.cardinals)
			var/turf/end = get_step(step, next_dir)
			if(end == origin || !safe_footwork_step(step, end) || !chase_tile_visible(end, visible))
				continue
			if(range_penalty(intent, get_dist(end, target)) > allowed_penalty || !attack_lane_clear(end, target, intent))
				continue
			var/route_cost = cost + 8 + step_exposure(step, end, impacts)
			if(route_cost < best_cost)
				best_cost = route_cost
				best = list(step, end)
	return best

// 短跑只走直线。存在更安全的切入方向时，交给同一套步行选路。
/datum/z121_ai_fight/proc/prefer_another_approach(turf/first_step, datum/intent/intent)
	var/turf/second
	if(!attack_lane_clear(first_step, enemy.loc, intent))
		second = get_step(first_step, get_dir(fighter, first_step))
		if(!second || !attack_lane_clear(second, enemy.loc, intent))
			return FALSE
	var/list/route = safer_entry_route(first_step, second, intent)
	return length(route) && route[1] != first_step

/datum/z121_ai_fight/proc/attack_positions(turf/origin, turf/target, datum/intent/intent)
	var/list/positions = list()
	var/preferred = preferred_contact_distance()
	for(var/turf/position in RANGE_TURFS(intent.reach, target))
		if(uses_pawn_vision() && !pawn_floor_seen(position))
			continue
		if(position != origin && !warned_turfs[position] && !position.density && position.can_traverse_safely(fighter) && attack_lane_clear(position, target, intent))
			var/separation = get_dist(position, target)
			positions[position] = attack_position_penalty(intent, separation) + max(0, separation - preferred)
	return positions

// 失败时只复查上次搜索遇到的阻挡边及可攻击落点，不重复展开整个搜索区域。
/datum/z121_ai_fight/proc/route_still_blocked(turf/origin, turf/target, datum/intent/intent, list/positions)
	if(world.time >= repath_at || failed_origin != origin || path_goal != target || path_intent != intent || failed_reach != intent.reach)
		return FALSE
	for(var/turf/position as anything in positions)
		if(isnull(failed_positions?[position]))
			return FALSE
	var/list/visible = turn_view()
	for(var/turf/from as anything in failed_edges)
		if(!chase_tile_visible(from, visible))
			continue
		var/directions = failed_edges[from]
		for(var/direction in GLOB.cardinals)
			if(!(directions & direction))
				continue
			var/turf/next = get_step(from, direction)
			if(next && chase_tile_visible(next, visible) && from.z121_fight_path_step(fighter, next, null, plan_door = TRUE))
				return FALSE
	return TRUE

// 一次搜索全部可出手的落点，共用原生优先队列、地形移动代价及本会话的安全通行规则。
/datum/z121_ai_fight/proc/path_to_attack_position(turf/origin, turf/target, datum/intent/intent, list/positions, list/blocked)
	if(!length(positions))
		return
	var/datum/path_minheap/frontier = new()
	var/list/best_cost = list()
	var/datum/PathNode/z121_fight/start = new(origin, null, 0, 0, 0)
	frontier.Insert(start)
	best_cost[origin] = 0
	var/datum/PathNode/z121_fight/best
	var/list/vault_cost = list()
	var/can_vault
	var/best_score = INFINITY
	var/datum/intent/active = fighter.a_intent
	while(length(frontier.L))
		if(TICK_CHECK)
			stoplag()
			if(!validate() || fighter.loc != origin || enemy.loc != target || fighter.a_intent != active || !(intent in fighter.possible_a_intents) || evading || warned_turfs[origin])
				return
		var/datum/PathNode/z121_fight/node = frontier.Pop()
		if(node.f >= best_score)
			break
		var/turf/tile = node.source
		if(node.g > (node.past_rail ? vault_cost[tile] : best_cost[tile]))
			continue
		if(!isnull(positions[tile]))
			var/score = node.g + positions[tile]
			if(score < best_score)
				best = node
				best_score = score
		if(node.nodes_traversed >= 48 || node.g >= best_score)
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(tile, direction)
			if(!next || next == target || (uses_pawn_vision() && !pawn_floor_seen(next)) || (recovering_stamina && !rest_walk_edge(tile, next)))
				continue
			var/cost = node.g + max(1, tile.Heuristic_cardinal_3d(next, fighter))
			if(cost >= best_score || (!isnull(best_cost[next]) && cost >= best_cost[next]))
				continue
			var/past_rail = node.past_rail
			if(!tile.z121_fight_path_step(fighter, next, null, plan_door = TRUE))
				blocked[tile] |= direction
				// 跨栏额外计五步代价，近处有缺口就走过去。普通移动及撤离始终不认这条边。
				if(past_rail || cost + 5 >= best_score)
					continue
				var/obj/structure/fluff/railing/rail = tile.z121_rail_blocker(next, fighter)
				if(!rail?.climbable)
					continue
				if(isnull(can_vault))
					can_vault = rail_vault_ready()
				if(!can_vault || !rail_vault_clear(tile, next, rail))
					continue
				cost += 5
				past_rail = TRUE
			else if(walkable_door(next))
				// 推门占一次行动，近处已有通道时优先绕行。
				cost += 2
				if(!isnull(best_cost[next]) && cost >= best_cost[next])
					continue
			if(past_rail && !isnull(vault_cost[next]) && vault_cost[next] <= cost)
				continue
			// 到射程方框边缘的最少正交步数，允许门边、斜向等所有合法终点。
			var/remaining = max(0, abs(next.x - target.x) - intent.reach) + max(0, abs(next.y - target.y) - intent.reach)
			if(past_rail)
				vault_cost[next] = cost
			else
				best_cost[next] = cost
			var/datum/PathNode/z121_fight/child = new(next, node, cost, remaining, node.nodes_traversed + 1)
			child.past_rail = past_rail
			frontier.Insert(child)
	recheck_vault = !isnull(can_vault) && !can_vault
	if(!best)
		return
	var/list/route = list()
	while(best.prevNode)
		route += best.source
		best = best.prevNode
	return reverseRange(route)

/datum/z121_ai_fight/proc/approach(datum/intent/intent)
	if(!can_walk_for_combat() || evading || moving || fighter.pulledby || warned_turfs[fighter.loc] || world.time < special_recovery_until)
		return FALSE
	move_requested = TRUE
	if(last_stop_at == world.time || world.time < movement_ready_at())
		return FALSE
	var/datum/intent/active = fighter.a_intent
	if(!intent)
		intent = active
	observe_fire_route(fighter.loc, enemy.loc, intent)
	observe_trap_route(fighter.loc, enemy.loc, intent)
	observe_bench_route(fighter.loc, enemy.loc, intent)
	observe_structure_route(fighter.loc, enemy.loc, intent)
	if(QDELETED(src) || evading || is_searching())
		return FALSE
	if(ranged_proactive() && try_ranged_approach(get_dist(fighter, enemy), defense_reserve(0)))
		return TRUE
	if((!recovering_stamina && try_chase_step(intent)) || QDELETED(src))
		return TRUE
	if(last_stop_at == world.time)
		approach_stalled()
		return FALSE
	var/turf/goal = get_turf(enemy)
	var/turf/origin = get_turf(fighter)
	// 上次因冷却或失衡放弃翻越时，恢复后仅重算一次长绕路或无路结果。
	if(recheck_vault && (!length(path) || length(path) > 6) && rail_vault_ready())
		recheck_vault = FALSE
		path = null
		repath_at = 0
	var/turf/destination = length(path) ? path[length(path)] : null
	if(!destination || !origin.z121_fight_path_step(fighter, path[1], null, plan_door = TRUE) || (recovering_stamina && !rest_walk_edge(origin, path[1])) || warned_turfs[destination] || !attack_lane_clear(destination, goal, intent) || path_goal != goal || path_intent != intent)
		var/list/positions = attack_positions(origin, goal, intent)
		if(route_still_blocked(origin, goal, intent, positions))
			blocked_search_skips++
			return FALSE
		var/list/route
		// 目标每换一格都可立即跟进。先看安全相邻格，再复用仍通向攻击位置的路径前段。
		for(var/direction in GLOB.cardinals)
			var/turf/step = get_step(origin, direction)
			if(step && !isnull(positions[step]) && !positions[step] && safe_footwork_step(origin, step))
				route = list(step)
				break
		if(!route && destination && can_step(path[1]))
			var/turf/previous = origin
			for(var/index in 1 to length(path))
				var/turf/step = path[index]
				if(step == goal || (recovering_stamina && !rest_walk_edge(previous, step)) || !previous.z121_fight_path_step(fighter, step, null))
					break
				previous = step
				if(!isnull(positions[step]) && !positions[step])
					route = path.Copy(1, index + 1)
					break
		var/route_wave_at = last_wave_repath_at
		var/route_fire_revision = fire_revision
		var/route_trap_revision = trap_revision
		var/list/blocked = list()
		if(!route)
			if(last_path_start == origin && last_path_target == goal && last_path_revision == vision_revision)
				repeated_searches++
			path_searches++
			last_path_start = origin
			last_path_target = goal
			last_path_revision = vision_revision
			route = path_to_attack_position(origin, goal, intent, positions, blocked)
			clear_turn_cache()
		// 寻路可能让出执行权。接管、位移或波次结算后不再写回旧路线及其等待时间。
		if(!validate() || fighter.loc != origin || enemy.loc != goal || fighter.a_intent != active || !(intent in fighter.possible_a_intents) || warned_turfs[origin] || evading || route_wave_at != last_wave_repath_at || route_fire_revision != fire_revision || route_trap_revision != trap_revision)
			return FALSE
		path = route
		path_goal = goal
		path_intent = intent
		failed_positions = null
		failed_edges = null
		repath_at = 0
		if(!length(route))
			failed_origin = origin
			failed_reach = intent.reach
			failed_positions = positions
			failed_edges = blocked
			failed_routes++
			fire_route_stalled()
			trap_route_stalled()
			if(route_obstacle && !obstacle_waiting)
				obstacle_waiting = TRUE
				structure_waits++
				dummy_record?.event("建筑阻路等待", route_obstacle.label)
			if(bench_origin && !bench_waiting)
				bench_waiting = TRUE
				recap_bench_waits++
				dummy_record?.event("长凳阻路", "暂无安全绕行路线")
			approach_stalled()
			return FALSE
		// 走到栏边时重新搜路，只有当前最优路线仍以翻越开头才实际起跳。
		if(steps_into_swing(origin, route[1]))
			path = null
			return FALSE
		if(origin.z121_rail_blocker(route[1], fighter))
			if(defer_rest_entry(origin, route[1]))
				return FALSE
			return try_rail_vault(route[1])
	if(length(path) && length(path) <= 2)
		// 路径缓存期间敌人可能转身或换武器；每一步都重看前方，不复用旧威胁图。
		var/list/alternative = safer_entry_route(path[1], length(path) == 2 ? path[2] : null, intent)
		if(alternative)
			path = alternative
	// 异步寻路或换用安全入口后预算可能已经变化。在推门前复查，保留可复用的路径。
	if(length(path) && defer_rest_entry(origin, path[1]))
		return FALSE
	if(length(path) && handle_route_door(origin, path[1]))
		return TRUE
	if(length(path) && can_step(path[1]) && move_one(path[1]))
		path?.Cut(1, 2)
		resume_approach()
		blocked_since = null
		return TRUE
	path = null
	if(!QDELETED(src) && last_stop_at == world.time)
		approach_stalled()
	return FALSE
