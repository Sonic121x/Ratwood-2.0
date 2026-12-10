/client/var/datum/z121_ai_fight/z121_fight

// 在方向键进入原生移动循环之前交还控制，撞墙或尚在移动冷却中也能接回。
/mob/living/carbon/human/key_down(_key, client/user)
	if(user?.z121_fight && user.movement_keys[_key])
		user.z121_fight.finish("已接回手动移动。")
	return ..()

/datum/z121_ai_fight
	var/defense = INTENT_PARRY
	var/client/player
	var/mob/living/carbon/human/fighter
	var/mob/living/enemy
	var/counter_ready = FALSE
	var/guard_until
	var/fleeing = FALSE
	var/move_intent_before_retreat
	var/busy = FALSE
	var/releasing = FALSE
	var/datum/intent/pressed_intent
	var/list/path
	var/turf/path_goal
	var/repath_at = 0
	var/blocked_since
	var/opened_cmode = FALSE
	var/original_defense
	var/original_hand
	var/original_offhand_active
	var/list/original_items
	var/hands_changed = FALSE
	var/list/original_indices
	var/list/original_unarmed_indices

/datum/z121_ai_fight/New(client/controller, mob/living/carbon/human/pawn, mob/living/opponent)
	..()
	player = controller
	fighter = pawn
	enemy = opponent
	player.z121_fight = src
	original_zone = fighter.zone_selected
	original_aimheight = fighter.aimheight
	original_defense = fighter.d_intent
	original_hand = fighter.active_hand_index
	original_offhand_active = fighter.oactive
	original_items = fighter.held_items.Copy()
	original_indices = list(fighter.l_index, fighter.r_index)
	original_unarmed_indices = list(fighter.l_ua_index, fighter.r_ua_index)
	RegisterSignal(fighter, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING, COMSIG_MOB_DEATH), PROC_REF(body_lost))
	RegisterSignal(enemy, list(COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOVABLE_Z_CHANGED), PROC_REF(enemy_lost))
	RegisterSignal(fighter, COMSIG_MOB_ITEM_ATTACK_POST_SWINGDELAY, PROC_REF(check_swing_target))
	if(!validate())
		return
	if(!badly_hurt() && !prepare_hands())
		finish("手中没有可用的近战攻击。")
		return
	if(!validate())
		return
	if(!fighter.cmode)
		opened_cmode = TRUE
		fighter.toggle_cmode()
		if(QDELETED(src))
			return
	if(!fighter.cmode)
		finish("当前身体无法进入战斗模式。")
		return
	RegisterSignal(fighter, list(COMSIG_LIVING_HEALTH_UPDATE, COMSIG_LIVING_BLOOD_VOLUME_CHANGED), PROC_REF(check_retreat))
	fighter.def_intent_change(defense)
	START_PROCESSING(SSfastprocess, src)
	to_chat(player, span_notice("近战 AI 已锁定[enemy]。移动、点击地图进行战斗或再次使用「AI代打」可接回身体。"))
	log_admin("[key_name(player)] 使用近战 AI 代打，目标为 [key_name(enemy)]。")
	check_retreat()

/datum/z121_ai_fight/proc/body_lost()
	SIGNAL_HANDLER
	finish("原身体已失效。")

/datum/z121_ai_fight/proc/enemy_lost()
	SIGNAL_HANDLER
	finish("目标已离场或死亡。")

/datum/z121_ai_fight/proc/manual_click(atom/object, control, list/buttons)
	if(!object || control != SKIN_MAPWINDOW_MAP)
		return
	if(!istype(object, /atom/movable/screen/click_catcher) && (istype(object, /atom/movable/screen) || (object in player.screen)))
		return
	if(player.rts_changed_button(buttons) in list(LEFT_CLICK, RIGHT_CLICK, MIDDLE_CLICK))
		finish("已接回手动操作。")

// 原生武器前摇会让出执行权。结算前再查一次，避免攻击刚刚昏迷的目标。
/datum/z121_ai_fight/proc/check_swing_target(datum/source, mob/living/victim)
	SIGNAL_HANDLER
	if(releasing && (fleeing || victim != enemy || !validate()))
		return COMPONENT_ITEM_NO_ATTACK

/datum/z121_ai_fight/proc/validate()
	if(QDELETED(src))
		return FALSE
	if(!z121_can_pilot(player, fighter) || player.z121_fight != src)
		finish("当前身体或管理员权限已失效。")
		return FALSE
	if(!z121_fight_enemy_awake(enemy))
		finish("目标已失去意识或死亡。")
		return FALSE
	if(!z121_fight_enemy_visible(fighter, enemy))
		finish(fleeing ? "敌人已离开视野，撤退结束。" : "目标已离开视野。")
		return FALSE
	if(fighter.in_throw_mode || fighter.z121_dash || fighter.channeling_spell || fighter.click_intercept || player.click_intercept)
		finish("其他操作已接管身体。")
		return FALSE
	if(!pressed_intent && (player.charging || fighter.atkswinging))
		finish("已接回当前攻击。")
		return FALSE
	if(player.intended_direction || player.next_move_dir_add)
		finish("已接回手动移动。")
		return FALSE
	return TRUE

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
	var/obj/item/offhand = fighter.get_inactive_held_item()
	var/index = intent_index(fighter.possible_a_intents, weapon, fighter.a_intent)
	if((!index || (!weapon && offhand)) && intent_index(fighter.possible_offhand_intents, offhand, fighter.o_intent))
		hands_changed = TRUE
		if(fighter.swap_hand())
			if(QDELETED(src))
				return FALSE
			weapon = fighter.get_active_held_item()
			index = intent_index(fighter.possible_a_intents, weapon, fighter.a_intent)
	if(!index)
		return FALSE
	if(fighter.a_intent != fighter.possible_a_intents[index] || fighter.used_intent != fighter.a_intent)
		hands_changed = TRUE
		fighter.rog_intent_change(index)
	return TRUE

/datum/z121_ai_fight/proc/restore_hands()
	if(fighter.active_hand_index != original_hand)
		// 换手在更新双手后可能触发会等待的架势惩罚，不能阻塞接回身体的输入。
		INVOKE_ASYNC(fighter, TYPE_PROC_REF(/mob, swap_hand), original_hand)
	if(fighter.active_hand_index != original_hand)
		return
	for(var/hand in 1 to min(2, length(original_items)))
		if(fighter.get_item_for_held_index(hand) != original_items[hand])
			continue
		var/index = original_indices[hand]
		if(index != (hand == 1 ? fighter.l_index : fighter.r_index))
			fighter.rog_intent_change(index, hand != original_hand)
		if(hand == 1)
			fighter.l_ua_index = original_unarmed_indices[hand]
		else
			fighter.r_ua_index = original_unarmed_indices[hand]
	var/other_hand = fighter.get_inactive_hand_index()
	if(original_offhand_active != fighter.oactive && other_hand && other_hand <= length(original_items) && fighter.get_inactive_held_item() == original_items[other_hand])
		fighter.oactive = original_offhand_active
		fighter.hud_used?.action_intent?.switch_intent(fighter.r_index, fighter.l_index, fighter.oactive)

/datum/z121_ai_fight/proc/finish(reason)
	if(QDELETED(src))
		return
	to_chat(player, span_notice("AI代打结束：[reason]"))
	qdel(src)

/datum/z121_ai_fight/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	if(player)
		if(player.z121_fight == src)
			player.z121_fight = null
	if(enemy)
		UnregisterSignal(enemy, list(COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOVABLE_Z_CHANGED))
	if(fighter)
		UnregisterSignal(fighter, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOB_ITEM_ATTACK_POST_SWINGDELAY, COMSIG_LIVING_HEALTH_UPDATE, COMSIG_LIVING_BLOOD_VOLUME_CHANGED))
		cancel_press()
		if(!QDELETED(fighter))
			restore_tactics()
			if(releasing && fighter.is_swinging())
				fighter.swing_state = FALSE
			if(hands_changed || fighter.active_hand_index != original_hand)
				restore_hands()
			if(fighter.d_intent == defense)
				fighter.def_intent_change(original_defense)
			if(move_intent_before_retreat && move_intent_before_retreat != MOVE_INTENT_RUN && fighter.m_intent != move_intent_before_retreat && !fighter.buckled)
				INVOKE_ASYNC(fighter, TYPE_PROC_REF(/mob, toggle_rogmove_intent), move_intent_before_retreat, TRUE)
			if(opened_cmode && fighter.cmode)
				// 原生切换先退出战斗模式，然后可能等待区域音乐淡入。
				INVOKE_ASYNC(fighter, TYPE_VERB_REF(/mob, toggle_cmode))
	original_items = null
	path = null
	warned_turfs = null
	enemy = null
	fighter = null
	player = null
	return ..()

/datum/z121_ai_fight/process()
	if(!validate())
		return PROCESS_KILL
	if(!fighter.cmode)
		finish("已退出战斗模式。")
		return PROCESS_KILL
	refresh_warnings()
	check_retreat()
	if(fleeing && defense != INTENT_DODGE)
		defense = INTENT_DODGE
		restore_tactics()
		fighter.def_intent_change(defense)
	if(fleeing || warned_turfs[fighter.loc])
		path = null
		if(releasing && fighter.is_swinging())
			fighter.swing_state = FALSE
		cancel_press()
		if(!evading && !moving && world.time >= player.move_delay)
			evading = TRUE
			INVOKE_ASYNC(src, PROC_REF(withdraw))
		return
	if(!busy && !evading)
		busy = TRUE
		INVOKE_ASYNC(src, PROC_REF(take_turn))

/datum/z121_ai_fight/proc/take_turn()
	if(!QDELETED(src))
		world.PushUsr(fighter, CALLBACK(src, PROC_REF(combat_step)))
	busy = FALSE

/datum/z121_ai_fight/proc/hand_ready()
	return fighter.next_move <= world.time && (fighter.active_hand_index == 1 ? fighter.next_lmove : fighter.next_rmove) <= world.time && fighter.next_click < world.time && !fighter.is_swinging()

/datum/z121_ai_fight/proc/combat_step()
	if(fleeing)
		return
	if(fighter.incapacitated() || fighter.restrained() || fighter.notransform)
		cancel_press()
		return
	if(world.time < special_recovery_until)
		return
	if(!melee_intent(fighter.a_intent, fighter.get_active_held_item()))
		cancel_press()
		if(!prepare_hands())
			if(!fleeing)
				finish("当前双手无法发起近战。")
			return
		if(!validate() || fleeing || evading || warned_turfs[fighter.loc])
			return
	fighter.face_atom(enemy)
	var/in_reach = fighter.CanReach(enemy, fighter.get_active_held_item()) && get_dist(fighter, enemy) <= fighter.a_intent.reach
	if(pressed_intent && (!in_reach || pressed_intent != fighter.a_intent || fighter.atkswinging != LEFT_CLICK))
		cancel_press()
	if(!in_reach || !fighter.Adjacent(enemy))
		counter_ready = FALSE
		guard_until = null
		cancel_press()
		approach()
		return
	blocked_since = null
	path = null
	if(!hand_ready())
		return
	// 贴身时主动出手。看见起手则短暂留出招架时间，防止对方一直蓄力拖住 AI。
	if(enemy.atkswinging || enemy.is_swinging())
		if(isnull(guard_until))
			guard_until = world.time + 1 SECONDS
		if(!counter_ready && !pressed_intent && world.time < guard_until)
			return
	else
		guard_until = null
	if(!counter_ready && !pressed_intent && try_weapon_special())
		return
	if(validate() && !fleeing && !evading && !warned_turfs[fighter.loc] && fighter.Adjacent(enemy))
		attack()

/datum/z121_ai_fight/proc/attack()
	if(!pressed_intent)
		aim_at_weak_armor()
		prepare_melee_technique()
		if(QDELETED(src) || fleeing)
			return
		pressed_intent = fighter.a_intent
		player.handle_left_click(enemy, get_turf(enemy), SKIN_MAPWINDOW_MAP, "left=1", list(LEFT_CLICK = TRUE))
		if(QDELETED(src) || fleeing || !pressed_intent)
			return
	if(fighter.atkswinging != LEFT_CLICK || fighter.used_intent != pressed_intent)
		cancel_press()
		return
	if(pressed_intent.get_chargetime())
		if(!player.charging)
			cancel_press()
			return
		if(player.chargedprog < 100)
			return
	counter_ready = FALSE
	releasing = TRUE
	fighter.ClickOn(enemy, "left=1")
	if(QDELETED(src))
		return
	releasing = FALSE
	cancel_press()

/datum/z121_ai_fight/proc/cancel_press()
	if(!pressed_intent)
		return
	pressed_intent = null
	if(!QDELETED(fighter) && fighter.client == player)
		fighter.stop_attack()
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

/datum/z121_ai_fight/proc/move_one(turf/destination)
	if(moving || !(fighter.mobility_flags & MOBILITY_MOVE) || player.movement_blocked || player.movement_locked || fighter.force_moving || fighter.throwing || fighter.incorporeal_move || fighter.shifting || fighter.notransform)
		return FALSE
	var/turf/origin = get_turf(fighter)
	if(fleeing && isnull(move_intent_before_retreat))
		move_intent_before_retreat = fighter.m_intent
		if(fighter.m_intent != MOVE_INTENT_RUN)
			fighter.face_atom(destination)
			fighter.toggle_rogmove_intent(MOVE_INTENT_RUN, TRUE)
	moving = TRUE
	player.Move(destination, get_dir(origin, destination))
	moving = FALSE
	if(QDELETED(src))
		return FALSE
	if(!fleeing)
		fighter.face_atom(enemy)
	return fighter.loc != origin

/datum/z121_ai_fight/proc/approach()
	if(!isnull(blocked_since) && world.time >= blocked_since + 3 SECONDS)
		finish("已连续三秒无法接近目标。")
		return
	if(world.time < player.move_delay)
		return
	var/turf/goal = get_turf(enemy)
	var/turf/origin = get_turf(fighter)
	if(!length(path) || path_goal != goal || !can_step(path[1]))
		if(world.time < repath_at)
			return
		repath_at = world.time + 4
		path_goal = goal
		var/list/route = get_path_to(fighter, goal, TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), 48, mintargetdist = 1, adjacent = TYPE_PROC_REF(/turf, z121_fight_path_step), allow_multiz = FALSE)
		// 寻路可能让出执行权；旧路线不能在接回身体或敌人移动后继续执行。
		if(!validate() || fleeing || fighter.loc != origin || enemy.loc != goal || warned_turfs[origin] || evading)
			return
		path = route
		if(length(path) && path[1] == origin)
			path.Cut(1, 2)
	if(length(path) && can_step(path[1]) && move_one(path[1]))
		path?.Cut(1, 2)
		blocked_since = null
		return
	path = null
	if(isnull(blocked_since))
		blocked_since = world.time
