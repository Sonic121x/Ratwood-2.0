/mob/living/carbon/human/species/z121_practice
	mode = NPC_AI_OFF
	aggressive = FALSE
	wander = FALSE

/mob/living/carbon/human/species/z121_practice/Initialize(mapload, species_path, datum/z121_practice_round/duel)
	// set_species() 可能在 new 返回前抛错，场次必须能回收尚未完成初始化的身体。
	if(duel)
		duel.pawn = src
	race = species_path
	. = ..()
	real_name = "对练副本"
	name = real_name

/mob/living/carbon/human/species/z121_practice/get_visible_name()
	return real_name

/mob/living/carbon/human/species/z121_practice/retaliate(mob/living/attacker)
	// 原生还击会重新开启游荡。对练始终只由指定会话选敌。
	return

/mob/living/carbon/human/species/z121_practice/Life()
	// 只重置断线玩家的自动睡眠计时，不免疫战斗造成的睡眠和昏迷。
	mob_timers["slo"] = null
	return ..()

/datum/z121_practice_round
	var/pawn_type = /mob/living/carbon/human/species/z121_practice
	var/mob/living/carbon/human/species/z121_practice/pawn
	var/mob/living/carbon/human/target
	var/datum/z121_ai_fight/fight
	var/list/issued = list()
	var/list/issued_slots = list()
	var/turf/origin
	var/no_position_message = "目标附近没有可见且可通行的安全空地。"
	var/trap_message = "对练已取消。对练副本所在位置出现了危险陷阱。"
	var/countdown = 3
	var/announced = FALSE
	// 仅在战斗会话完成初始化并进入调度后清空。看见倒计时不代表已经开战。
	var/opening_stage = "创建场次"
	var/ending = FALSE
	var/log_label

/datum/z121_practice_round/New(unused_owner, mob/living/carbon/human/opponent)
	..()
	target = opponent

/datum/z121_practice_round/proc/valid(require_awake = TRUE)
	return FALSE

// 从目标向外沿可通行的地面找空位。优先三格，狭窄场地再退到两格或一格。
/datum/z121_practice_round/proc/find_position(side_mask = 0)
	var/list/frontier = list(target.loc)
	var/list/visited = frontier.Copy()
	var/view_size = target.client?.view || world.view
	var/list/visible = view(view_size, target)
	var/list/best = list()
	var/best_distance = 0
	for(var/depth in 1 to 3)
		var/list/next = list()
		for(var/turf/from as anything in frontier)
			for(var/direction in GLOB.cardinals)
				var/turf/tile = get_step(from, direction)
				if(!isfloorturf(tile) || (tile in visited) || !(tile in visible) || tile.is_blocked_turf() || (locate(/mob/living) in tile))
					continue
				if(!from.z121_walk_edge(target, tile) || tile.GetComponent(/datum/component/wet_floor))
					continue
				visited += tile
				// 候选格只用目标的视野与感知，副本不能继承目标的符文通行权。
				if(z121_practice_trap_at(tile, target))
					continue
				next += tile
				if(side_mask && abs(tile.x - target.x) == abs(tile.y - target.y))
					var/facing = tile.x < target.x ? EAST : WEST
					if(((side_mask & FOV_RIGHT) && target.InCone(tile, turn(facing, -90))) || ((side_mask & FOV_LEFT) && target.InCone(tile, turn(facing, 90))))
						continue
				var/distance = get_dist(target, tile)
				if(distance < best_distance || !can_spawn_at(tile) || !z121_visible_in_view(target, tile, view_size))
					continue
				if(distance > best_distance)
					best_distance = distance
					best.Cut()
				best += tile
		frontier = next
	return length(best) ? pick(best) : null

/datum/z121_practice_round/proc/can_spawn_at(turf/tile)
	return TRUE

/datum/z121_practice_round/proc/check_spawn_safety()
	if(!z121_practice_trap_at(pawn.loc, target, pawn))
		return TRUE
	finish(trap_message)
	return FALSE

/datum/z121_practice_round/proc/create_opponent_body(datum/z121_practice_config/config)
	var/species_path = text2path(config.species_id)
	if(!ispath(species_path, /datum/species) || !(config.species_id in z121_practice_species()))
		return "请选择有效种族。"
	pawn = new pawn_type(origin, species_path, src)
	if(QDELETED(pawn) || pawn.dna?.species?.type != species_path)
		return "对练副本的种族初始化失败。"
	return null

/datum/z121_practice_round/proc/spawn_opponent(datum/z121_practice_config/config)
	opening_stage = "选择安全出生点"
	origin = find_position(config.opening_side_mask())
	if(!origin)
		finish(no_position_message)
		return
	opening_stage = "创建种族与身体"
	var/error = create_opponent_body(config)
	if(error)
		finish(error)
		return
	for(var/obj/item/inherent in (pawn.get_equipped_items(TRUE) | pawn.held_items))
		issued |= inherent.GetAllContents(/obj/item)
	opening_stage = "配置属性与装备"
	error = config.prepare(src)
	if(error)
		finish(error)
		return
	opening_stage = "复核参战状态和初始视野"
	if(!valid())
		finish("副本或目标当前无法参战。")
		return
	if(!check_spawn_safety())
		return
	pawn.face_atom(target)
	if(!z121_pawn_opening_sight(pawn, target))
		finish("副本无法看见目标或双方状态不适合战斗。")
		return
	RegisterSignal(pawn, list(COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOVABLE_Z_CHANGED), PROC_REF(participant_lost))
	opponent_ready(config)

/datum/z121_practice_round/proc/watch_target()
	RegisterSignal(target, list(COMSIG_MOB_LOGOUT, COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOVABLE_Z_CHANGED), PROC_REF(participant_lost))

/datum/z121_practice_round/proc/opponent_ready(datum/z121_practice_config/config)
	finish("缺少人偶配置，已取消对练。")

/datum/z121_practice_round/proc/announce(message)
	if(announced && target?.client)
		to_chat(target, span_warning(message))

/datum/z121_practice_round/proc/tick_countdown()
	return

/datum/z121_practice_round/proc/begin_fight()
	try
		var/datum/z121_ai_fight/session = new(null, pawn, target, src)
		// 构造期间可能因手位、控制权或视野变化而同步结束本场。
		if(ending || QDELETED(src))
			return FALSE
		if(QDELETED(session) || fight != session || session.duel != src || QDELETED(pawn) || pawn.z121_combat_ai != session || !session.recap_target || !(session.datum_flags & SSfastprocess.processing_flag))
			finish("人偶未能完成战斗接管，请检查双方状态后重试。")
			return FALSE
		return TRUE
	catch(var/exception/error)
		log_runtime("AI 对练启动失败：[error]")
		finish("无法启动对练 AI。")
		return FALSE

/datum/z121_practice_round/proc/participant_lost()
	SIGNAL_HANDLER
	finish("参战角色已离场、死亡或发生控制权变化。")

/datum/z121_practice_round/proc/finish(reason)
	if(ending || QDELETED(src))
		return
	ending = TRUE
	// 在复盘、卸装及伤害回调之前安排回收，避免异常中断清理。
	addtimer(CALLBACK(src, PROC_REF(reclaim)), world.tick_lag)
	if(fight?.started_special && fight.started_special.howner == pawn)
		fight.started_special.cancelled = TRUE
	if(!opening_stage && fight?.recap_target)
		fight.finish_attack_outcome()
		save_recap(reason)
	QDEL_NULL(fight)
	if(!QDELETED(pawn) && !pawn.client)
		pawn.swing_state = FALSE
		pawn.stop_attack()
	announce("人偶对练结束。[reason]")
	log_admin("[log_label]，结束原因 [reason]")

/datum/z121_practice_round/proc/save_recap(reason)
	return

/datum/z121_practice_round/proc/reclaim()
	qdel(src)

// 换装和散场都只回收本场发放的实例，不把临时进入训练装备的外来物品一起删除。
/datum/z121_practice_round/proc/release_contents(obj/item/item)
	for(var/obj/item/other in item.contents.Copy())
		if(!(other in issued))
			other.forceMove(get_turf(item) || origin)

/datum/z121_practice_round/Destroy()
	QDEL_NULL(fight)
	target = null
	issued_slots = null
	// 先取出后来放入副本容器的外来物品，再按实际引用回收，不能按类型或当前位置删除。
	for(var/obj/item/item as anything in issued)
		if(QDELETED(item))
			continue
		release_contents(item)
	for(var/obj/item/item as anything in issued)
		if(!QDELETED(item))
			qdel(item)
	issued = null
	if(!QDELETED(pawn) && !pawn.client && !pawn.key && !pawn.mind?.key)
		for(var/obj/item/other in (pawn.get_equipped_items(TRUE) | pawn.held_items))
			if(!QDELETED(other))
				pawn.dropItemToGround(other, TRUE)
		qdel(pawn)
	pawn = null
	origin = null
	return ..()
