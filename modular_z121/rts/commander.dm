// Ratwood adaptation of Superlagg's Gecko Herder PRO, ARF-SS13/coyote-bayou#5423.
// https://github.com/ARF-SS13/coyote-bayou/commit/f9e7ebc080b0d1df6ad8902fa73eb3a374f206e9
#define RTS_ROUND "本局授权"
#define RTS_PERSISTENT "持久授权"
#define RTS_REVOKE "撤销授权"
#define RTS_WHITELIST "data/rts_commander_whitelist.json"

SUBSYSTEM_DEF(rts)
	name = "怪物指挥"
	ss_flags = SS_NO_FIRE
	var/list/round_commanders = list()
	var/list/persistent_commanders = list()
	var/persistence_available = TRUE

/datum/controller/subsystem/rts/Initialize()
	if(fexists(RTS_WHITELIST))
		var/list/saved = safe_json_decode(file2text(RTS_WHITELIST))
		if(islist(saved))
			for(var/account in saved)
				if(istext(account) && ckey(account))
					persistent_commanders |= ckey(account)
		else
			persistence_available = FALSE
			log_admin("怪物指挥持久授权名单读取失败，请检查 [RTS_WHITELIST]。")
	RegisterSignal(SSdcs, COMSIG_GLOB_PLAYER_LOGIN, PROC_REF(on_login))
	for(var/client/player as anything in GLOB.clients)
		player.refresh_rts_access()
	return SS_INIT_SUCCESS

/datum/controller/subsystem/rts/proc/on_login(datum/source, mob/player)
	SIGNAL_HANDLER
	player.client?.refresh_rts_access()

/client/var/datum/rts_session/rts_session
/client/var/atom/movable/screen/rts_toggle/rts_button
/datum/preferences/var/hide_rts_button = FALSE

/datum/controller/subsystem/rts/proc/has_commander_grant(account)
	return (account in round_commanders) || (account in persistent_commanders)

/client/proc/can_command_monsters()
	if(!mob || (!isliving(mob) && !isobserver(mob)))
		return FALSE
	if(check_rights_for(src, R_ADMIN))
		return TRUE
	return isobserver(mob) && SSrts.has_commander_grant(ckey)

// Only the bits added by this ghost's own grant are private to its viewpoint.
/mob/dead/observer/var/rts_added_sight = NONE

/mob/dead/observer/proc/update_rts_sight()
	if(isobserver(observetarget))
		var/mob/dead/observer/watched_ghost = observetarget
		sight &= ~watched_ghost.rts_added_sight
	else if(!observetarget)
		sight &= ~rts_added_sight
	rts_added_sight = NONE
	if(type != /mob/dead/observer/rogue && type != /mob/dead/observer/rogue/nodraw)
		return
	if(client && SSrts.has_commander_grant(client.ckey))
		rts_added_sight = (SEE_TURFS | SEE_MOBS | SEE_OBJS) & ~sight
		sight |= rts_added_sight

/client/proc/refresh_rts_access()
	if(prefs && istype(mob, /mob/dead/observer/rogue))
		mob.update_sight()
	if(can_command_monsters())
		if(!(/client/proc/toggle_rts in verbs))
			add_verb(src, list(/client/proc/toggle_rts, /client/proc/toggle_rts_button_visibility))
		if(!rts_button)
			rts_button = new
		restore_rts_hud()
	else
		stop_rts()
		if(/client/proc/toggle_rts in verbs)
			remove_verb(src, list(/client/proc/toggle_rts, /client/proc/toggle_rts_button_visibility))
		if(rts_button)
			screen -= rts_button
			QDEL_NULL(rts_button)

/client/proc/restore_rts_hud()
	// show_hud 此时尚未设置新 HUD 样式。等重绘结束再核对，且不依赖怪物指挥按钮。
	if(z121_fight_watch)
		addtimer(CALLBACK(z121_fight_watch, TYPE_PROC_REF(/datum/z121_fight_watch, refresh_toolbar)), world.tick_lag, TIMER_UNIQUE)
	if(rts_button)
		if(prefs?.hide_rts_button)
			screen -= rts_button
		else
			screen |= rts_button
		rts_session?.refresh_input_hud()

/client/proc/toggle_rts_button_visibility()
	set name = "显示或收起指挥按钮"
	set category = "MOD"
	set desc = "切换屏幕上 CMDR 按钮的显示，并保存到账号偏好。"
	if(!prefs || !can_command_monsters())
		return
	prefs.hide_rts_button = !prefs.hide_rts_button
	restore_rts_hud()
	prefs.save_preferences()
	to_chat(src, span_notice(prefs.hide_rts_button ? "指挥按钮已收起。可在「MOD」分类中选择「显示或收起指挥按钮」恢复。" : "指挥按钮已显示。按住 Shift 并左键点击按钮即可收起。"))

/client/proc/toggle_rts()
	set name = "怪物指挥模式"
	set category = "MOD"
	if(rts_session)
		stop_rts()
		return
	if(!can_command_monsters())
		return
	rts_session = new(src)
	if(!rts_session.setup_input())
		stop_rts()
		return
	START_PROCESSING(SSprocessing, rts_session)

/client/proc/stop_rts()
	QDEL_NULL(rts_session)

/datum/rts_session
	var/client/holder
	var/mob/body
	var/list/ordered_units = list()

/datum/rts_session/New(client/player)
	..()
	holder = player
	body = player.mob
	RegisterSignal(body, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING), PROC_REF(on_body_lost))

/datum/rts_session/proc/is_active()
	return !QDELETED(src) && holder && holder.rts_session == src && holder.mob == body && body?.client == holder && holder.can_command_monsters() && holder.click_intercept == src && !body.click_intercept

/datum/rts_session/process()
	if(!is_active())
		qdel(src)
		return PROCESS_KILL
	prune_selection()

/datum/rts_session/proc/on_body_lost(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/datum/rts_session/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	if(body)
		UnregisterSignal(body, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING))
	cleanup_input()
	for(var/mob/living/unit as anything in ordered_units.Copy())
		unit.rts_cancel_move(src)
	ordered_units.Cut()
	if(holder?.rts_session == src)
		holder.rts_session = null
	holder = null
	body = null
	return ..()

/client/proc/manage_rts_commanders()
	set name = "管理怪物指挥授权"
	set category = "MOD"
	if(!check_rights_for(src, R_ADMIN))
		return
	var/list/choices = list("输入账号…" = "")
	for(var/account in SSrts.persistent_commanders)
		choices["[account]（持久）"] = account
	for(var/account in SSrts.round_commanders)
		choices["[account]（本局）"] = account
	var/choice = input(src, "选择要管理的指挥者，或输入 BYOND 账号。", "怪物指挥授权") as null|anything in choices
	if(isnull(choice))
		return
	var/account = choices[choice]
	if(!account)
		account = ckey(input(src, "输入 BYOND 账号（ckey）。", "怪物指挥授权") as null|text)
	if(!account)
		return
	var/scope = input(src, "设置 [account] 的指挥权限。获得授权的普通灵魂也能看见墙后的地形、生物和物件。", "怪物指挥授权") as null|anything in list(RTS_ROUND, RTS_PERSISTENT, RTS_REVOKE)
	if(!scope || !check_rights_for(src, R_ADMIN))
		return
	SSrts.change_access(src, account, scope)

/datum/controller/subsystem/rts/proc/change_access(client/admin, account, scope)
	if(IsAdminAdvancedProcCall() || !check_rights_for(admin, R_ADMIN) || !account || account != ckey(account) || !(scope in list(RTS_ROUND, RTS_PERSISTENT, RTS_REVOKE)))
		return
	var/was_persistent = (account in persistent_commanders)
	var/will_persist = scope == RTS_PERSISTENT
	if(!persistence_available && will_persist)
		to_chat(admin, span_warning("持久名单读取失败，请先修复 [RTS_WHITELIST] 并重启。"))
		return
	if(was_persistent != will_persist)
		var/list/updated = persistent_commanders.Copy()
		if(will_persist)
			updated |= account
		else
			updated -= account
		var/encoded = json_encode(updated)
		rustg_file_write(encoded, RTS_WHITELIST)
		if(file2text(RTS_WHITELIST) != encoded)
			to_chat(admin, span_warning("持久名单写入失败。"))
			log_admin("[key_name(admin)] 修改怪物指挥授权时写入 [RTS_WHITELIST] 失败。")
			return
		persistent_commanders = updated
	if(scope == RTS_ROUND)
		round_commanders |= account
	else
		round_commanders -= account
	log_admin("[key_name(admin)] 对 [account] 执行怪物指挥[scope]。")
	var/client/player = GLOB.directory[account]
	player?.refresh_rts_access()
	to_chat(admin, span_notice("[account] 的怪物指挥权限已更新：[scope]。"))
	if(player && player != admin)
		to_chat(player, span_notice("你的怪物指挥权限已更新：[scope]。"))

#undef RTS_ROUND
#undef RTS_PERSISTENT
#undef RTS_REVOKE
#undef RTS_WHITELIST
