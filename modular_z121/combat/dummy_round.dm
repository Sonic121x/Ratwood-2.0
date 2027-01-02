/mob/living/carbon/human/species/z121_practice/combat_dummy
	var/datum/z121_practice_round/combat_dummy/training
	var/deactivated = FALSE

// 原生出血仅在存在 mind 时计算体质和特性。镜像没有玩家身份，按同一优先级补算一次。
/mob/living/carbon/human/species/z121_practice/combat_dummy/bleed(amt)
	if(amt > 0 && !mind && training?.round_mirror)
		var/conbonus = STACON == 10 ? 1 : min(STACON, CONSTITUTION_BLEEDRATE_CAP) - 10
		amt *= 1 - conbonus * CONSTITUTION_BLEEDRATE_MOD
		if(HAS_TRAIT(src, TRAIT_BLOOD_RESISTANCE))
			amt *= BLOOD_RESISTANCE_EFFECTIVE_BLEEDRATE
		else if(HAS_TRAIT(src, TRAIT_CRITICAL_RESISTANCE))
			amt *= CRIT_RESISTANCE_EFFECTIVE_BLEEDRATE
		if(HAS_TRAIT(src, TRAIT_CRITICAL_WEAKNESS))
			amt *= 2
	else if(amt > 0 && !mind && training?.legendary && HAS_TRAIT(src, TRAIT_BLOOD_RESISTANCE))
		amt *= BLOOD_RESISTANCE_EFFECTIVE_BLEEDRATE
	return ..(amt)

// 原生拳击和武器前摇会让出执行权，恢复时均会复核攻击者是否还能行动。
/mob/living/carbon/human/species/z121_practice/combat_dummy/incapacitated(ignore_restraints = FALSE, ignore_grab = TRUE, check_immobilized = FALSE, ignore_stasis = FALSE)
	return deactivated || ..()

/mob/living/carbon/human/species/z121_practice/combat_dummy/can_be_pulled(user, grab_state, force)
	if(deactivated || training?.countdown)
		return FALSE
	return ..()

// 人偶击毁后由场次回收，不能触发普通人形的死亡、变尸或碎尸掉落。
/mob/living/carbon/human/species/z121_practice/combat_dummy/death(gibbed, nocutscene = FALSE)
	if(!training || client || key || mind?.key)
		return ..()
	training.finish("胜利，人偶已失去战斗能力。")

/mob/living/carbon/human/species/z121_practice/combat_dummy/gib(no_brain, no_organs, no_bodyparts, safe_gib = FALSE)
	if(!training || client || key || mind?.key)
		return ..()
	death(TRUE, TRUE)

/datum/z121_practice_round/combat_dummy
	pawn_type = /mob/living/carbon/human/species/z121_practice/combat_dummy
	no_position_message = "战斗人偶附近缺少安全空地，请检查周围的障碍、陷阱和火源后重试。"
	trap_message = "对练已取消。战斗人偶所在位置出现了危险陷阱或燃烧的火源。"
	var/obj/structure/z121_combat_dummy/station
	var/datum/z121_dummy_settings/settings
	var/opened_challenge_mode = FALSE
	var/datum/mind/opening_mind
	var/datum/z121_practice_config/combat_dummy/mirror/round_mirror
	var/list/synced_slots
	var/lethal
	var/legendary
	var/opponent_name
	var/list/parts
	var/original_anchored
	var/original_mouse_opacity
	var/added_godmode
	var/datum/z121_dummy_safety/safety
	var/list/player_recovery
	var/list/limb_stress_report
	var/obj/item/training_shoes
	var/shoe_type
	var/shoe_loss_logged = FALSE
	var/wrestling_violation
	var/datum/mind/offender_mind
	var/penalty_pending = FALSE

// 仅由通过原生动作前置检查的抓技调用。锁定本场双方，不把普通抓取或旁人攻击算给挑战者。
/proc/z121_dummy_wrestling(mob/living/user, atom/victim, action)
	if(!istype(victim, /mob/living/carbon/human/species/z121_practice/combat_dummy))
		return FALSE
	var/mob/living/carbon/human/species/z121_practice/combat_dummy/body = victim
	var/datum/z121_practice_round/combat_dummy/duel = body.training
	if(QDELETED(duel) || duel.pawn != body || duel.target != user || QDELETED(user) || body.client || body.key || body.mind?.key)
		return FALSE
	if(duel.wrestling_violation)
		return TRUE
	if(!duel.announced || duel.countdown || body.deactivated || QDELETED(duel.fight) || !duel.challenger_ready(FALSE))
		return FALSE
	duel.wrestling_violation = action
	duel.offender_mind = user.mind
	duel.penalty_pending = TRUE
	duel.fight.dummy_record?.event("违规中止", action)
	duel.finish("违规中止，挑战者使用了[action]。")
	return TRUE

/atom/movable/proc/z121_throw_from_grab(atom/destination, distance, speed, mob/living/user, force)
	return safe_throw_at(destination, distance, speed, user, null, null, null, force)

// safe_throw_at 可因抗力、信号或动量取消。仅在抓人投掷的同步调用中监听实投，
// 此时原生已完成所有检查，尚未执行首步，先暂停以免人偶撞伤旁人。
/mob/living/carbon/human/species/z121_practice/combat_dummy/z121_throw_from_grab(atom/destination, distance, speed, mob/living/user, force)
	RegisterSignal(src, COMSIG_MOVABLE_POST_THROW, PROC_REF(confirm_grab_throw))
	. = ..()
	UnregisterSignal(src, COMSIG_MOVABLE_POST_THROW)
	if(training?.wrestling_violation && throwing?.paused)
		QDEL_NULL(throwing)

/mob/living/carbon/human/species/z121_practice/combat_dummy/proc/confirm_grab_throw(atom/movable/source, datum/thrownthing/flight)
	SIGNAL_HANDLER
	if(z121_dummy_wrestling(flight.get_thrower(), src, "抓取投掷"))
		flight.paused = TRUE

// 只限制正式开战的挑战者。保留至原生攻击结算完、人偶回收，避免最后一击在 finish 后才发放经验。
/mob/living/carbon/human/proc/z121_dummy_blocks_experience(skill, amount)
	if(amount <= 0 || !(ispath(skill, /datum/skill/combat) || skill == /datum/skill/misc/athletics))
		return FALSE
	var/datum/z121_practice_round/combat_dummy/duel = client?.z121_dummy_settings?.current
	return duel?.target == src && duel.announced && !duel.countdown

/datum/z121_practice_config/combat_dummy/prepare_item(obj/item/item, key, datum/z121_practice_round/combat_dummy/duel)
	if(key == "[SLOT_SHOES]")
		duel.training_shoes = item
	return ..()

// 只认实际发给本场人偶的原鞋。主动留空时不补鞋，也不从他人或容器中取物。
/datum/z121_practice_round/combat_dummy/proc/check_shoes()
	if(!shoe_type)
		return TRUE
	var/obj/item/item = training_shoes
	if(!QDELETED(item) && (item in issued) && "[item.type]" == shoe_type)
		if(pawn.shoes == item && item.loc == pawn)
			return TRUE
		if(!item.obj_broken && !pawn.shoes && (item.loc == origin || (item.loc == pawn && !pawn.get_held_index_of_item(item))))
			if(pawn.equip_to_slot_if_possible(item, SLOT_SHOES, disable_warning = TRUE, bypass_equip_delay_self = TRUE) && pawn.shoes == item && item.loc == pawn)
				return TRUE
	finish("对练取消，人偶配置的鞋子已失效或无法安全穿回原鞋。请检查鞋槽和种族限制。")
	return FALSE

/datum/z121_practice_round/combat_dummy/proc/log_shoe_loss(obj/item/source)
	SIGNAL_HANDLER
	if(!announced || countdown || ending || shoe_loss_logged || QDELETED(pawn))
		return
	if(!QDELETED(source) && source.loc == pawn && pawn.shoes == source && !source.obj_broken)
		return
	shoe_loss_logged = TRUE
	log_game("[log_label]，交战中鞋槽发生变化，原鞋 [shoe_type]，当前鞋槽 [pawn.shoes?.type]，原鞋位置 [source?.loc?.type]，破损 [source?.obj_broken]，删除中 [QDELETED(source)]，剩余腿数 [pawn.get_num_legs()]。")

/datum/z121_practice_round/combat_dummy/proc/start()
	if(ending || QDELETED(src) || QDELETED(settings) || QDELETED(station) || settings.current != src || station.current != src || QDELETED(target) || target.client?.z121_dummy_settings != settings)
		finish("挑战者或人偶已失效，请重新确认。")
		return
	countdown = station.preparation_seconds
	lethal = settings.lethal
	record_challenge = (settings.difficulty in list("advanced", "master"))
	difficulty = new(settings.difficulty)
	legendary = settings.config.tier == "legendary"
	opponent_name = settings.config.opponent_label(difficulty.label)
	log_label = "[key_name(target)] 于 [AREACOORD(station)] 挑战战斗人偶（[opponent_name]，[lethal ? "真实厮杀" : "安全对练"]）"
	watch_target()
	RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(check_position))
	RegisterSignal(station, list(COMSIG_MOVABLE_MOVED, COMSIG_ITEM_BROKEN), PROC_REF(station_lost))
	opening_stage = "进入战斗模式"
	if(!target.cmode)
		opening_mind = target.mind
		opened_challenge_mode = TRUE
		target.toggle_cmode()
	if(ending || QDELETED(src))
		return
	if(!challenger_ready() || !target.cmode)
		finish("无法进入战斗模式。")
		return
	var/datum/z121_practice_config/combat_dummy/selected = settings.config
	if(istype(selected, /datum/z121_practice_config/combat_dummy/mirror))
		opening_stage = "重读角色镜像"
		if(settings.mirror_owner?.resolve() != target)
			finish("无法确认镜像来源，请重新复制。")
			return
		round_mirror = new
		var/problem = round_mirror.for_round(selected, target)
		if(problem)
			finish(problem)
			return
		selected = round_mirror
	shoe_type = selected.equipment["[SLOT_SHOES]"]
	spawn_opponent(selected)

// 仅镜像允许在创建身体时回退一次。此时尚未发放装备，也未绑定人偶的参战信号。
/datum/z121_practice_round/combat_dummy/create_opponent_body(datum/z121_practice_config/config)
	if(!round_mirror || config != round_mirror)
		return ..()
	for(var/attempt in 1 to 2)
		var/problem
		try
			problem = ..()
		catch(var/exception/error)
			log_runtime("战斗人偶创建镜像身体失败（[config.species_id]）：[error]")
			problem = "镜像身体初始化失败。"
		if(!QDELETED(pawn) && (pawn.client || pawn.key || pawn.mind?.key))
			return "镜像身体的控制权已变化。"
		if(problem)
			// 半成品只含种族初始化生成的物品，随身体一并回收，不能走散场时的外物掉落流程。
			if(!QDELETED(pawn))
				qdel(pawn)
			pawn = null
		if(ending || QDELETED(src) || !challenger_ready() || settings.mirror_owner?.resolve() != target)
			return "镜像来源或参战状态已变化。"
		if(!problem)
			if(attempt == 2)
				to_chat(target, span_notice("无法生成同族镜像，本场人偶改用人类身体。"))
			return null
		if(attempt == 2 || config.species_id == "[/datum/species/human/northern]")
			return problem
		opening_stage = "改用人类镜像身体"
		problem = round_mirror.use_human_fallback()
		if(problem)
			return problem
		shoe_type = round_mirror.equipment["[SLOT_SHOES]"]
		origin = find_position(round_mirror.opening_side_mask())
		if(!origin)
			return no_position_message

// 仅出生点必须紧邻建筑。对局期间双方在同一楼层内自由移动。
/datum/z121_practice_round/combat_dummy/proc/on_station_level(atom/point)
	return point && !QDELETED(station) && point.z == station.z

/datum/z121_practice_round/combat_dummy/can_spawn_at(turf/tile)
	return on_station_level(tile) && get_dist(station, tile) == 1 && station.Adjacent(tile)

/datum/z121_practice_round/combat_dummy/proc/challenger_ready(require_awake = TRUE)
	if(ending || QDELETED(src) || QDELETED(settings) || settings.current != src || !on_station_level(target) || station.current != src || station.obj_broken || !station.anchored)
		return FALSE
	if(QDELETED(target) || !isturf(target.loc) || target.client?.z121_dummy_settings != settings || target.client.mob != target)
		return FALSE
	// 本次伤害结算期间不发起下一击。只有开战后的真实厮杀可以继续攻击失能挑战者。
	if(safety?.finish_queued)
		return FALSE
	if(require_awake)
		if(lethal && !countdown && fight)
			if(!fight.can_engage_enemy())
				return FALSE
		else if(!z121_fight_enemy_awake(target) || (lethal && target.looks_dead()))
			return FALSE
	return (lethal || target.cmode) && !target.z121_combat_ai && !target.remote_control && !target.control_object

/datum/z121_practice_round/combat_dummy/valid(require_awake = TRUE)
	// 少数原生路径直接清槽，不经过物品移动或掉落信号。交战后只记一次，不再穿回。
	if(!countdown && shoe_type && !shoe_loss_logged && pawn && (!pawn.shoes || pawn.shoes != training_shoes))
		log_shoe_loss(training_shoes)
	return challenger_ready(require_awake) && !QDELETED(pawn) && (!require_awake || z121_fight_enemy_awake(pawn)) && !pawn.client && !pawn.key && !pawn.mind?.key && isturf(pawn.loc) && on_station_level(pawn)

// 精力上限取决于意志和运动技能，耐力上限再由精力上限计算。stamina 记录的是已消耗量。
/datum/z121_practice_round/combat_dummy/proc/refill_pawn_energy_and_stamina()
	pawn.stamina_reset()
	pawn.update_energy()
	pawn.energy = pawn.max_energy
	pawn.update_stamina()

/datum/z121_practice_round/combat_dummy/opponent_ready(datum/z121_practice_config/config)
	opening_stage = "保护训练装备"
	var/mob/living/carbon/human/species/z121_practice/combat_dummy/body = pawn
	body.training = src
	body.real_name = "战斗人偶（[opponent_name]）"
	body.name = body.real_name
	if(!check_shoes())
		return
	// 避免新身体的随机口渴在倒计时期间降低意志。
	body.set_hydration((HYDRATION_LEVEL_SMALLTHIRST + HYDRATION_LEVEL_HYDRATED) / 2)
	refill_pawn_energy_and_stamina()
	if(training_shoes)
		RegisterSignal(training_shoes, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_BROKEN, COMSIG_QDELETING), PROC_REF(log_shoe_loss))
	ADD_TRAIT(body, TRAIT_STUCKITEMS, "z121_combat_dummy")
	secure_training_items()
	RegisterSignal(body, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(limit_step))
	RegisterSignal(body, COMSIG_MOVABLE_MOVED, PROC_REF(check_position))
	RegisterSignal(body, list(COMSIG_MOB_ITEM_ATTACK, COMSIG_MOB_ITEM_ATTACK_POST_SWINGDELAY), PROC_REF(check_victim))
	RegisterSignal(body, COMSIG_HUMAN_EARLY_UNARMED_ATTACK, PROC_REF(check_unarmed))
	// 先让玩家看见人偶和装备，倒计时结束后才允许交战。
	RegisterSignal(body, list(COMSIG_MOB_ITEM_BEING_ATTACKED, COMSIG_MOB_ATTACKED_BY_HAND), PROC_REF(block_early_hit))
	original_anchored = body.anchored
	original_mouse_opacity = body.mouse_opacity
	added_godmode = !(body.status_flags & GODMODE)
	body.anchored = TRUE
	body.status_flags |= GODMODE
	body.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	opening_stage = "开战倒计时"
	announced = TRUE
	announce("战斗人偶（[opponent_name]）已在建筑旁就位，[countdown] 秒后开战！开战时请留在人偶视野内，开战后同层不限距离。[lethal ? "真实厮杀中，昏迷、入睡或濒死后仍会受到攻击，可能死亡。关闭战斗模式无法叫停，换层判弃战。" : "关闭战斗模式可立即叫停。"]")
	announce("禁止对人偶扭头、扭肢、勒颈、抓握撞击、摔投、压制、缴械或施展摔跤招式。发动即中止本场，不计胜负和评分。结算后若生命高于一半，雷罚会将其降至约一半。")
	addtimer(CALLBACK(src, PROC_REF(tick_countdown)), 1 SECONDS)

/datum/z121_practice_round/combat_dummy/proc/block_early_hit()
	SIGNAL_HANDLER
	return COMPONENT_ITEM_NO_ATTACK | COMPONENT_HAND_NO_ATTACK

/datum/z121_practice_round/combat_dummy/proc/end_preparation()
	UnregisterSignal(pawn, list(COMSIG_MOB_ITEM_BEING_ATTACKED, COMSIG_MOB_ATTACKED_BY_HAND))
	pawn.anchored = original_anchored
	pawn.mouse_opacity = original_mouse_opacity
	if(added_godmode)
		pawn.status_flags &= ~GODMODE

/datum/z121_practice_round/combat_dummy/tick_countdown()
	if(ending || QDELETED(src) || !countdown)
		return
	try
		advance_countdown()
	catch(var/exception/error)
		log_runtime("战斗人偶准备失败（[opening_stage]）：[error]")
		finish("未能完成开战准备，请重新发起挑战。")

/datum/z121_practice_round/combat_dummy/proc/advance_countdown()
	if(!valid() || target.stat != CONSCIOUS || pawn.stat != CONSCIOUS || pawn.loc != origin)
		finish("倒计时期间无法继续参战。")
		return
	if(countdown == 1)
		if(round_mirror)
			opening_stage = "开战前同步镜像"
			var/problem = sync_mirror_gear()
			if(problem)
				finish(problem)
				return
			if(ending || QDELETED(src))
				return
			if(!valid() || pawn.loc != origin || pawn.stat != CONSCIOUS || target.stat != CONSCIOUS)
				finish("镜像同步后角色状态或位置变化，已取消对练。")
				return
		opening_stage = "复核人偶装备与落点"
		if(!check_shoes())
			return
	if(!check_spawn_safety())
		return
	countdown--
	if(countdown)
		announce("战斗人偶倒计时 [countdown] 秒。")
		addtimer(CALLBACK(src, PROC_REF(tick_countdown)), 1 SECONDS)
		return
	opening_stage = "复核开战视野"
	end_preparation()
	pawn.face_atom(target)
	if(!z121_pawn_opening_sight(pawn, target))
		finish("准备结束时人偶看不见你，对练中止。")
		return
	if(!lethal)
		opening_stage = "记录开场伤势"
		if(target.z121_dummy_safety)
			finish("已有安全对练正在结算。")
			return
		safety = new
		try
			safety.capture(src)
		catch(var/exception/error)
			log_runtime("战斗人偶记录生命状态失败：[error]")
			QDEL_NULL(safety)
			finish("无法记录开场伤势，已取消对练。")
			return
	opening_stage = "交由战斗 AI 接管"
	world.PushUsr(pawn, CALLBACK(src, PROC_REF(begin_fight)))

/datum/z121_practice_round/combat_dummy/begin_fight()
	if(ending || QDELETED(src))
		return
	// 倒计时内装备和属性可能变化，在 AI 首次采样前按当前上限补满。
	refill_pawn_energy_and_stamina()
	if(!..())
		return
	if(round_mirror && !mirror_opening_report)
		finish("未能完成镜像开场增益同步，请重新复制。")
		return
	opening_stage = null
	opened_challenge_mode = FALSE
	opening_mind = null
	log_admin("[log_label]，开始战斗。")
	announce(lethal ? "真实厮杀开始！你昏迷、入睡或濒死后，[opponent_name]仍会攻击你，可能致死。" : "[opponent_name]对练开始！攻击可致残或致死。外伤不会中止对练，战后仅恢复人偶造成的伤势。因外伤死亡不会复活。")

/datum/z121_practice_round/combat_dummy/proc/check_victim(mob/living/source, atom/victim)
	SIGNAL_HANDLER
	if(countdown || victim != target || !valid() || (lethal && !fight?.can_observe_enemy()))
		return COMPONENT_ITEM_NO_ATTACK

/datum/z121_practice_round/combat_dummy/proc/check_unarmed(mob/living/source, atom/victim)
	SIGNAL_HANDLER
	// 允许捡回被缴械的临时武器，禁止对其他角色动手。
	if(countdown || !valid() || (victim != target && !(victim in issued)))
		return COMPONENT_NO_ATTACK_HAND
	if(victim == target && (istype(source.used_intent, /datum/intent/unarmed/grab) || (lethal && !fight?.can_observe_enemy())))
		return COMPONENT_NO_ATTACK_HAND

/datum/z121_practice_round/combat_dummy/proc/request_stop(mob/living/user)
	if(ending || user != target)
		return
	// 原生切换尚未完成，此处若再切换一次会重新开启战斗模式。
	opened_challenge_mode = FALSE
	if(!lethal)
		finish("主动结束，已关闭战斗模式。")

/datum/z121_practice_round/combat_dummy/proc/limit_step(mob/living/source, atom/destination)
	SIGNAL_HANDLER
	if(ending || wrestling_violation || countdown || !on_station_level(destination))
		return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/datum/z121_practice_round/combat_dummy/proc/check_position(mob/living/source)
	SIGNAL_HANDLER
	if(source == pawn && countdown && source.loc != origin)
		finish("对练中止，准备中的人偶被移离了原位。")
	else if(!isturf(source.loc) || !on_station_level(source))
		finish("对练中止，参战者已换层或离开地面。")

/datum/z121_practice_round/combat_dummy/proc/station_lost()
	SIGNAL_HANDLER
	finish("对练中止，战斗人偶已损坏或被移动。")

/datum/z121_practice_round/combat_dummy/finish(reason)
	if(ending || QDELETED(src))
		return
	if(announced && countdown && !QDELETED(pawn))
		end_preparation()
	if(!QDELETED(pawn) && !pawn.client && !pawn.key && !pawn.mind?.key)
		var/mob/living/carbon/human/species/z121_practice/combat_dummy/body = pawn
		body.deactivated = TRUE
		if(wrestling_violation)
			// 立即退场，但不提前删除仍被末击回执和训练装备回收引用的身体。
			body.invisibility = INVISIBILITY_ABSTRACT
			body.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
			body.density = FALSE
			body.pulledby?.stop_pulling()
			body.stop_pulling()
	if(fight?.started_special && fight.started_special.howner == pawn)
		fight.started_special.z121_cancel_pending_waves()
	if(opening_stage)
		// 尚未允许交战，不结算伤势或胜负。
		QDEL_NULL(safety)
	else if(safety?.defer_finish(reason))
		return
	if(opening_stage)
		reason = "准备中止（[opening_stage]）。[reason]"
	else if(wrestling_violation)
		reason = "违规中止，挑战者使用了[wrestling_violation]。"
	else if(!QDELETED(target) && target.stat == DEAD)
		// 场次的死亡信号可能先于战斗会话收到，趁实际伤害回执仍在时记录归属。
		if(lethal && fight)
			fight.foe_died(fight.primary_foe)
		reason = safety?.training_death ? "落败，你在对练中死亡。" : "落败，你已死亡。"
	else if(!QDELETED(pawn) && pawn.stat == DEAD)
		reason = "胜利，人偶已失去战斗能力。"
	else if(!QDELETED(target) && !QDELETED(station) && !on_station_level(target))
		reason = lethal ? "弃战，你已离开战斗人偶所在楼层。" : "中止，你已离开战斗人偶所在楼层。"
	else if(!lethal && !QDELETED(target) && !target.cmode && !target.IsSleeping() && announced)
		reason = "主动结束，已关闭战斗模式。"
	if(!QDELETED(settings))
		settings.notice = reason
	if(!announced && target?.client?.z121_dummy_settings == settings)
		to_chat(target, span_warning(reason))
	..(reason)
	if(opening_stage && opened_challenge_mode)
		opened_challenge_mode = FALSE
		INVOKE_ASYNC(src, PROC_REF(restore_opening_mode))
	// AI 未能启动或客户端已断开时，也要结算原身体的伤势。
	restore_player()
	if(penalty_pending)
		penalty_pending = FALSE
		// finish 也会在伤害和投掷信号内执行。雷罚引发的耐力、移速更新可能等待。
		INVOKE_ASYNC(src, PROC_REF(strike_offender))

// 退出战斗模式可能等待原生音乐切换，仅对仍由原客户端控制的原身体撤销本场开关。
/datum/z121_practice_round/combat_dummy/proc/restore_opening_mode()
	if(QDELETED(settings) || settings.current != src || QDELETED(target) || target.mind != opening_mind || target.client?.z121_dummy_settings != settings || target.client.mob != target)
		return
	if(target.cmode && target.stat == CONSCIOUS && !target.z121_combat_ai && !target.remote_control && !target.control_object)
		target.toggle_cmode()

// 两种模式均在存档和解除伤势监听后执行。仅对原身体补灼伤，避免电击传导。
/datum/z121_practice_round/combat_dummy/proc/strike_offender()
	if(QDELETED(target) || target.stat == DEAD || target.mind != offender_mind || (target.client && target.client.z121_dummy_settings != settings))
		return
	var/turf/location = get_turf(target)
	if(!location)
		return
	new /obj/effect/temp_visual/thunderstrike_actual(location)
	playsound(location, 'sound/magic/lightning.ogg', 80, TRUE)
	target.visible_message(span_boldwarning("一道雷霆劈中了[target]！"), span_userdanger("你违反了战斗人偶的摔跤禁令，雷罚降临！"))
	z121_burn_to_half_health(target)

/datum/z121_practice_round/combat_dummy/proc/restore_player()
	if(!safety)
		return player_recovery
	var/datum/z121_dummy_safety/record = safety
	safety = null
	record.restore()
	player_recovery = record.recovery
	limb_stress_report = record.limb_stress_report
	qdel(record)
	return player_recovery

/datum/z121_practice_round/combat_dummy/save_recap(reason)
	// 双方战果都在恢复前读取。匿名归档与个人复盘共用同一次安全结算，断线也归档。
	if(!QDELETED(settings))
		try
			settings.recap = player_report(reason)
		catch(var/exception/error)
			settings.recap = null
			log_runtime("战斗人偶生成个人复盘失败：[error]")
	if(fight.dummy_record)
		archive_challenge_record(reason)
	if(QDELETED(settings) || !settings.recap)
		return
	if(safety || player_recovery)
		settings.recap["recovery"] = restore_player()
	var/list/differences = mirror_opening_report?["差异说明"]
	if(islist(differences) && length(differences))
		settings.recap["mirrorDifferences"] = differences.Copy()
	if(target?.client?.z121_dummy_settings == settings)
		to_chat(target, span_notice(chat_report(settings.recap)))

// 按实例记录原生肢体和器官。被打落的武器仍能由本场人偶捡回。
/datum/z121_practice_round/combat_dummy/proc/secure_training_items(list/new_items)
	if(!new_items)
		parts = pawn.bodyparts | pawn.internal_organs
		new_items = issued | parts
	for(var/obj/item/item as anything in new_items)
		if(QDELETED(item))
			continue
		item.AddComponent(/datum/component/conjured_item, null, TRUE, null, null, TRUE)
		// 有些拆换操作早于原生 attackby 信号。阻止玩家直接点选，人偶仍可按引用捡回。
		item.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		item.debris = null
		item.static_debris = null
		RegisterSignal(item, COMSIG_ATOM_ATTACK_HAND, PROC_REF(guard_pickup))
		RegisterSignal(item, COMSIG_PARENT_ATTACKBY, PROC_REF(guard_salvage))
		RegisterSignal(item, COMSIG_MOVABLE_MOVED, PROC_REF(guard_transfer))

/datum/z121_practice_round/combat_dummy/proc/guard_pickup(obj/item/source, mob/user)
	SIGNAL_HANDLER
	if(user != pawn)
		to_chat(user, span_warning("这是战斗人偶的一部分，无法取走。"))
		return COMPONENT_NO_ATTACK_HAND

/datum/z121_practice_round/combat_dummy/proc/guard_salvage(obj/item/source, obj/item/tool, mob/user)
	SIGNAL_HANDLER
	return COMPONENT_NO_AFTERATTACK

/datum/z121_practice_round/combat_dummy/proc/guard_transfer(obj/item/source)
	SIGNAL_HANDLER
	if(source == training_shoes)
		log_shoe_loss(source)
	// 扒取、收纳等路径可能绕过空手交互。等原生装备逻辑完成后再复核实际去向。
	if(ending || !source.loc || source.loc == pawn || (source.loc in issued) || (source.loc in parts))
		return
	if(!isturf(source.loc) || (source in parts))
		addtimer(CALLBACK(src, PROC_REF(reclaim_transfer), source), world.tick_lag)

/datum/z121_practice_round/combat_dummy/proc/reclaim_transfer(obj/item/item)
	if(ending || QDELETED(item) || !item.loc || item.loc == pawn || (item.loc in issued) || (item.loc in parts))
		return
	// 先让宿主解除嵌入。直接移动会留下指向已回收镜像的伤口记录。
	if(item.is_embedded)
		if(isbodypart(item.loc))
			var/obj/item/bodypart/limb = item.loc
			limb.remove_embedded_object(item)
			return
		if(isliving(item.loc))
			var/mob/living/host = item.loc
			host.simple_remove_embedded_object(item)
			return
	if(ismob(item.loc))
		var/mob/holder = item.loc
		holder.dropItemToGround(item, TRUE)
	if(QDELETED(item))
		return
	// 原生断肢流程已将绷带和嵌入物落地。隔离脱落的部件，避免被切割或移植。
	if(item in parts)
		item.moveToNullspace()
	else if(!isturf(item.loc))
		item.forceMove(get_turf(pawn) || origin)

/datum/z121_practice_round/combat_dummy/proc/recover_parts()
	if(!parts)
		return
	for(var/obj/item/bodypart/part in parts)
		if(QDELETED(part))
			continue
		// 外来投射物和绷带不能随身体一起销毁。
		for(var/obj/item/embedded in part.embedded_objects?.Copy())
			part.remove_embedded_object(embedded)
		if(part.bandage)
			part.remove_bandage()
	for(var/obj/item/item as anything in parts)
		if(QDELETED(item))
			continue
		// 尚在原身体上的部分随 pawn 一同删除，脱落的交给父类按引用回收。
		if(!QDELETED(pawn) && ((item in pawn.bodyparts) || (item in pawn.internal_organs)))
			continue
		issued |= item
	parts = null

/datum/z121_practice_round/combat_dummy/Destroy()
	opening_mind = null
	offender_mind = null
	training_shoes = null
	QDEL_NULL(round_mirror)
	restore_player()
	if(!QDELETED(pawn))
		var/mob/living/carbon/human/species/z121_practice/combat_dummy/body = pawn
		body.training = null
	recover_parts()
	. = ..()
	QDEL_NULL(difficulty)
	if(station?.current == src)
		station.current = null
	if(settings?.current == src)
		settings.current = null
	station = null
	settings = null
