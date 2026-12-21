GLOBAL_LIST_EMPTY(z121_npc_pilots)

// 点化跟随本局的原生 NPC 实例。管理员离线不撤销，也不保留客户端或管理员身体。
/mob/living/carbon/human/var/datum/z121_npc_pilot/z121_npc_pilot

/mob/living/carbon/human/proc/z121_native_npc()
	if(QDELETED(src) || initial(mode) == NPC_AI_OFF || mode == NPC_AI_OFF || ai_controller || ai_when_client)
		return FALSE
	if(client || key || mind?.key || last_mind?.key || lastKnownIP || world_cleanup_had_player || control_object || remote_control)
		return FALSE
	if(istype(src, /mob/living/carbon/human/dummy) || istype(src, /mob/living/carbon/human/species/z121_practice) || istype(src, /mob/living/carbon/human/species/skeleton/npc/summoned))
		return FALSE
	return !z121_lich_has_owner_tag(src) && !HAS_TRAIT(src, TRAIT_CONJURED_SUMMON) && !GetComponent(/datum/component/conjured_minion)

/mob/living/carbon/human/proc/z121_can_enlighten()
	return !z121_npc_pilot && !z121_combat_ai && !rts_order && isturf(loc) && z121_fight_enemy_awake(src) && z121_native_npc()

// 部分原生 NPC 的初次索敌只排除重危者。避免在点化会话启动前由原生索敌攻击睡眠或短暂昏迷的路人。
/mob/living/carbon/human/should_target(mob/living/L)
	if(z121_npc_pilot && !rts_order && !z121_npc_pilot.rts_attacking && (!z121_fight_enemy_awake(L) || L.looks_dead() || z121_fight_wound_paralysis(L) || z121_downed_undead(L)))
		return FALSE
	return ..()

// 在 SShumannpc 的并发保护内接手，早于原生 move_along_path。日常索敌、休眠和受袭还击仍由原生决定。
/mob/living/carbon/human/process_ai()
	if(z121_npc_pilot && z121_npc_pilot.combat_turn())
		return FALSE
	return ..()

/datum/z121_npc_pilot
	var/mob/living/carbon/human/fighter
	var/datum/z121_ai_fight/fight
	// 仅保存这副身体在点化后亲手掉落的实例。待机阶段只接收失效信号，不调用战斗决策。
	var/list/weapon_traces = list()
	var/assigned_by
	var/rts_attacking = FALSE

/datum/z121_npc_pilot/New(mob/living/carbon/human/body, client/admin)
	..()
	if(QDELETED(body) || !assign_pilot(body, admin))
		qdel(src)
		return
	fighter = body
	fighter.z121_npc_pilot = src
	RegisterSignal(fighter, list(COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_QDELETING), PROC_REF(control_lost))
	RegisterSignal(fighter, COMSIG_MOB_DEATH, PROC_REF(unit_died))
	if(fighter.mode == NPC_AI_HUNT)
		fighter.handle_ai()

// 剧情单位可自行绑定战斗控制器，管理员名单只管理手动点化的 NPC。
/datum/z121_npc_pilot/proc/assign_pilot(mob/living/carbon/human/body, client/admin)
	if(!admin || !check_rights_for(admin, R_ADMIN) || !body.z121_can_enlighten())
		return FALSE
	assigned_by = admin.ckey
	GLOB.z121_npc_pilots += src
	return TRUE

/datum/z121_npc_pilot/proc/control_lost()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_npc_pilot/proc/unit_died()
	SIGNAL_HANDLER
	fight?.finish("自身已死亡。")
	qdel(src)

/datum/z121_npc_pilot/Destroy()
	GLOB.z121_npc_pilots -= src
	if(fighter?.z121_npc_pilot == src)
		fighter.z121_npc_pilot = null
		UnregisterSignal(fighter, list(COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_MOB_DEATH, COMSIG_QDELETING))
	fight?.finish("点化已解除。")
	fight = null
	QDEL_LIST(weapon_traces)
	fighter = null
	return ..()

/datum/z121_npc_pilot/proc/valid()
	if(QDELETED(src) || QDELETED(fighter) || fighter.z121_npc_pilot != src || rts_attacking || fighter.rts_order)
		return FALSE
	if(fighter.z121_combat_ai && fighter.z121_combat_ai != fight)
		return FALSE
	return fighter.mode == NPC_AI_HUNT && isturf(fighter.loc) && fighter.z121_native_npc()

/datum/z121_npc_pilot/proc/combat_turn()
	if(!fighter.z121_native_npc())
		qdel(src)
		return FALSE
	if(rts_attacking || fighter.rts_order)
		return TRUE
	if(fight)
		if(!valid())
			fight.finish("原生 NPC 已暂停战斗。")
		return TRUE
	if(fighter.mode != NPC_AI_HUNT || !isturf(fighter.loc) || !z121_fight_enemy_awake(fighter) || fighter.npc_should_resist())
		return FALSE
	var/mob/living/opponent = fighter.target
	if(!z121_fight_enemy_awake(opponent) || !fighter.should_target(opponent) || !isturf(opponent.loc) || fighter.z != opponent.z || !z121_visible_in_view(fighter, opponent, world.view))
		return FALSE
	if(fighter.z121_combat_ai || fighter.doing || fighter.resisting || fighter.is_swinging() || fighter.atkswinging || fighter.channeling_spell)
		return TRUE
	walk(fighter, 0)
	fighter.clear_path()
	world.PushUsr(fighter, CALLBACK(src, PROC_REF(begin_fight), opponent))
	return TRUE

/datum/z121_npc_pilot/proc/begin_fight(mob/living/opponent)
	if(!valid() || fight || fighter.z121_combat_ai || opponent != fighter.target || !z121_fight_enemy_awake(opponent) || !fighter.should_target(opponent))
		return
	try
		new /datum/z121_ai_fight(null, fighter, opponent, null, src)
		// 起手调整握法可能让出执行权。未完成初始化的会话不能一直占住 NPC。
		if(!QDELETED(fight) && isnull(fight.recap_target))
			fight.finish("开战前交战条件已变化。")
	catch(var/exception/error)
		log_runtime("点化 NPC 战斗启动失败：[error]")
		if(!QDELETED(src))
			qdel(src)

/datum/z121_npc_pilot/proc/released(datum/z121_ai_fight/session)
	if(fight != session)
		return
	fight = null
	// 玩家、RTS 或原生控制器接管时，绝不改写接手方的移动、目标和模式。
	if(!valid() || fighter.stat == DEAD)
		return
	fighter.clear_path()
	fighter.back_to_idle()
	fighter.consider_wakeup()

/client/proc/z121_ai_enlighten()
	set name = "AI点化"
	set category = "MOD"
	set desc = "为本局人形 NPC 替换战斗 AI，或管理、解除已点化的 NPC。"
	if(!mob || !check_rights_for(src, R_ADMIN))
		return
	if(istype(rts_session, /datum/rts_session/z121_enlighten_picker))
		stop_rts()
		to_chat(src, span_notice("已取消地图选取。"))
		return
	var/mob/operator_body = mob
	var/action = tgui_input_list(mob, "本局已有 [length(GLOB.z121_npc_pilots)] 名人形 NPC 被点化。点化只替换交战时的行为，不改变敌我关系。", "AI点化", list("点选或框选点化", "点选或框选解除", "查看名单并解除", "全部解除"))
	if(!action || !mob || mob != operator_body || !check_rights_for(src, R_ADMIN))
		return
	switch(action)
		if("查看名单并解除", "全部解除")
			var/list/pilots = GLOB.z121_npc_pilots.Copy()
			if(!length(pilots))
				to_chat(src, span_notice("当前没有已点化的 NPC。"))
				return
			if(action == "全部解除")
				if(tgui_alert(mob, "确定解除本局已点化的 [length(pilots)] 名 NPC？包括其他管理员点化的 NPC。", "AI点化", list("全部解除", "取消")) != "全部解除")
					return
			else
				var/list/options = list()
				var/list/counts = list()
				for(var/datum/z121_npc_pilot/pilot as anything in pilots)
					var/mob/living/carbon/human/unit = pilot.fighter
					var/state = pilot.fight ? "交战中" : (unit.rts_order || pilot.rts_attacking ? "指挥中" : "待命")
					if(unit.stat == DEAD)
						state = "已死亡"
					else if(unit.mode == NPC_AI_SLEEP)
						state = "休眠中"
					if(pilot.fight)
						state += "（敌人 [pilot.fight.opponent_count()] 名）"
					var/label = "[unit.name]（[unit.x], [unit.y], [unit.z]）[state] · [pilot.assigned_by]"
					options[avoid_assoc_duplicate_keys(label, counts)] = pilot
				var/selected = tgui_input_list(mob, "选择要解除点化的 NPC。", "AI点化", sortList(options))
				if(!selected || !options[selected])
					return
				pilots = list(options[selected])
			if(!mob || mob != operator_body || !check_rights_for(src, R_ADMIN))
				return
			var/removed = 0
			for(var/datum/z121_npc_pilot/pilot as anything in pilots)
				if(!QDELETED(pilot) && pilot.fighter?.z121_npc_pilot == pilot)
					z121_remove_enlightenment(pilot)
					removed++
			to_chat(src, span_notice("已解除 [removed] 名 NPC 的点化。"))
		if("点选或框选点化", "点选或框选解除")
			if(!can_command_monsters() || z121_fight)
				to_chat(src, span_warning("请使用管理员角色或观察者视角，并先结束当前代打。"))
				return
			stop_rts()
			var/datum/rts_session/z121_enlighten_picker/picker = new(src)
			rts_session = picker
			picker.removing = action == "点选或框选解除"
			if(!picker.setup_input(FALSE))
				qdel(picker)
				return
			START_PROCESSING(SSprocessing, picker)
			to_chat(src, span_notice("左键点选或拖框[picker.removing ? "解除点化" : "点化人形 NPC"]。再次使用「AI点化」可取消。"))

/client/proc/z121_remove_enlightenment(datum/z121_npc_pilot/pilot)
	if(!check_rights_for(src, R_ADMIN) || QDELETED(pilot) || pilot.fighter?.z121_npc_pilot != pilot)
		return
	log_admin("[key_name(src)] 解除 [key_name(pilot.fighter)] 的 AI 点化（[AREACOORD(pilot.fighter)]，原点化者 [pilot.assigned_by]）。")
	qdel(pilot)

/datum/rts_session/z121_enlighten_picker
	var/removing = FALSE
	var/committed = FALSE

/datum/rts_session/z121_enlighten_picker/is_active()
	return ..() && !holder.z121_fight && check_rights_for(holder, R_ADMIN)

/datum/rts_session/z121_enlighten_picker/mouse_down(atom/target, list/modifiers, button)
	if(!committed && button == LEFT_CLICK)
		return ..()

/datum/rts_session/z121_enlighten_picker/commit_selection(turf/start, turf/finish, atom/clicked, modifier)
	if(committed || !is_active())
		return
	var/list/units = list()
	var/excluded = 0
	for(var/turf/tile as anything in block(start, finish))
		for(var/mob/living/candidate in tile)
			if(start == finish && isliving(clicked) && clicked != candidate)
				continue
			var/mob/living/carbon/human/unit = candidate
			if(istype(unit) && (removing ? (unit.z121_npc_pilot in GLOB.z121_npc_pilots) : unit.z121_can_enlighten()))
				units += unit
			else
				excluded++
	if(!length(units))
		to_chat(holder, span_warning("符合条件 0 名，排除 [excluded] 名。请重新选择人形 NPC。"))
		return
	committed = TRUE
	addtimer(CALLBACK(src, PROC_REF(confirm_selection), units, excluded, start != finish || length(units) > 1), world.tick_lag)

/datum/rts_session/z121_enlighten_picker/proc/confirm_selection(list/units, excluded, ask)
	if(!is_active())
		return
	var/action = removing ? "解除点化" : "点化"
	if(ask && tgui_alert(body, "符合条件 [length(units)] 名，排除 [excluded] 名。确认对这些 NPC 执行[action]？", "AI点化", list(action, "取消")) != action)
		if(!QDELETED(src))
			qdel(src)
		return
	var/count = 0
	for(var/mob/living/carbon/human/unit as anything in units)
		if(!is_active())
			return
		if(QDELETED(unit))
			continue
		if(removing)
			if(!(unit.z121_npc_pilot in GLOB.z121_npc_pilots))
				continue
			holder.z121_remove_enlightenment(unit.z121_npc_pilot)
		else
			var/datum/z121_npc_pilot/pilot = new(unit, holder)
			if(QDELETED(pilot))
				continue
			log_admin("[key_name(holder)] 点化 [key_name(unit)]（[AREACOORD(unit)]）。")
		count++
	if(is_active())
		to_chat(holder, span_notice("[action]完成 [count] 名，排除或已失效 [excluded + length(units) - count] 名。"))
		qdel(src)
