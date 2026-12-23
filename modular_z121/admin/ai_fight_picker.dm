#include "ai_fight_hostility.dm"

/client/var/datum/z121_fight_watch/z121_fight_watch

/client/proc/z121_ai_fight()
	set name = "AI代打"
	set category = "MOD"
	set desc = "启用代打快捷栏并自动待命。再次使用可管理敌人名单。"
	if(!check_rights_for(src, R_ADMIN))
		return
	if(istype(rts_session, /datum/rts_session/z121_fight_picker))
		stop_rts()
	if(z121_fight_watch)
		z121_fight_watch.menu()
		return
	if(!z121_can_pilot(src, mob) || mob.z121_combat_ai)
		to_chat(src, span_warning("请使用自己能操控的清醒人形身体。"))
		return
	var/mob/living/carbon/human/fighter = mob
	if(fighter.channeling_spell || fighter.z121_attack_held() || fighter.is_swinging() || charging || active_mousedown_item || selected_target[1])
		to_chat(src, span_warning("请先结束当前攻击或施法，并松开鼠标。"))
		return
	if(rts_session)
		stop_rts()
	if(fighter.click_intercept || click_intercept)
		to_chat(src, span_warning("请先退出当前占用地图的工具或点选能力。"))
		return
	new /datum/z121_fight_watch(src, fighter)

/proc/z121_can_pilot(client/player, mob/living/carbon/human/fighter, in_fight = FALSE)
	if(!ishuman(fighter) || QDELETED(fighter) || !player || player.mob != fighter || fighter.client != player || !check_rights_for(player, R_ADMIN))
		return FALSE
	if(player.eye != fighter || fighter.focus != fighter || fighter.control_object || fighter.remote_control)
		return FALSE
	if(fighter.buckled && (!in_fight || !z121_fight_plain_seat(fighter)))
		return FALSE
	// 选敌仍须完全清醒。开战后这里只验证控制权，意识和胜负由当前会话分别检查。
	return isturf(fighter.loc) && (in_fight || (fighter.stat == CONSCIOUS && z121_fight_enemy_awake(fighter)))

/proc/z121_fight_enemy_awake(mob/living/enemy)
	return isliving(enemy) && !QDELETED(enemy) && enemy.stat < UNCONSCIOUS && !enemy.IsUnconscious() && !enemy.IsSleeping() && !HAS_TRAIT(enemy, TRAIT_DEATHCOMA)

/proc/z121_fight_enemy_visible(mob/living/fighter, mob/living/enemy)
	return enemy != fighter && isturf(enemy?.loc) && fighter.z == enemy.z && group_mindlink_visible(fighter, enemy)

// 待命控制器只绑定当前管理员及身体。每次交战有独立会话、战术记忆和复盘。
/datum/z121_fight_watch
	var/client/player
	var/mob/living/carbon/human/fighter
	var/list/enemies = list()
	var/list/designated = list()
	var/list/ignored = list()
	// 指定主攻与本场正在应对的敌人分开。紧急转火不能清除管理员的指令。
	var/datum/weakref/preferred_enemy
	var/sync_pending = FALSE
	var/menu_revision = 0
	var/combat_trigger
	var/opened_cmode = FALSE
	var/starting = FALSE
	var/retry_at = 0
	var/list/opening_paralysis
	var/recovery_reason
	var/start_problem
	var/retry_delay = 0

/datum/z121_fight_watch/New(client/controller, mob/living/carbon/human/body)
	..()
	player = controller
	fighter = body
	var/list/sources = body.status_traits?[TRAIT_PARALYSIS]
	opening_paralysis = sources?.Copy()
	player.z121_fight_watch = src
	listen_for_input()
	RegisterSignal(fighter, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING, COMSIG_MOB_DEATH), PROC_REF(body_lost))
	if(!fighter.cmode)
		opened_cmode = TRUE
		fighter.toggle_cmode()
	if(QDELETED(src))
		return
	if(!valid())
		stop("无法进入战斗模式。")
		return
	watch_attacks()
	START_PROCESSING(SSfastprocess, src)
	refresh_toolbar()
	to_chat(player, span_notice("AI代打待命。可用快捷栏指定主攻或管理敌人，再次使用「AI代打」查看名单。关闭战斗模式也会停止代打。"))
	log_admin("[key_name(player)] 启用 AI代打。")

/datum/z121_fight_watch/proc/valid()
	if(QDELETED(src) || player?.z121_fight_watch != src || QDELETED(fighter) || player.mob != fighter || fighter.client != player)
		return FALSE
	return fighter.stat != DEAD && fighter.cmode && check_rights_for(player, R_ADMIN) && !fighter.control_object && !fighter.remote_control

/datum/z121_fight_watch/proc/body_lost()
	SIGNAL_HANDLER
	stop(fighter?.stat == DEAD ? "自身已死亡。" : "原身体已失效。", FALSE)

/datum/z121_fight_watch/proc/stop(reason, restore_mode = TRUE)
	if(QDELETED(src))
		return
	if(player?.z121_fight_watch == src)
		player.z121_fight_watch = null
		if(istype(player.rts_session, /datum/rts_session/z121_fight_picker))
			player.stop_rts()
		if(player.z121_fight && player.z121_fight.fighter == fighter)
			player.z121_fight.finish(reason)
		else
			to_chat(player, span_notice("AI代打已停止。[reason]"))
		if(restore_mode && opened_cmode && !QDELETED(fighter) && fighter.client == player && player.mob == fighter && fighter.cmode)
			INVOKE_ASYNC(fighter, TYPE_VERB_REF(/mob, toggle_cmode))
	qdel(src)

/datum/z121_fight_watch/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	stop_listening()
	clear_toolbar()
	if(player?.z121_fight_watch == src)
		if(istype(player.rts_session, /datum/rts_session/z121_fight_picker))
			player.stop_rts()
		player.z121_fight_watch = null
	preferred_enemy = null
	enemies.Cut()
	designated.Cut()
	ignored.Cut()
	player = null
	fighter = null
	return ..()

/datum/z121_fight_watch/proc/has_enemy(mob/living/target)
	return !QDELETED(target) && (WEAKREF(target) in enemies)

/datum/z121_fight_watch/proc/focus_target()
	if(preferred_enemy && (preferred_enemy in enemies))
		return preferred_enemy.resolve()

/datum/z121_fight_watch/proc/forget_enemy(mob/living/target)
	var/datum/weakref/key = target?.weak_reference
	if(!key || !(key in enemies))
		return
	clear_entry(key)
	UnregisterSignal(target, list(COMSIG_QDELETING, COMSIG_MOB_LOGOUT, COMSIG_MOB_DEATH))

/datum/z121_fight_watch/proc/clear_entry(datum/weakref/key)
	enemies -= key
	designated -= key
	if(preferred_enemy == key)
		preferred_enemy = null

/datum/z121_fight_watch/proc/opponent_lost(mob/living/target)
	SIGNAL_HANDLER
	// 正式会话另有死亡、离场回执，不能在伤害信号中提前切换主目标。
	forget_enemy(target)

// 信号栈内仅登记可见敌人。待机时在下一轮再开战，避免打断正在结算的手动攻击。
/datum/z121_fight_watch/proc/notice_opponent(mob/living/target, reason, outgoing = FALSE)
	if(!valid() || !z121_fight_enemy_awake(target) || !z121_fight_enemy_visible(fighter, target) || target.looks_dead())
		return FALSE
	var/datum/weakref/key = WEAKREF(target)
	if(outgoing)
		ignored -= key
		designated |= key
		if(start_problem)
			retry_at = 0
	else if(key in ignored)
		return FALSE
	if(!(key in enemies))
		enemies[key] = "[target]"
		RegisterSignal(target, list(COMSIG_QDELETING, COMSIG_MOB_LOGOUT, COMSIG_MOB_DEATH), PROC_REF(opponent_lost))
		if(!player.z121_fight)
			combat_trigger = reason
	if(player.z121_fight)
		if(allows_actions() && !player.z121_fight.finishing && !player.z121_fight.changing_focus)
			player.z121_fight.add_watch_enemy(target, outgoing)
		else
			sync_pending = TRUE
	return TRUE

// 只在待命、准备交战及结算时检查。已开战的短晕继续在原会话等待，不能另开一场。
/datum/z121_fight_watch/proc/wait_for_body()
	var/reason = z121_fight_body_loss(fighter, opening_paralysis)
	if(!reason && !z121_fight_enemy_awake(fighter))
		reason = "等待清醒"
	if(reason)
		recovery_reason = reason
		return TRUE
	if(recovery_reason)
		recovery_reason = null
		if(length(enemies))
			combat_trigger = "身体恢复后重新接战"
		retry_at = 0
		retry_delay = 0
	return FALSE

// 准备过程可能因换握让出执行权。失败只提示一次，连续失败放慢复核，成功开场再清零。
/datum/z121_fight_watch/proc/end_encounter(reason, started)
	if(!valid())
		return TRUE
	if(started)
		retry_at = world.time + world.tick_lag
		wait_for_body()
		return TRUE
	var/notify = start_problem != reason
	start_problem = reason
	retry_delay = notify ? 1 SECONDS : clamp(retry_delay * 2, 1 SECONDS, 8 SECONDS)
	retry_at = world.time + retry_delay
	return notify

/datum/z121_fight_watch/process()
	if(!valid())
		stop(fighter?.cmode ? "身体或管理员权限已失效。" : "已关闭战斗模式。", FALSE)
		return PROCESS_KILL
	update_controls()
	if(QDELETED(src))
		return PROCESS_KILL
	var/datum/rts_session/z121_fight_picker/picker = player.rts_session
	if(istype(picker))
		picker.refresh_preview()
	if(paused)
		// 假死没有统一的死亡信号。只有亲眼看见时才清除，避免恢复后追击已经失效的目标。
		for(var/datum/weakref/key as anything in enemies)
			var/mob/living/target = key.resolve()
			if(!target)
				clear_entry(key)
			else if(z121_fight_enemy_visible(fighter, target) && (target.looks_dead() || HAS_TRAIT(target, TRAIT_DEATHCOMA)))
				forget_enemy(target)
				player.z121_fight?.remove_watch_enemy(target)
		return
	if(starting || (!length(enemies) && !recovery_reason) || !allows_actions() || !z121_can_pilot(player, fighter, in_fight = TRUE))
		return
	var/datum/z121_ai_fight/fight = player.z121_fight
	if(!fight && wait_for_body())
		return
	if(!length(enemies) || world.time < retry_at)
		return
	if(!fight)
		if(fighter.z121_combat_ai || fighter.z121_attack_held() || fighter.is_swinging() || fighter.doing)
			return
	else if(fight.finishing || fight.changing_focus)
		return
	sync_opponents(fight)

// 恢复时若战斗的唤醒早于待命调度，先合并暂停期间记下的新敌人，再判断是否结束本场。
/datum/z121_fight_watch/proc/sync_opponents(datum/z121_ai_fight/fight)
	sync_pending = FALSE
	var/list/visible
	var/mob/living/nearest
	var/nearest_awake = FALSE
	for(var/datum/weakref/key as anything in enemies)
		var/mob/living/target = key.resolve()
		if(!target)
			clear_entry(key)
			continue
		var/datum/z121_fight_foe/entry = fight?.foe_entry(target)
		if(entry && !entry.retired)
			if(key in designated)
				entry.selected = TRUE
			continue
		if(!z121_fight_enemy_visible(fighter, target))
			continue
		// 入列时已核对过交战资格。手动首击可能在待命调度接手前击倒对手。
		if(target.stat == DEAD || target.looks_dead() || HAS_TRAIT(target, TRAIT_DEATHCOMA))
			forget_enemy(target)
			continue
		if(fight)
			fight.add_watch_enemy(target, key in designated)
			continue
		LAZYADD(visible, target)
		var/awake = z121_fight_enemy_awake(target)
		// 同为清醒或同为失能时先看指定主攻，其次看距离。
		var/better = awake && !nearest_awake
		if(nearest && awake == nearest_awake && nearest.weak_reference != preferred_enemy)
			better = key == preferred_enemy || get_dist(fighter, target) < get_dist(fighter, nearest)
		if(!nearest || better)
			nearest = target
			nearest_awake = awake
	if(!nearest)
		return
	starting = TRUE
	var/datum/z121_ai_fight/session
	try
		session = new(player, fighter, nearest, selected = visible)
	catch(var/exception/error)
		starting = FALSE
		log_runtime("AI代打创建战斗会话失败：[error]")
		// 构造中可能换身或已注册调度，只清理本次创建且未启动的会话。
		if(QDELETED(src) || player?.z121_fight_watch != src)
			return
		session = player.z121_fight
		if(session && (session.fighter != fighter || session != fighter?.z121_combat_ai || (session.datum_flags & SSfastprocess.processing_flag)))
			return
		var/reason = "无法完成交战准备，稍后重新检查。"
		if(end_encounter(reason, FALSE))
			to_chat(player, span_warning(reason))
		if(session)
			session.recap_target = null
			qdel(session)
		return
	starting = FALSE
	// 开场换握可能让出执行权。若正好接到管理员输入，回收还没注册调度的半场会话。
	if(!QDELETED(session) && !session.own_condition)
		session.finish("交战准备中断。")

/datum/z121_fight_watch/proc/menu()
	if(!valid())
		stop("当前控制已失效。", FALSE)
		return
	var/revision = ++menu_revision
	var/list/options = list("添加敌人" = "add", "指定主攻" = "focus", "移除敌人" = "remove", "停止代打" = "stop")
	options[paused ? "恢复代打" : "暂停代打"] = "pause"
	var/list/counts = list()
	for(var/datum/weakref/key as anything in enemies)
		var/mob/living/target = key.resolve()
		if(!target)
			continue
		var/state = preferred_enemy == key ? "指定主攻" : ((key in designated) ? "指定" : "自动")
		if(player.z121_fight?.enemy == target)
			state += "，当前应对"
		var/label = "移除 · [enemies[key]]（[state]）"
		options[avoid_assoc_duplicate_keys(label, counts)] = key
	var/choice = tgui_input_list(fighter, "[control_label()]，敌人 [length(enemies)] 名。移除后将忽略该目标，直到主动攻击或重新添加。", "AI代打 · 敌人列表", options)
	if(!choice || !valid() || revision != menu_revision)
		return
	if(istext(options[choice]))
		command(options[choice])
		return
	var/datum/weakref/selected = options[choice]
	if(remove_enemy(selected?.resolve()))
		refresh_toolbar()
		to_chat(player, span_notice("已从代打名单中移除该敌人。"))

/datum/z121_fight_watch/proc/remove_enemy(mob/living/target)
	if(!has_enemy(target))
		return FALSE
	ignored |= WEAKREF(target)
	forget_enemy(target)
	player.z121_fight?.remove_watch_enemy(target)
	return TRUE

/datum/z121_fight_watch/proc/selection_label()
	var/datum/rts_session/z121_fight_picker/picker = player?.rts_session
	if(istype(picker))
		return picker.label

// 快捷栏、按键和名单共享入口。更换指令使旧选框、延迟提交和重叠角色弹窗立即失效。
/datum/z121_fight_watch/proc/command(action)
	if(!valid())
		return
	var/revision = ++menu_revision
	if(istype(player.rts_session, /datum/rts_session/z121_fight_picker))
		player.stop_rts()
	switch(action)
		if("stop")
			stop("已手动停止。")
			return
		if("pause")
			toggle_pause()
			return
		if("add", "focus", "remove")
			if(!z121_can_pilot(player, fighter))
				to_chat(player, span_warning("当前身体无法选敌。"))
				return
		else
			return
	if(player.rts_session || player.click_intercept || fighter.click_intercept)
		to_chat(player, span_warning("请先结束当前地图选取。"))
		return
	suspend_actions()
	if(!valid() || player.rts_session || revision != menu_revision)
		return
	var/datum/rts_session/z121_fight_picker/picker = new(player)
	player.rts_session = picker
	picker.action = action
	picker.label = action == "focus" ? "指定主攻" : (action == "remove" ? "移除敌人" : "添加敌人")
	if(!picker.setup_input(FALSE))
		qdel(picker)
		return
	START_PROCESSING(SSprocessing, picker)
	refresh_toolbar()
	to_chat(player, span_notice("正在[picker.label]。左键[action == "focus" ? "点选一人" : "点选或拖框"]，右键取消。"))

/datum/rts_session/z121_fight_picker
	var/action
	var/label
	var/committed = FALSE
	var/cancelled = FALSE
	var/list/markers = list()

/datum/rts_session/z121_fight_picker/is_active()
	return ..() && holder.z121_fight_watch?.valid() && holder.z121_fight_watch.fighter == body && z121_can_pilot(holder, body)

/datum/rts_session/z121_fight_picker/mouse_down(atom/target, list/modifiers, button)
	if(button == RIGHT_CLICK)
		reset_gesture()
		pressed_button = RIGHT_CLICK
		cancelled = TRUE
		return
	if(!cancelled && !committed && button == LEFT_CLICK)
		return ..()

/datum/rts_session/z121_fight_picker/mouse_up(atom/target, control, list/modifiers)
	if(pressed_button == RIGHT_CLICK)
		reset_gesture()
		// 让本次 Click 仍由选取器消耗，不能传给原生右键或怪物指挥。
		addtimer(CALLBACK(src, PROC_REF(cancel_selection)), world.tick_lag)
		return TRUE
	return ..()

/datum/rts_session/z121_fight_picker/proc/cancel_selection()
	if(!QDELETED(src))
		qdel(src)

/datum/rts_session/z121_fight_picker/proc/eligible(mob/living/target)
	if(!z121_fight_enemy_visible(body, target))
		return FALSE
	if(action == "remove")
		return holder.z121_fight_watch.has_enemy(target)
	return z121_fight_enemy_awake(target) && !target.looks_dead()

/datum/rts_session/z121_fight_picker/proc/candidates(turf/start, turf/finish)
	var/list/targets = list()
	if(action == "focus" && start != finish)
		return targets
	for(var/turf/tile as anything in block(start, finish))
		for(var/mob/living/candidate in tile)
			if(eligible(candidate))
				targets += candidate
	return targets

// 只在选框存在时更新。标记附着在已看见的地格上，避免跟随离开视野的角色。
/datum/rts_session/z121_fight_picker/proc/refresh_preview()
	if(!is_active())
		qdel(src)
		return
	if(!preview_end)
		return
	var/list/marked = list()
	for(var/mob/living/candidate as anything in candidates(selection_start, preview_end))
		var/turf/tile = candidate.loc
		marked[tile] = TRUE
		if(markers[tile])
			continue
		var/image/marker = image('modular_z121/rts/mark.dmi', tile, "plumbob")
		marker.plane = ABOVE_LIGHTING_PLANE
		marker.color = action == "remove" ? "#ff8090" : (action == "focus" ? "#ffda70" : "#8df8a1")
		marker.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		markers[tile] = marker
		holder.images += marker
	for(var/turf/tile as anything in markers)
		if(!marked[tile])
			holder.images -= markers[tile]
			markers -= tile

/datum/rts_session/z121_fight_picker/clear_preview()
	..()
	if(holder)
		for(var/turf/tile as anything in markers)
			holder.images -= markers[tile]
	markers.Cut()

/datum/rts_session/z121_fight_picker/draw_preview(turf/finish)
	if(finish == preview_end)
		return
	pressed_modifier = action == "remove" ? SHIFT_CLICKED : null
	..()
	refresh_preview()

/datum/rts_session/z121_fight_picker/commit_selection(turf/start, turf/finish, atom/clicked, modifier)
	if(cancelled || committed || !is_active())
		return
	committed = TRUE
	// 同格有多个可选角色时，即使直接点中了其中一个，也按重叠处理。
	var/list/targets = list()
	for(var/mob/living/target as anything in candidates(start, finish))
		targets += WEAKREF(target)
	addtimer(CALLBACK(src, PROC_REF(apply_selection), targets, start == finish && length(targets) > 1), world.tick_lag)

/datum/rts_session/z121_fight_picker/proc/apply_selection(list/targets, choose_one)
	if(cancelled || !is_active())
		return
	if(choose_one)
		var/list/options = list()
		var/list/counts = list()
		for(var/datum/weakref/key as anything in targets)
			var/mob/living/target = key.resolve()
			if(!QDELETED(target) && eligible(target))
				options[avoid_assoc_duplicate_keys("[target]", counts)] = key
		var/choice
		if(length(options))
			choice = tgui_input_list(body, "同一格有多个可选角色，请选择一人。", label, options)
		if(cancelled || !is_active())
			return
		if(!choice)
			qdel(src)
			return
		targets = list(options[choice])
	var/datum/z121_fight_watch/watch = holder.z121_fight_watch
	var/count = 0
	for(var/datum/weakref/key as anything in targets)
		var/mob/living/target = key.resolve()
		if(QDELETED(target) || !eligible(target))
			continue
		if(action == "remove")
			if(watch.remove_enemy(target))
				count++
		else if(watch.notice_opponent(target, "管理员指定", TRUE))
			if(action == "focus")
				watch.preferred_enemy = key
			count++
	var/message = count ? span_notice("[label]完成 [count] 人，当前名单共 [length(watch.enemies)] 人。") : span_warning("未选中符合条件的角色，名单未变。")
	qdel(src)
	if(!watch.valid())
		return
	to_chat(watch.player, message)
	watch.refresh_toolbar()
	var/datum/z121_ai_fight/fight = watch.player.z121_fight
	if(count && fight && watch.allows_actions())
		fight.last_group_scan = null
		fight.schedule_extra_turn(urgent = TRUE)
