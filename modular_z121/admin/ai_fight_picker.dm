#include "ai_fight_hostility.dm"

/client/var/datum/z121_fight_watch/z121_fight_watch

/client/proc/z121_ai_fight()
	set name = "AI代打"
	set category = "MOD"
	set desc = "启用近战代打，自动反击明确的敌人。再次使用可管理敌人列表或停止代打。"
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
	if(fighter.channeling_spell || fighter.atkswinging || fighter.is_swinging() || charging || active_mousedown_item || selected_target[1])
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
	var/combat_trigger
	var/opened_cmode = FALSE
	var/starting = FALSE
	var/retry_at = 0

/datum/z121_fight_watch/New(client/controller, mob/living/carbon/human/body)
	..()
	player = controller
	fighter = body
	player.z121_fight_watch = src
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
	to_chat(player, span_notice("AI代打待命。会自动应对明确攻击你或你主动攻击的目标。再次使用「AI代打」可管理敌人列表或停止代打，关闭战斗模式也会停止。"))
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
	if(player?.z121_fight_watch == src)
		player.z121_fight_watch = null
	enemies.Cut()
	designated.Cut()
	ignored.Cut()
	player = null
	fighter = null
	return ..()

/datum/z121_fight_watch/proc/has_enemy(mob/living/target)
	return !QDELETED(target) && (WEAKREF(target) in enemies)

/datum/z121_fight_watch/proc/forget_enemy(mob/living/target)
	var/datum/weakref/key = target?.weak_reference
	if(!key || !(key in enemies))
		return
	enemies -= key
	designated -= key
	UnregisterSignal(target, list(COMSIG_QDELETING, COMSIG_MOB_LOGOUT, COMSIG_MOB_DEATH))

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
	else if(key in ignored)
		return FALSE
	if(!(key in enemies))
		enemies[key] = "[target]"
		RegisterSignal(target, list(COMSIG_QDELETING, COMSIG_MOB_LOGOUT, COMSIG_MOB_DEATH), PROC_REF(opponent_lost))
		if(!player.z121_fight)
			combat_trigger = reason
	if(player.z121_fight && !player.z121_fight.finishing && !player.z121_fight.changing_focus)
		player.z121_fight.add_watch_enemy(target, outgoing)
	return TRUE

/datum/z121_fight_watch/process()
	if(!valid())
		stop(fighter?.cmode ? "身体或管理员权限已失效。" : "已关闭战斗模式。", FALSE)
		return PROCESS_KILL
	if(!length(enemies) || starting || world.time < retry_at || !z121_can_pilot(player, fighter, in_fight = TRUE))
		return
	var/datum/z121_ai_fight/fight = player.z121_fight
	if(!fight)
		if(!z121_fight_enemy_awake(fighter) || fighter.z121_combat_ai || fighter.atkswinging || fighter.is_swinging() || fighter.doing || fighter.channeling_spell || fighter.in_throw_mode || fighter.z121_dash || fighter.click_intercept || player.click_intercept || player.charging || player.active_mousedown_item || player.selected_target[1] || player.intended_direction || player.next_move_dir_add)
			return
	else if(fight.finishing || fight.changing_focus)
		return
	var/list/visible
	var/mob/living/nearest
	var/nearest_awake = FALSE
	for(var/datum/weakref/key as anything in enemies)
		var/mob/living/target = key.resolve()
		if(!target)
			enemies -= key
			designated -= key
			continue
		var/datum/z121_fight_foe/entry = fight?.foe_entry(target)
		if(entry && !entry.retired)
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
		if(!nearest || (awake && !nearest_awake) || (awake == nearest_awake && get_dist(fighter, target) < get_dist(fighter, nearest)))
			nearest = target
			nearest_awake = awake
	if(!nearest)
		return
	starting = TRUE
	var/datum/z121_ai_fight/session = new(player, fighter, nearest, selected = visible)
	starting = FALSE
	// 开场换握可能让出执行权。若正好接到管理员输入，回收还没注册调度的半场会话。
	if(!QDELETED(session) && !session.own_condition)
		session.finish("交战准备中断。")

/datum/z121_fight_watch/proc/menu()
	if(!valid())
		stop("当前控制已失效。", FALSE)
		return
	var/list/options = list("添加敌人", "停止代打")
	var/list/counts = list()
	for(var/datum/weakref/key as anything in enemies)
		var/mob/living/target = key.resolve()
		if(!target)
			continue
		var/state = player.z121_fight?.enemy == target ? "主攻" : ((key in designated) ? "指定" : "自动")
		var/label = "移除 · [enemies[key]]（[state]）"
		options[avoid_assoc_duplicate_keys(label, counts)] = key
	var/choice = tgui_input_list(fighter, "当前[player.z121_fight ? "交战中" : "待命"]，敌人 [length(enemies)] 名。移除后将忽略该目标，直到主动攻击或重新添加。", "AI代打 · 敌人列表", options)
	if(!choice || !valid())
		return
	if(choice == "停止代打")
		stop("已手动停止。")
		return
	if(choice == "添加敌人")
		if(player.rts_session || player.click_intercept || fighter.click_intercept)
			to_chat(player, span_warning("请先结束当前地图选取。"))
			return
		player.z121_fight?.yield_input()
		var/datum/rts_session/z121_fight_picker/picker = new(player)
		player.rts_session = picker
		if(!picker.setup_input(FALSE))
			qdel(picker)
			return
		START_PROCESSING(SSprocessing, picker)
		to_chat(player, span_notice("点选或框选要添加的敌人。再次使用「AI代打」可取消选取并返回列表。"))
		return
	var/datum/weakref/selected = options[choice]
	var/mob/living/removed = selected?.resolve()
	if(!has_enemy(removed))
		return
	ignored |= selected
	forget_enemy(removed)
	player.z121_fight?.remove_watch_enemy(removed)
	to_chat(player, span_notice("已从代打名单中移除该敌人。"))

/datum/rts_session/z121_fight_picker
	var/list/selected_enemies

/datum/rts_session/z121_fight_picker/is_active()
	return ..() && holder.z121_fight_watch?.valid() && holder.z121_fight_watch.fighter == body

/datum/rts_session/z121_fight_picker/mouse_down(atom/target, list/modifiers, button)
	if(!selected_enemies && button == LEFT_CLICK)
		return ..()

/datum/rts_session/z121_fight_picker/commit_selection(turf/start, turf/finish, atom/clicked, modifier)
	var/list/targets = list()
	if(start == finish && isliving(clicked))
		if(z121_fight_enemy_awake(clicked) && z121_fight_enemy_visible(body, clicked))
			targets += clicked
	else
		for(var/turf/tile as anything in block(start, finish))
			for(var/mob/living/candidate in tile)
				if(z121_fight_enemy_awake(candidate) && z121_fight_enemy_visible(body, candidate))
					targets += candidate
	if(!length(targets))
		to_chat(holder, span_warning("选区内没有可见且清醒的敌人，请重新点选或框选。"))
		return
	selected_enemies = targets
	// 等本次选取的 MouseUp 和 Click 都被拦下，再把地图输入交还给角色。
	addtimer(CALLBACK(src, PROC_REF(start_melee)), world.tick_lag)

/datum/rts_session/z121_fight_picker/proc/start_melee()
	if(QDELETED(src))
		return
	var/datum/z121_fight_watch/watch = is_active() ? holder.z121_fight_watch : null
	var/list/targets = selected_enemies
	qdel(src)
	if(!watch?.valid())
		return
	var/added = 0
	for(var/mob/living/candidate in targets)
		if(watch.notice_opponent(candidate, "管理员指定", TRUE))
			added++
	to_chat(watch.player, span_notice("已确认 [added] 名敌人，当前名单共 [length(watch.enemies)] 人。"))
