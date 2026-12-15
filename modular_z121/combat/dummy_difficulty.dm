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
	if(!beginner || challenger.z121_dummy_safety?.halted || !z121_fight_enemy_awake(opponent))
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

// 普通档每次实际出手后交替瞄准躯干及四肢。不能打到的部位按顺序跳过，不读护甲评分。
/datum/z121_ai_fight/proc/dummy_aim(obj/item/weapon)
	var/static/list/zones = list(BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_CHEST, BODY_ZONE_R_ARM, BODY_ZONE_CHEST, BODY_ZONE_L_LEG, BODY_ZONE_CHEST, BODY_ZONE_R_LEG)
	var/start = dummy_level.beginner ? 0 : dummy_level.strike_count
	var/avoid = primary_foe?.stalled_hits >= 3 && targeting_disabled() ? primary_foe.last_stalled_zone : null
	var/fallback
	for(var/i = 0; i < length(zones); i++)
		var/zone = zones[1 + ((start + i) % length(zones))]
		if(enemy.get_bodypart(zone) && posture_allows_zone(zone, weapon))
			if(rejected_zone && world.time < rejection_until && action_rejected(weapon, fighter.a_intent?.type, rejected_mode, zone))
				continue
			if(zone != avoid)
				return zone
			fallback = zone
	return fallback

// 用普通近战招式练习，不根据敌人破绽选择控制技、切换副手抢攻或强行出招。
/datum/z121_ai_fight/proc/dummy_basic_intent(distance, immediate)
	var/obj/item/weapon = fighter.get_active_held_item()
	var/datum/intent/best
	var/avoid = primary_foe?.stalled_hits >= 3 && targeting_disabled() ? primary_foe.last_stalled_intent : null
	for(var/datum/intent/option as anything in fighter.possible_a_intents)
		if(!usable_attack_intent(option, weapon) || istype(option, /datum/intent/effect))
			continue
		if(!rejected_zone && world.time < rejection_until && action_rejected(weapon, option.type, rejected_mode, null))
			continue
		if(immediate && attack_windup(option))
			continue
		if(!best || (best.reach < distance && option.reach > best.reach))
			best = option
		if(option.reach >= distance && option.type != avoid)
			return option
	return best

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
		if(try_recover_weapon(opening, first_only = TRUE) || try_recover_weapon(opening))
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
