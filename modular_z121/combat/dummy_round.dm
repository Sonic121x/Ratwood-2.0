#define Z121_DUMMY_RADIUS 10

/mob/living/carbon/human/species/z121_practice/combat_dummy
	var/datum/z121_practice_round/combat_dummy/training
	var/deactivated = FALSE

// 原生拳击和武器前摇会让出执行权，恢复时均会复核攻击者是否还能行动。
/mob/living/carbon/human/species/z121_practice/combat_dummy/incapacitated(ignore_restraints = FALSE, ignore_grab = TRUE, check_immobilized = FALSE, ignore_stasis = FALSE)
	return deactivated || ..()

/mob/living/carbon/human/species/z121_practice/combat_dummy/can_be_pulled(user, grab_state, force)
	if(training?.countdown)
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
	no_position_message = "战斗人偶旁没有可见且可通行的安全空地，请在建筑旁留出一格。"
	var/obj/structure/z121_combat_dummy/station
	var/datum/z121_dummy_settings/settings
	var/lethal
	var/opponent_name
	var/list/parts
	var/original_anchored
	var/original_mouse_opacity
	var/added_godmode

/datum/z121_practice_round/combat_dummy/proc/start(obj/structure/z121_combat_dummy/building, datum/z121_dummy_settings/preferences)
	station = building
	countdown = station.preparation_seconds
	settings = preferences
	lethal = settings.lethal
	opponent_name = settings.config.preset_name()
	log_label = "[key_name(target)] 于 [AREACOORD(station)] 挑战战斗人偶（[opponent_name]，[lethal ? "真实厮杀" : "安全对练"]）"
	watch_target()
	RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(check_position))
	RegisterSignal(station, list(COMSIG_MOVABLE_MOVED, COMSIG_ITEM_BROKEN), PROC_REF(station_lost))
	if(!target.cmode)
		target.toggle_cmode()
	if(!challenger_ready() || !target.cmode)
		finish("无法进入战斗模式。")
		return
	spawn_opponent(settings.config)

/datum/z121_practice_round/combat_dummy/proc/in_bounds(atom/point)
	return point && !QDELETED(station) && point.z == station.z && get_dist(point, station) <= Z121_DUMMY_RADIUS

/datum/z121_practice_round/combat_dummy/can_spawn_at(turf/tile)
	return in_bounds(tile) && get_dist(station, tile) == 1 && station.Adjacent(tile)

/datum/z121_practice_round/combat_dummy/proc/challenger_ready()
	if(ending || QDELETED(src) || QDELETED(settings) || settings.current != src || !in_bounds(target) || station.current != src || station.obj_broken || !station.anchored)
		return FALSE
	if(!z121_fight_enemy_awake(target) || !isturf(target.loc) || target.client?.z121_dummy_settings != settings || target.client.mob != target)
		return FALSE
	return (lethal || target.cmode) && !target.z121_combat_ai && !target.remote_control && !target.control_object

/datum/z121_practice_round/combat_dummy/valid()
	return challenger_ready() && z121_fight_enemy_awake(pawn) && !pawn.client && !pawn.key && !pawn.mind?.key && isturf(pawn.loc) && in_bounds(pawn)

/datum/z121_practice_round/combat_dummy/opponent_ready(datum/z121_practice_config/config)
	var/mob/living/carbon/human/species/z121_practice/combat_dummy/body = pawn
	body.training = src
	body.real_name = "战斗人偶（[opponent_name]）"
	body.name = body.real_name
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
	announced = TRUE
	announce("战斗人偶已在建筑旁就位，[countdown] 秒后开战！[lethal ? "真实厮杀中关闭战斗模式不会停手。" : "关闭战斗模式可立即叫停。"]")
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
	if(ending)
		return
	if(!valid() || target.stat != CONSCIOUS || pawn.stat != CONSCIOUS || pawn.loc != origin)
		finish("倒计时期间无法继续参战。")
		return
	countdown--
	if(countdown)
		announce("战斗人偶倒计时 [countdown] 秒。")
		addtimer(CALLBACK(src, PROC_REF(tick_countdown)), 1 SECONDS)
		return
	end_preparation()
	pawn.face_atom(target)
	if(!z121_visible_in_view(pawn, target, world.view))
		finish("准备结束时人偶看不见你，对练中止。")
		return
	log_admin("[log_label]，开始战斗。")
	announce("战斗人偶已启动，对练开始！")
	world.PushUsr(pawn, CALLBACK(src, PROC_REF(begin_fight)))

/datum/z121_practice_round/combat_dummy/proc/check_victim(mob/living/source, atom/victim)
	SIGNAL_HANDLER
	if(countdown || victim != target || !valid())
		return COMPONENT_ITEM_NO_ATTACK

/datum/z121_practice_round/combat_dummy/proc/check_unarmed(mob/living/source, atom/victim)
	SIGNAL_HANDLER
	// 允许捡回被缴械的临时武器，禁止对其他角色动手。
	if(countdown || !valid() || (victim != target && !(victim in issued)) || (victim == target && istype(source.used_intent, /datum/intent/unarmed/grab)))
		return COMPONENT_NO_ATTACK_HAND

/datum/z121_practice_round/combat_dummy/proc/request_stop(mob/living/user)
	if(!lethal && user == target)
		finish("主动结束，已关闭战斗模式。")

/datum/z121_practice_round/combat_dummy/proc/limit_step(mob/living/source, atom/destination)
	SIGNAL_HANDLER
	if(ending || countdown || !in_bounds(destination))
		return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/datum/z121_practice_round/combat_dummy/proc/check_position(mob/living/source)
	SIGNAL_HANDLER
	if(source == pawn && countdown && source.loc != origin)
		finish("对练中止，准备中的人偶被移离了原位。")
	else if(!isturf(source.loc) || !in_bounds(source))
		finish("对练中止，参战者离开了场地。")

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
	if(fight?.started_special && fight.started_special.howner == pawn)
		fight.started_special.z121_cancel_pending_waves()
	if(!QDELETED(target) && !z121_fight_enemy_awake(target))
		reason = "落败，你已失去战斗能力。"
	else if(!QDELETED(pawn) && !z121_fight_enemy_awake(pawn))
		reason = "胜利，人偶已失去战斗能力。"
	else if(!QDELETED(target) && !QDELETED(station) && !in_bounds(target))
		reason = lethal ? "弃战，你已离开建筑周围 10 格的对练范围。" : "中止，你已离开对练范围。"
	else if(!lethal && !QDELETED(target) && !target.cmode && announced)
		reason = "主动结束，已关闭战斗模式。"
	if(!QDELETED(settings))
		settings.notice = reason
	if(!announced && target?.client?.z121_dummy_settings == settings)
		to_chat(target, span_warning(reason))
	..(reason)

/datum/z121_practice_round/combat_dummy/save_recap(reason)
	if(QDELETED(settings))
		return
	settings.recap = player_report(reason)
	if(target?.client?.z121_dummy_settings == settings)
		to_chat(target, span_notice(chat_report(settings.recap)))

// 按实例记录原生肢体和器官。被打落的武器仍能由本场人偶捡回。
/datum/z121_practice_round/combat_dummy/proc/secure_training_items()
	parts = pawn.bodyparts | pawn.internal_organs
	for(var/obj/item/item as anything in (issued | parts))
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
	// 扒取、收纳等路径可能绕过空手交互。等原生装备逻辑完成后再复核实际去向。
	if(ending || !source.loc || source.loc == pawn || (source.loc in issued) || (source.loc in parts))
		return
	if(!isturf(source.loc) || (source in parts))
		addtimer(CALLBACK(src, PROC_REF(reclaim_transfer), source), world.tick_lag)

/datum/z121_practice_round/combat_dummy/proc/reclaim_transfer(obj/item/item)
	if(ending || QDELETED(item) || !item.loc || item.loc == pawn || (item.loc in issued) || (item.loc in parts))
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
	if(station?.current == src)
		station.current = null
	if(settings?.current == src)
		settings.current = null
	station = null
	settings = null
	if(!QDELETED(pawn))
		var/mob/living/carbon/human/species/z121_practice/combat_dummy/body = pawn
		body.training = null
	recover_parts()
	return ..()

#undef Z121_DUMMY_RADIUS
