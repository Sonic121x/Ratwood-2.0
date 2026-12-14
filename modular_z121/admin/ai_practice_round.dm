/mob/living/carbon/human/species/z121_practice
	mode = NPC_AI_OFF
	aggressive = FALSE
	wander = FALSE

/mob/living/carbon/human/species/z121_practice/Initialize(mapload, species_path)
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
	var/datum/z121_practice_panel/panel
	var/datum/weakref/admin_body
	var/pawn_type = /mob/living/carbon/human/species/z121_practice
	var/mob/living/carbon/human/species/z121_practice/pawn
	var/mob/living/carbon/human/target
	var/datum/z121_ai_fight/fight
	var/list/issued = list()
	var/turf/origin
	var/no_position_message = "目标附近没有可见且可通行的安全空地。"
	var/trap_message = "对练已取消。对练副本所在位置出现了危险陷阱。"
	var/countdown = 3
	var/announced = FALSE
	var/ending = FALSE
	var/log_label

/datum/z121_practice_round/New(datum/z121_practice_panel/owner, mob/living/carbon/human/opponent)
	..()
	target = opponent
	if(!owner)
		return
	panel = owner
	admin_body = WEAKREF(owner.admin.mob)
	log_label = "[key_name(panel.admin)] 的 AI 对练，目标 [key_name(target)]"

/datum/z121_practice_round/proc/valid(require_awake = TRUE)
	if(ending || panel?.current != src || !panel.allowed(admin_body?.resolve()))
		return FALSE
	if(QDELETED(pawn) || (require_awake && !z121_fight_enemy_awake(pawn)) || pawn.client || pawn.key || pawn.mind?.key || !isturf(pawn.loc))
		return FALSE
	// 开战后只跟踪原参战者。目标进入容器或离开本层时由战斗会话搜索。
	if(fight)
		return z121_practice_participant(target, require_awake)
	return pawn.stat == CONSCIOUS && z121_practice_target(target) && target.z == pawn.z

// 从目标向外沿可通行的地面找空位。优先三格，狭窄场地再退到两格或一格。
/datum/z121_practice_round/proc/find_position()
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

/datum/z121_practice_round/proc/spawn_opponent(datum/z121_practice_config/config)
	origin = find_position()
	if(!origin)
		finish(no_position_message)
		return
	var/species_path = text2path(config.species_id)
	if(!ispath(species_path, /datum/species) || !(config.species_id in z121_practice_species()))
		finish("请选择有效种族。")
		return
	pawn = new pawn_type(origin, species_path)
	if(QDELETED(pawn) || pawn.dna?.species?.type != species_path)
		finish("对练副本的种族初始化失败。")
		return
	for(var/obj/item/inherent in (pawn.get_equipped_items(TRUE) | pawn.held_items))
		issued |= inherent.GetAllContents(/obj/item)
	var/error = config.prepare(src)
	if(error)
		finish(error)
		return
	if(!valid())
		finish("副本或目标当前无法参战。")
		return
	if(!check_spawn_safety())
		return
	pawn.face_atom(target)
	if(!z121_visible_in_view(pawn, target, world.view))
		finish("副本无法看见目标或双方状态不适合战斗。")
		return
	RegisterSignal(pawn, list(COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOVABLE_Z_CHANGED), PROC_REF(participant_lost))
	opponent_ready(config)

/datum/z121_practice_round/proc/watch_target()
	RegisterSignal(target, list(COMSIG_MOB_LOGOUT, COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOVABLE_Z_CHANGED), PROC_REF(participant_lost))

/datum/z121_practice_round/proc/opponent_ready(datum/z121_practice_config/config)
	if(panel.admin.mob != target)
		RegisterSignal(panel.admin.mob, COMSIG_MOB_LOGOUT, PROC_REF(participant_lost))
	watch_target()
	log_admin("[log_label]，于 [AREACOORD(origin)] 生成对练副本，种族 [config.species_id]，复制来源 [config.copied_from || "手动配置"]，装备 [json_encode(config.equipment)]。")
	panel.notice = "对练副本已生成，倒计时结束后开战。"
	announced = TRUE
	announce("AI对练将在 3 秒后开始！会造成真实伤亡与装备损耗。")
	addtimer(CALLBACK(src, PROC_REF(tick_countdown)), 1 SECONDS)

/datum/z121_practice_round/proc/announce(message)
	if(panel?.admin)
		to_chat(panel.admin, span_warning(message))
	if(announced && target?.client && target.client != panel?.admin)
		to_chat(target, span_warning(message))

/datum/z121_practice_round/proc/tick_countdown()
	if(ending)
		return
	if(!valid() || !z121_visible_in_view(pawn, target, world.view))
		finish("倒计时期间角色或视野已失效。")
		return
	if(!check_spawn_safety())
		return
	countdown--
	if(countdown)
		announce("AI对练倒计时 [countdown] 秒。")
		addtimer(CALLBACK(src, PROC_REF(tick_countdown)), 1 SECONDS)
		return
	panel.notice = "正在对练，可随时停止并回收副本。"
	log_admin("[log_label]，开始战斗。")
	announce("AI对练开始！")
	world.PushUsr(pawn, CALLBACK(src, PROC_REF(begin_fight)))

/datum/z121_practice_round/proc/begin_fight()
	// 管理员场次开战后可以换层，建筑场次始终保留监听。
	if(panel)
		UnregisterSignal(target, COMSIG_MOVABLE_Z_CHANGED)
		UnregisterSignal(pawn, COMSIG_MOVABLE_Z_CHANGED)
	try
		new /datum/z121_ai_fight(null, pawn, target, src)
	catch(var/exception/error)
		log_runtime("AI 对练启动失败：[error]")
		finish("无法启动对练 AI。")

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
	if(fight?.recap_target)
		fight.finish_attack_outcome()
		save_recap(reason)
	QDEL_NULL(fight)
	if(!QDELETED(pawn) && !pawn.client)
		pawn.swing_state = FALSE
		pawn.stop_attack()
	if(!QDELETED(panel))
		panel.notice = reason
	announce("AI对练结束。[reason]")
	log_admin("[log_label]，结束原因 [reason]")

/datum/z121_practice_round/proc/save_recap(reason)
	if(QDELETED(panel))
		return
	var/report = fight.build_recap(reason)
	panel.recap = splittext(html_decode(GLOB.html_tags.Replace(replacetext(report, "<br>", "\n"), "")), "\n")

/datum/z121_practice_round/proc/reclaim()
	qdel(src)

/datum/z121_practice_round/Destroy()
	QDEL_NULL(fight)
	if(panel?.current == src)
		panel.current = null
	panel = null
	target = null
	// 先取出后来放入副本容器的外来物品，再按实际引用回收，不能按类型或当前位置删除。
	for(var/obj/item/item as anything in issued)
		if(QDELETED(item))
			continue
		for(var/obj/item/other in item.contents.Copy())
			if(!(other in issued))
				other.forceMove(get_turf(item) || origin)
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
