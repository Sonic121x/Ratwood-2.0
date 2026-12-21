// 作战难度只调节代打行为。模板、属性、装备和技能始终按玩家配置结算。
/proc/z121_dummy_difficulties()
	var/static/list/levels = list(
		"beginner" = list(
			"name" = "入门", "title" = "基础陪练", "interval" = 3, "decision" = 0.6,
			"description" = "练习攻击距离、招架和反击。看到「反击机会！」后，人偶有 1.2 秒不会出手、招架或闪避。",
			"tactics" = "优先攻击躯干，只用单击，不会诱招。护甲和盾牌仍会生效。",
		),
		"normal" = list(
			"name" = "普通", "title" = "日常训练", "interval" = 2, "decision" = 0.4,
			"description" = "练习常规近战。人偶会正常招架、闪避，并调整距离。",
			"tactics" = "轮换攻击躯干和四肢，只用单击，不主动架反或施放战技。连续 3 轮命中同侧肢体或头部后，人偶会尝试诱招。",
		),
		"advanced" = list(
			"name" = "进阶", "title" = "实战切磋", "interval" = 1.5, "decision" = 0.2,
			"description" = "人偶会寻找护甲弱点，抓住你力竭或防守失误的机会追击。",
			"tactics" = "可架反、盾护、连击和使用战技，不会抢攻、佯攻或踢击破架。连续 2 轮命中同侧肢体或头部后，人偶会尝试诱招。",
		),
		"master" = list(
			"name" = "大师", "title" = "全力以赴", "interval" = 0, "decision" = 0,
			"description" = "人偶会分析你的装备与战斗习惯，抓住每一次破绽。请做好充分准备。",
			"tactics" = "完整 AI 代打，可抢攻、打断、佯攻和踢击破架。连续 2 轮命中同侧肢体或头部后，人偶会尝试诱招。",
		),
	)
	return levels

// 每场单独保存计时，不能在换手、短暂失去视野或换战术后重置。
/datum/z121_dummy_difficulty
	var/label
	var/attack_interval
	var/decision_interval
	var/next_decision_at = 0
	var/next_attack_at = 0
	var/open_until = 0
	var/basic = FALSE
	var/beginner = FALSE
	var/strike_started = FALSE
	var/strike_count = 0

/datum/z121_dummy_difficulty/New(id)
	..()
	var/list/levels = z121_dummy_difficulties()
	var/list/level = levels[id]
	label = level["name"]
	attack_interval = level["interval"] * (1 SECONDS)
	decision_interval = level["decision"] * (1 SECONDS)
	beginner = id == "beginner"
	basic = beginner || id == "normal"

/datum/z121_dummy_difficulty/proc/attack_ready()
	return world.time >= next_attack_at && world.time >= open_until

// 一次 ClickOn 可能先被架反、盾护拦下，或由原生双持追加一次命中。只登记首个有效出手。
/datum/z121_dummy_difficulty/proc/note_strike(started_at)
	if(strike_started)
		return
	strike_started = TRUE
	strike_count++
	next_attack_at = started_at + attack_interval

/datum/z121_dummy_difficulty/proc/finish_strike(mob/living/opponent, mob/living/challenger)
	if(!strike_started)
		return
	strike_started = FALSE
	if(!beginner || !z121_fight_enemy_awake(opponent))
		return
	var/awake = z121_fight_enemy_awake(challenger)
	if(!awake && !opponent.z121_combat_ai?.targeting_disabled())
		return
	// 入门档的反击机会从结算开始。挑战者在此期间醒来也能利用剩余时间。
	open_until = world.time + 1.2 SECONDS
	if(awake)
		opponent.balloon_alert(challenger, "反击机会！")

/datum/z121_practice_round/combat_dummy
	var/datum/z121_dummy_difficulty/difficulty

/datum/z121_practice_round/combat_dummy/proc/allow_reply(mob/living/attacker)
	return !ending && attacker == target && world.time < difficulty?.open_until

// 保留原生双持计数和左右换手，只抑制低档的第三次自动追加。
/mob/living/carbon/human/species/z121_practice/combat_dummy/fire_dualwield_paired(atom/A, params)
	if(training?.difficulty?.basic)
		return
	return ..()

/datum/z121_ai_fight
	// 大师、管理员代打及点化 NPC 均为空，使用完整决策。
	var/datum/z121_dummy_difficulty/dummy_level

// 真实厮杀的基础档只比较当前手的普通攻击和已尝试过的组合，不读取护甲或对手伤量。
/datum/z121_ai_fight/proc/dummy_finisher_aim(obj/item/weapon, datum/intent/option, distance, list/choice)
	var/static/list/priorities = list(
		BODY_ZONE_PRECISE_NECK = 4, BODY_ZONE_PRECISE_SKULL = 3.5, BODY_ZONE_HEAD = 2, BODY_ZONE_CHEST = 1.5,
		BODY_ZONE_L_ARM = 1, BODY_ZONE_R_ARM = 1, BODY_ZONE_L_LEG = 1, BODY_ZONE_R_LEG = 1,
	)
	var/gap = max(0, distance - option.reach)
	if(choice["intent"] && gap > choice["gap"])
		return
	var/mode = (/datum/rmb_intent/feint in fighter.possible_rmb_intents) ? /datum/rmb_intent/feint : fighter.rmb_intent?.type
	var/blunt = option.blade_class == BCLASS_BLUNT || option.blade_class == BCLASS_SMASH || option.blade_class == BCLASS_PUNCH
	var/dull = weapon?.sharpness && weapon.max_blade_int && weapon.blade_int <= weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD && !(option.item_d_type in ARMOR_DR_TYPES)
	var/range_factor = range_penalty(option, distance) ? 0.5 : 1
	for(var/zone in priorities)
		if(zone == BODY_ZONE_PRECISE_SKULL && !blunt)
			continue
		var/obj/item/bodypart/part = enemy.get_bodypart(zone)
		if(!part || (zone != part.body_zone && !(zone in part.subtargets)) || !posture_allows_zone(zone, weapon))
			continue
		if(zone == BODY_ZONE_PRECISE_NECK)
			if(!weapon || dull || ispath(mode, /datum/rmb_intent/weak))
				continue
			if(!species_can_cut(weapon, option.blade_class, strike_power(option, mode) * range_factor))
				continue
		if(world.time < rejection_until && action_rejected(weapon, option.type, rejected_mode, zone))
			continue
		var/weight = finisher_penalty(weapon, option.type, zone)
		if(!weight)
			continue
		var/score = (blunt && zone == BODY_ZONE_HEAD ? 3 : priorities[zone]) * weight * range_factor
		if(dull)
			score *= 0.25
		if(choice["intent"] && gap == choice["gap"] && score <= choice["score"])
			continue
		choice["intent"] = option
		choice["gap"] = gap
		choice["zone"] = zone
		choice["score"] = score

// 普通档每次实际出手后交替瞄准躯干及四肢。不能打到的部位按顺序跳过，不读护甲评分。
/datum/z121_ai_fight/proc/dummy_aim(obj/item/weapon)
	// 按下和松开都用此刻的意图复核，醒来或换招后不沿用之前的终结瞄点。
	if(targeting_disabled())
		var/datum/intent/option = fighter.a_intent
		if(weapon != fighter.get_active_held_item() || !(option in fighter.possible_a_intents) || istype(option, /datum/intent/effect) || !usable_attack_intent(option, weapon))
			return null
		var/list/choice = list()
		dummy_finisher_aim(weapon, option, get_dist(fighter, enemy), choice)
		return choice["zone"]
	var/static/list/zones = list(BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_CHEST, BODY_ZONE_R_ARM, BODY_ZONE_CHEST, BODY_ZONE_L_LEG, BODY_ZONE_CHEST, BODY_ZONE_R_LEG)
	var/start = dummy_level.beginner ? 0 : dummy_level.strike_count
	for(var/i = 0; i < length(zones); i++)
		var/zone = zones[1 + ((start + i) % length(zones))]
		if(enemy.get_bodypart(zone) && posture_allows_zone(zone, weapon))
			if(rejected_zone && world.time < rejection_until && action_rejected(weapon, fighter.a_intent?.type, rejected_mode, zone))
				continue
			return zone

// 用普通近战招式练习，不根据敌人破绽选择控制技、切换副手抢攻或强行出招。
/datum/z121_ai_fight/proc/dummy_basic_intent(distance, immediate)
	var/obj/item/weapon = fighter.get_active_held_item()
	var/datum/intent/best
	var/list/choice = targeting_disabled() ? list() : null
	for(var/datum/intent/option as anything in fighter.possible_a_intents)
		if(!usable_attack_intent(option, weapon) || istype(option, /datum/intent/effect))
			continue
		if(!rejected_zone && world.time < rejection_until && action_rejected(weapon, option.type, rejected_mode, null))
			continue
		if(immediate && attack_windup(option))
			continue
		if(choice)
			dummy_finisher_aim(weapon, option, distance, choice)
			continue
		if(!best || (best.reach < distance && option.reach > best.reach))
			best = option
		if(option.reach >= distance)
			return option
	return choice ? choice["intent"] : best

/datum/z121_ai_fight/proc/dummy_basic_step(stationary = FALSE, ground_reply = FALSE, blade_reply = FALSE)
	if(world.time < dummy_level.open_until)
		if(pending_counter())
			interrupt_counter_setup("难度间隔")
		return FALSE
	var/distance = get_dist(fighter, enemy)
	var/reserve = defense_reserve(0)
	var/disabled = targeting_disabled()
	if(!stationary && !dummy_level.beginner)
		var/datum/intent/incoming = enemy_attack_pending() ? enemy.used_intent : null
		if(enemy.is_swinging() && observed_victim?.resolve() == fighter)
			incoming = observed_intent?.resolve() || incoming
		update_defense(incoming, reserve)
	if(!stationary && !pressed_intent)
		var/opening = opening_time_left()
		if(restore_combat_loadout(opening))
			return TRUE
	if(recovering_from_clash())
		cancel_press()
		if(!disabled && !stationary && !dummy_level.beginner && distance < 2)
			make_space(2)
		return FALSE
	if(should_conserve_stamina(reserve))
		cancel_press()
		return !stationary && recover_in_motion(distance, reserve, enemy_attack_pending())
	if(!disabled && !stationary && try_predictive_bait(reserve))
		return TRUE
	if(!disabled && !stationary && retry_stalled_exchange(distance, reserve))
		return TRUE
	var/obj/item/weapon = fighter.get_active_held_item()
	var/datum/intent/intent = pressed_intent
	if(!intent && progress_event && !stationary)
		var/datum/intent/quick = dummy_basic_intent(distance, TRUE)
		if(quick && quick.reach >= distance)
			intent = quick
	if(!intent)
		intent = dummy_basic_intent(distance, stationary)
	if(!intent || !usable_attack_intent(intent, weapon) || (pressed_intent && pressed_intent != fighter.a_intent))
		cancel_press()
		return FALSE
	if(!pressed_intent && (intent != fighter.a_intent || intent != fighter.used_intent))
		if(!apply_attack_intent(list("intent" = intent, "index" = fighter.possible_a_intents.Find(intent))))
			reject_attack("意图失效", list("intent" = intent))
			return FALSE
	if(!validate() || evading || unsafe_for_reply(blade_reply))
		return FALSE
	if(distance > intent.reach || (distance && !attack_lane_clear(fighter.loc, enemy.loc, intent)) || !fighter.CanReach(enemy, weapon))
		cancel_press()
		if(!stationary)
			approach(intent)
		return FALSE
	blocked_since = null
	path = null
	var/allowed = dummy_level.attack_ready()
	if(!allowed || !hand_ready() || world.time < special_recovery_until)
		if(pending_counter())
			interrupt_counter_setup(allowed ? "冷却未结束" : "难度间隔")
		if(!stationary && try_press_contact(distance))
			return TRUE
		if(!disabled && !stationary && !dummy_level.beginner && !pressed_intent && distance < weapon_spacing(intent) && range_penalty(intent, distance))
			make_space(weapon_spacing(intent))
		return FALSE
	// 普通左击只借用基础姿态，不发动右键佯攻或架反。
	var/mode = (/datum/rmb_intent/feint in fighter.possible_rmb_intents) ? /datum/rmb_intent/feint : null
	if(!can_afford_attack(mode))
		cancel_press()
		return FALSE
	fighter.face_atom(enemy)
	attack(mode = mode, ground_reply = ground_reply, blade_reply = blade_reply)
	return TRUE
