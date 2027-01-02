// 时序校订：主修/辅修重选道具、共享组配置与路线清理。
// 本文件只扩展时空模块既有类型，不修改其他职业或全局法术系统。

/datum/component/chronomancy
	var/respec_major
	var/respec_minor
	var/respec_busy = FALSE
	var/datum/chrono_respec_session/respec_session
	var/datum/chrono_respec_tracker/respec_tracker

/mob/living/carbon/human
	var/chrono_respec_major_buys = 0
	var/chrono_respec_minor_buys = 0
	var/chrono_respec_last_combat = 0

/datum/chrono_supply
	var/respec_kind = null

/obj/structure/time_echo
	var/chrono_summoned = FALSE
	var/chrono_hound_echo = FALSE

/datum/chrono_respec_session
	var/datum/component/chronomancy/comp
	var/mob/living/carbon/human/user
	var/obj/item/chrono_respec_page/page
	var/kind
	var/old_major
	var/old_minor
	var/new_group
	var/interrupted = FALSE
	var/channeling = FALSE

// 与入职选择共用同一份主辅修配置。
/proc/chrono_class_config(mage)
	if(mage)
		return list(
			"openers" = list(),
			"main" = list(
				"物质操纵" = list(/datum/action/cooldown/spell/chrono/ashes, /datum/action/cooldown/spell/chrono/crystal, /datum/action/cooldown/spell/chrono/dust, /datum/action/cooldown/spell/chrono/wall),
				"引力操纵" = list(/datum/action/cooldown/spell/chrono/bolt, /datum/action/cooldown/spell/chrono/reverse, /datum/action/cooldown/spell/chrono/pull, /datum/action/cooldown/spell/chrono/well),
			),
			"support" = list(
				"空间折叠" = list(/datum/action/cooldown/spell/chrono/repel, /datum/action/cooldown/spell/chrono/attune),
				"时间编织" = list(/datum/action/cooldown/spell/chrono/freeze, /datum/action/cooldown/spell/chrono/delay),
			),
			"trailing" = list(/datum/action/cooldown/spell/chrono/stabilize, /datum/action/cooldown/spell/conjure_arcyne_ward/timeflow),
		)
	return list(
		"openers" = list(/datum/action/cooldown/spell/chrono/warden/echo, /datum/action/cooldown/spell/chrono/warden/needle, /datum/action/cooldown/spell/chrono/warden/weave),
		"main" = list(
			"弓之编织" = list(/datum/action/cooldown/spell/chrono/warden/singularity, /datum/action/cooldown/spell/chrono/warden/volley),
			"刃之编织" = list(/datum/action/cooldown/spell/chrono/warden/latecut, /datum/action/cooldown/spell/chrono/warden/blades),
		),
		"support" = list(
			"时空猎犬" = list(/datum/action/cooldown/spell/chrono/warden/hound, /datum/action/cooldown/chrono_hunt_command),
			"守卫召唤" = list(/datum/action/cooldown/spell/chrono/warden/summon, /datum/action/cooldown/spell/chrono/warden/guard),
			"空间折叠" = list(/datum/action/cooldown/spell/chrono/warden/tether, /datum/action/cooldown/spell/chrono/warden/mine, /datum/action/cooldown/spell/chrono/attune),
		),
		"trailing" = list(/datum/action/cooldown/spell/conjure_arcyne_ward/timeflow/warden, /datum/action/cooldown/spell/chrono/warden/passive/shot, /datum/action/cooldown/spell/chrono/warden/passive/slash),
	)

/proc/chrono_group_skill_label(list/paths)
	var/list/labels = list()
	for(var/datum/action/cooldown/path as anything in paths)
		labels += initial(path.name)
	return jointext(labels, "、")

/proc/chrono_respec_limit(kind)
	switch(kind)
		if("major")
			return 2
		if("minor")
			return 3
	return 0

/proc/chrono_respec_used(mob/living/carbon/human/H, kind)
	if(!ishuman(H))
		return 0
	switch(kind)
		if("major")
			return H.chrono_respec_major_buys || 0
		if("minor")
			return H.chrono_respec_minor_buys || 0
	return 0

/proc/chrono_respec_can_buy(mob/living/carbon/human/H, kind)
	var/limit = chrono_respec_limit(kind)
	return limit > 0 && chrono_respec_used(H, kind) < limit

/proc/chrono_respec_record_purchase(mob/living/carbon/human/H, kind)
	if(!ishuman(H))
		return FALSE
	switch(kind)
		if("major")
			H.chrono_respec_major_buys = (H.chrono_respec_major_buys || 0) + 1
			return TRUE
		if("minor")
			H.chrono_respec_minor_buys = (H.chrono_respec_minor_buys || 0) + 1
			return TRUE
	return FALSE

// 战斗追踪独立成 datum，避免与 core.dm 已注册的同一信号处理器冲突。
/datum/chrono_respec_tracker
	var/datum/component/chronomancy/comp
	var/mob/living/carbon/human/owner

/datum/chrono_respec_tracker/New(datum/component/chronomancy/C, mob/living/carbon/human/H)
	comp = C
	owner = H
	RegisterSignal(H, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_attacked))
	RegisterSignal(H, COMSIG_MOB_APPLY_DAMGE, PROC_REF(on_damaged))
	RegisterSignal(H, COMSIG_MOB_ITEM_ATTACK, PROC_REF(on_attack))
	RegisterSignal(H, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, PROC_REF(on_unarmed))
	RegisterSignal(H, COMSIG_MOB_CAST_SPELL, PROC_REF(on_cast))
	RegisterSignal(H, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved))

/datum/chrono_respec_tracker/proc/note_combat()
	if(QDELETED(owner) || QDELETED(comp))
		return
	owner.chrono_respec_last_combat = world.time
	comp.respec_note_combat()

/datum/chrono_respec_tracker/proc/on_attacked(datum/source, atom/attacker, damage)
	SIGNAL_HANDLER
	note_combat()

/datum/chrono_respec_tracker/proc/on_damaged(datum/source, damage, damagetype, def_zone)
	SIGNAL_HANDLER
	note_combat()

/datum/chrono_respec_tracker/proc/on_attack(datum/source, atom/target, mob/living/user, obj/item/weapon)
	SIGNAL_HANDLER
	note_combat()

/datum/chrono_respec_tracker/proc/on_unarmed(datum/source, atom/target, proximity)
	SIGNAL_HANDLER
	note_combat()

/datum/chrono_respec_tracker/proc/on_cast(datum/source, datum/spell, atom/cast_on)
	SIGNAL_HANDLER
	note_combat()

/datum/chrono_respec_tracker/proc/on_moved(datum/source, atom/old_loc, direction, forced)
	SIGNAL_HANDLER
	if(QDELETED(comp))
		return
	var/datum/chrono_respec_session/S = comp.respec_session
	if(S && S.channeling)
		S.interrupted = TRUE

/datum/chrono_respec_tracker/Destroy()
	if(owner)
		UnregisterSignal(owner, list(COMSIG_ATOM_WAS_ATTACKED, COMSIG_MOB_APPLY_DAMGE, COMSIG_MOB_ITEM_ATTACK, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, COMSIG_MOB_CAST_SPELL, COMSIG_MOVABLE_MOVED))
	comp = null
	owner = null
	return ..()

/datum/component/chronomancy/Destroy(force = FALSE, silent = FALSE)
	respec_cleanup_tracker()
	if(respec_session)
		respec_session.comp = null
		respec_session.user = null
		respec_session.page = null
		respec_session = null
	return ..()

/datum/component/chronomancy/proc/respec_init_tracker()
	if(respec_tracker || QDELETED(src) || !ishuman(parent))
		return
	var/mob/living/carbon/human/H = parent
	respec_tracker = new /datum/chrono_respec_tracker(src, H)

/datum/component/chronomancy/proc/respec_cleanup_tracker()
	if(!respec_tracker)
		return
	var/datum/chrono_respec_tracker/T = respec_tracker
	respec_tracker = null
	if(!QDELETED(T))
		qdel(T)

/datum/component/chronomancy/proc/respec_note_combat()
	if(respec_session)
		respec_session.interrupted = TRUE

/datum/component/chronomancy/proc/respec_resolve_groups()
	var/list/config = chrono_class_config(mage)
	var/major = respec_major
	var/minor = respec_minor
	if(!major || !(major in config["main"]) || !minor || !(minor in config["support"]))
		var/list/parts = istext(specialty) ? splittext(specialty, " / ") : list()
		if(length(parts) >= 2)
			if((!major || !(major in config["main"])) && (parts[1] in config["main"]))
				major = parts[1]
			if((!minor || !(minor in config["support"])) && (parts[2] in config["support"]))
				minor = parts[2]
	if(!major || !(major in config["main"]))
		major = null
	if(!minor || !(minor in config["support"]))
		minor = null
	return list(major, minor)

/datum/component/chronomancy/proc/respec_out_of_combat(mob/living/carbon/human/H, feedback = TRUE)
	var/now = world.time
	var/combat_end = max(H.in_combat_until || 0, H.chrono_respec_last_combat || 0)
	if(combat_end && now < combat_end + 30 SECONDS)
		if(feedback)
			var/left = max(0, combat_end + 30 SECONDS - now)
			to_chat(H, span_warning("你需要脱离战斗至少三十秒才能校订时序（还需约 [round(left / 10, 0.1)] 秒）。"))
		return FALSE
	return TRUE

/datum/component/chronomancy/proc/respec_casting_busy(mob/living/carbon/human/H)
	if(H.channeling_spell)
		return TRUE
	if(H.client?.charging)
		return TRUE
	for(var/datum/action/A in H.actions)
		if(!istype(A, /datum/action/cooldown/spell))
			continue
		var/datum/action/cooldown/spell/S = A
		if(S.currently_charging || S.charged || S.charge_started_at)
			return TRUE
	return FALSE

/datum/component/chronomancy/proc/respec_ready(mob/living/carbon/human/H, obj/item/chrono_respec_page/page, feedback = TRUE, require_idle = TRUE)
	if(QDELETED(src) || QDELETED(H) || !ishuman(H))
		return FALSE
	if(H.stat != CONSCIOUS || H.incapacitated())
		if(feedback)
			to_chat(H, span_warning("你必须在清醒且能行动时校订时序。"))
		return FALSE
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		if(feedback)
			to_chat(H, span_warning("只有受零点圣域征召的时空守卫和时空法师能解读这页校订。"))
		return FALSE
	if(H.GetComponent(/datum/component/chronomancy) != src || hunt_disabled)
		if(feedback)
			to_chat(H, span_warning("你无法校订此时序。"))
		return FALSE
	if(!H.mind)
		if(feedback)
			to_chat(H, span_warning("你缺少足够的意识来校订时序。"))
		return FALSE
	if(page && (QDELETED(page) || !H.is_holding(page)))
		if(feedback)
			if(QDELETED(page))
				to_chat(H, span_warning("校订之页已经消失。"))
			else
				to_chat(H, span_warning("你需要将[page.name]持在手中才能使用。"))
		return FALSE
	if(require_idle && H.doing)
		if(feedback)
			to_chat(H, span_warning("你正在忙于其他事情。"))
		return FALSE
	if(respec_casting_busy(H))
		if(feedback)
			to_chat(H, span_warning("施法或蓄力期间无法校订时序。"))
		return FALSE
	if(!respec_out_of_combat(H, feedback))
		return FALSE
	return TRUE

/datum/component/chronomancy/proc/respec_still_valid(mob/living/carbon/human/H, obj/item/chrono_respec_page/page, datum/chrono_respec_session/session, feedback = TRUE, require_idle = TRUE)
	if(!session || session.comp != src || session.user != H || session.page != page)
		return FALSE
	if(!respec_ready(H, page, feedback, require_idle))
		return FALSE
	if(session.interrupted)
		if(feedback)
			to_chat(H, span_warning("校订被战斗打断了。"))
		return FALSE
	var/list/current = respec_resolve_groups()
	if(current[1] != session.old_major || current[2] != session.old_minor)
		if(feedback)
			to_chat(H, span_warning("你的时空专修已经发生变化，校订无法继续。"))
		return FALSE
	if(page.respec_kind != session.kind)
		return FALSE
	return TRUE

/datum/component/chronomancy/proc/respec_do_after_check(mob/living/carbon/human/H, obj/item/chrono_respec_page/page, datum/chrono_respec_session/session)
	return respec_still_valid(H, page, session, FALSE, FALSE)

/datum/component/chronomancy/proc/respec_apply_initial_cooldown(datum/action/A)
	if(!istype(A, /datum/action/cooldown))
		return
	var/datum/action/cooldown/CA = A
	if(CA.cooldown_time <= 0)
		return
	var/was_retrigger = CA.retrigger_after_cooldown
	CA.retrigger_after_cooldown = FALSE
	CA.StartCooldownSelf(CA.cooldown_time)
	CA.retrigger_after_cooldown = was_retrigger

/datum/component/chronomancy/proc/respec_default_insert_index(list/config, kind)
	var/mob/living/carbon/human/H = parent
	if(!H || !H.mind)
		return 1
	var/datum/mind/M = H.mind
	var/list/after_paths = list()
	after_paths |= config["openers"]
	if(kind == "minor" && respec_major && (respec_major in config["main"]))
		after_paths |= config["main"][respec_major]
	var/insert_after = 0
	for(var/i = 1 to length(M.spell_list))
		var/datum/entry = M.spell_list[i]
		if(istype(entry, /datum/action) && (entry.type in after_paths))
			insert_after = i
	if(insert_after)
		return insert_after + 1
	return length(M.spell_list) + 1

/datum/component/chronomancy/proc/respec_clean_material_residue(mob/living/carbon/human/H)
	for(var/obj/structure/time_wall/W in walls.Copy())
		walls -= W
		if(!QDELETED(W))
			qdel(W)
	for(var/obj/effect/chrono_dust/D in owned_crystal_dust.Copy())
		owned_crystal_dust -= D
		if(!QDELETED(D))
			qdel(D)
	sync_dust_focus()

/datum/component/chronomancy/proc/respec_clean_gravity_residue(mob/living/carbon/human/H)
	for(var/obj/effect/time_field/F in fields.Copy())
		if(QDELETED(F) || !F.well || F.maker != H)
			continue
		fields -= F
		qdel(F)

/datum/component/chronomancy/proc/respec_clean_warden_echo_residue(mob/living/carbon/human/H)
	for(var/obj/structure/time_echo/E in fields.Copy())
		fields -= E
		if(!QDELETED(E))
			qdel(E)

/datum/component/chronomancy/proc/respec_clean_spacefold_residue(mob/living/carbon/human/H)
	for(var/obj/structure/chrono_mine/M in fields.Copy())
		fields -= M
		if(!QDELETED(M))
			M.caster = null
			M.group = null
			qdel(M)
	for(var/obj/effect/time_field/F in fields.Copy())
		if(QDELETED(F) || !F.tethered)
			continue
		for(var/obj/structure/time_echo/E in echoes)
			if(E.tether == F)
				E.tether = null
		fields -= F
		qdel(F)
	clear_attunements()

/datum/component/chronomancy/proc/respec_clean_hound_residue(mob/living/carbon/human/H)
	for(var/mob/living/simple_animal/time_hound/D in dogs.Copy())
		dogs -= D
		if(!QDELETED(D))
			D.pack = null
			qdel(D)
	for(var/obj/structure/time_echo/E in echoes.Copy())
		if(E.chrono_hound_echo)
			take_echo(E)
	prey = null
	auto_prey = null
	recalled_attacker = null
	auto_recall_until = 0

/datum/component/chronomancy/proc/respec_clean_summon_residue(mob/living/carbon/human/H)
	for(var/obj/structure/time_echo/E in echoes.Copy())
		if(E.chrono_summoned)
			take_echo(E)

/datum/component/chronomancy/proc/respec_cleanup_route(kind, old_group)
	var/mob/living/carbon/human/H = parent
	if(!H || QDELETED(H))
		return
	if(kind == "major")
		if(mage)
			if(old_group == "物质操纵")
				respec_clean_material_residue(H)
			else if(old_group == "引力操纵")
				respec_clean_gravity_residue(H)
		else if(old_group == "弓之编织" || old_group == "刃之编织")
			respec_clean_warden_echo_residue(H)
	else
		switch(old_group)
			if("空间折叠")
				respec_clean_spacefold_residue(H)
			if("时空猎犬")
				respec_clean_hound_residue(H)
			if("守卫召唤")
				respec_clean_summon_residue(H)

/datum/component/chronomancy/proc/respec_place_new_actions(mob/living/carbon/human/H, list/new_actions, old_action_index, list/config, kind, old_minor)
	if(!H || !H.mind || !length(new_actions))
		return
	for(var/datum/action/A in new_actions)
		H.actions -= A
	var/target = old_action_index
	if(!target)
		var/list/anchor_paths = list()
		if(kind == "major" && old_minor && (old_minor in config["support"]))
			anchor_paths |= config["support"][old_minor]
		anchor_paths |= config["trailing"]
		for(var/i = 1 to length(H.actions))
			var/datum/action/A = H.actions[i]
			if(istype(A) && (A.type in anchor_paths))
				target = i
				break
	if(!target || target > length(H.actions) + 1)
		target = length(H.actions) + 1
	if(target < 1)
		target = 1
	for(var/k = length(new_actions), k >= 1, k--)
		H.actions.Insert(target, new_actions[k])
	refresh_pinned_actions()
	if(H.mind)
		H.mind.sync_spell_list_to_actions()
	H.update_action_buttons()

/datum/component/chronomancy/proc/respec_apply(mob/living/carbon/human/H, datum/chrono_respec_session/session)
	if(QDELETED(src) || !H || QDELETED(H) || !H.mind || !session)
		return FALSE
	var/list/config = chrono_class_config(mage)
	var/kind = session.kind
	var/old_group = kind == "major" ? session.old_major : session.old_minor
	var/new_group = session.new_group
	if(kind == "major")
		if(!(new_group in config["main"]) || !(old_group in config["main"]) || new_group == old_group)
			return FALSE
	else if(kind == "minor")
		if(!(new_group in config["support"]) || !(old_group in config["support"]) || new_group == old_group)
			return FALSE
	else
		return FALSE
	var/datum/mind/M = H.mind
	var/list/old_paths = kind == "major" ? config["main"][old_group] : config["support"][old_group]
	var/list/new_paths = kind == "major" ? config["main"][new_group] : config["support"][new_group]
	var/list/removed = list()
	var/insert_at = 0
	for(var/i = length(M.spell_list), i >= 1, i--)
		var/datum/entry = M.spell_list[i]
		if(!istype(entry, /datum/action))
			continue
		if(!(entry.type in old_paths))
			continue
		if(!insert_at || i < insert_at)
			insert_at = i
		M.spell_list -= entry
		removed += entry
	for(var/datum/action/A in H.actions.Copy())
		if(!(A.type in old_paths) || (A in removed))
			continue
		if(A in M.spell_list)
			var/list_index = M.spell_list.Find(A)
			if(list_index && (!insert_at || list_index < insert_at))
				insert_at = list_index
			M.spell_list -= A
		removed += A
	if(hound_command && (hound_command.type in old_paths) && !(hound_command in removed))
		removed += hound_command
	var/old_action_index = 0
	for(var/i = 1 to length(H.actions))
		if(H.actions[i] in removed)
			old_action_index = i
			break
	respec_cleanup_route(kind, old_group)
	for(var/datum/action/A in removed)
		if(A == hound_command)
			hound_command = null
		if(!QDELETED(A))
			qdel(A)
	if(primed && (QDELETED(primed) || (primed.type in old_paths)))
		disarm()
	if(!insert_at)
		insert_at = respec_default_insert_index(config, kind)
	if(insert_at < 1)
		insert_at = 1
	if(insert_at > length(M.spell_list) + 1)
		insert_at = length(M.spell_list) + 1
	var/list/new_actions = list()
	for(var/path in new_paths)
		if(path == /datum/action/cooldown/chrono_hunt_command)
			var/datum/action/cooldown/chrono_hunt_command/cmd = new
			hound_command = cmd
			cmd.Grant(H)
			respec_apply_initial_cooldown(cmd)
			new_actions += cmd
			continue
		var/datum/action/existing = null
		for(var/datum/action/cooldown/spell/S in M.spell_list)
			if(S.type == path)
				existing = S
				break
		if(existing)
			continue
		var/datum/action/cooldown/spell/new_spell = new path
		M.spell_list.Insert(insert_at, new_spell)
		insert_at++
		new_spell.Grant(H)
		respec_apply_initial_cooldown(new_spell)
		new_actions += new_spell
	var/new_major = kind == "major" ? new_group : session.old_major
	var/new_minor = kind == "minor" ? new_group : session.old_minor
	respec_major = new_major
	respec_minor = new_minor
	material_path = new_major == "物质操纵"
	hound_path = new_minor == "时空猎犬"
	specialty = "[new_major] / [new_minor]"
	respec_place_new_actions(H, new_actions, old_action_index, config, kind, session.old_minor)
	refresh_echo_brightness()
	sync_dust_focus()
	update_presence_statuses()
	sync_weapon_watch()
	for(var/datum/action/A in H.actions)
		if(istype(A, /datum/action/cooldown/spell/chrono) || istype(A, /datum/action/cooldown/spell/conjure_arcyne_ward/timeflow) || istype(A, /datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow) || istype(A, /datum/action/cooldown/chrono_hunt_command))
			A.build_all_button_icons()
	H.update_action_buttons()
	if(H.client?.stat_tab == "时空守卫" && H.client.stat_panel?.is_ready())
		H.client.stat_panel.send_message("chrono_status", H.get_chrono_status_items())
	return TRUE

/datum/component/chronomancy/proc/respec_run(mob/living/carbon/human/H, obj/item/chrono_respec_page/page, datum/chrono_respec_session/session)
	var/kind = session.kind
	var/old_group = kind == "major" ? session.old_major : session.old_minor
	var/list/config = chrono_class_config(mage)
	var/list/groups = kind == "major" ? config["main"] : config["support"]
	var/page_name = page.name
	var/list/options = list()
	for(var/g in groups)
		var/tag = g == old_group ? "【当前】" : ""
		options["[tag][g]（[chrono_group_skill_label(groups[g])]）"] = g
	var/title = kind == "major" ? "选择新的主修" : "选择新的辅修"
	var/choice = input(H, "[title]（当前：[old_group]）", "时序校订 · [page_name]", options) as null|anything in options
	if(!choice || !(choice in options))
		to_chat(H, span_notice("你合上了[page_name]，未作校订。"))
		return
	var/new_group = options[choice]
	if(!new_group || !(new_group in groups))
		return
	if(new_group == old_group)
		to_chat(H, span_notice("你仍选择了原路线「[old_group]」，[page_name]没有被消耗。"))
		return
	if(!respec_still_valid(H, page, session, TRUE, TRUE))
		return
	var/skill_list = chrono_group_skill_label(groups[new_group])
	var/confirm = alert(H, "确认将[title]从「[old_group]」改为「[new_group]」？\n技能：[skill_list]\n校订需要 [page.respec_time / 10] 秒；取消、移动或受击打断不会消耗页面。", "时序校订", "确认", "取消")
	if(confirm != "确认")
		to_chat(H, span_notice("你取消了时序校订，[page_name]没有被消耗。"))
		return
	if(!respec_still_valid(H, page, session, TRUE, TRUE))
		return
	session.new_group = new_group
	session.channeling = TRUE
	H.visible_message(span_notice("[H]展开[page_name]，凝神校订时序……"), span_notice("我开始校订[page_name]……"))
	playsound(get_turf(H), 'sound/items/book_page.ogg', 35, TRUE)
	var/finished = do_after(H, page.respec_time, needhand = TRUE, target = page, progress = TRUE, extra_checks = CALLBACK(src, TYPE_PROC_REF(/datum/component/chronomancy, respec_do_after_check), H, page, session), same_direction = FALSE, no_interrupt = FALSE, allow_movement = FALSE)
	session.channeling = FALSE
	if(!finished || !respec_still_valid(H, page, session, TRUE, FALSE))
		if(!QDELETED(H))
			if(QDELETED(page))
				to_chat(H, span_warning("校订被打断了，页面已经消失。"))
			else
				to_chat(H, span_warning("校订被打断了，[page_name]没有被消耗。"))
		return
	if(!(session.new_group in groups) || session.new_group == old_group)
		return
	if(!respec_apply(H, session))
		if(!QDELETED(H))
			if(QDELETED(page))
				to_chat(H, span_warning("时序校订未能完成。"))
			else
				to_chat(H, span_warning("时序校订未能完成，[page_name]没有被消耗。"))
		return
	playsound(get_turf(H), 'sound/magic/chime.ogg', 45, TRUE)
	to_chat(H, span_notice("时序校订完成。你的专修现为「[specialty]」。"))
	if(!QDELETED(page))
		qdel(page)

/proc/chrono_respec_use(mob/living/carbon/human/H, obj/item/chrono_respec_page/page)
	if(!ishuman(H) || QDELETED(H) || QDELETED(page))
		return
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C || QDELETED(C))
		to_chat(H, span_warning("你没有可校订的时空技艺。"))
		return
	if(C.respec_busy)
		to_chat(H, span_warning("你已经在进行另一项时序校订。"))
		return
	if(!page.respec_kind || !chrono_respec_limit(page.respec_kind))
		return
	if(!C.respec_ready(H, page, TRUE, TRUE))
		return
	var/list/current = C.respec_resolve_groups()
	var/old_major = current[1]
	var/old_minor = current[2]
	if(!old_major || !old_minor)
		to_chat(H, span_warning("你尚未完成主辅修选择，无法使用这页校订。"))
		return
	C.respec_busy = TRUE
	C.respec_init_tracker()
	var/datum/chrono_respec_session/session = new()
	session.comp = C
	session.user = H
	session.page = page
	session.kind = page.respec_kind
	session.old_major = old_major
	session.old_minor = old_minor
	C.respec_session = session
	C.respec_run(H, page, session)
	if(!QDELETED(C))
		if(C.respec_session == session)
			C.respec_session = null
		C.respec_busy = FALSE

/obj/item/chrono_respec_page
	name = "时序校订之页"
	desc = "记录着另一条时序道路的残页。持在手中自用，可在脱战后重新校订专修路线。"
	icon = 'modular_z121/spells/chronomancy/icons/revision_pages.dmi'
	icon_state = "major_page"
	w_class = WEIGHT_CLASS_TINY
	var/respec_kind = null
	var/respec_time = 0

/obj/item/chrono_respec_page/attack_self(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	chrono_respec_use(H, src)

/obj/item/chrono_respec_page/major
	name = "分歧之页"
	desc = "记录着另一条主修道路的分歧之页。持在手中自用，可重新校订主修组；需要脱战至少三十秒、未施法未蓄力且保持清醒，引导十秒，移动或受击会打断。取消或仍选原路线不会消耗。"
	icon_state = "major_page"
	respec_kind = "major"
	respec_time = 10 SECONDS

/obj/item/chrono_respec_page/minor
	name = "旁支之页"
	desc = "记录着另一条辅修道路的旁支之页。持在手中自用，可重新校订辅修组；需要脱战至少三十秒、未施法未蓄力且保持清醒，引导六秒，移动或受击会打断。取消或仍选原路线不会消耗。"
	icon_state = "minor_page"
	respec_kind = "minor"
	respec_time = 6 SECONDS
