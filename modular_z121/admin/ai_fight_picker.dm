// 与怪物指挥共用地图事件和私有选框，只复用选取手势。
/client/proc/z121_ai_fight()
	set name = "AI代打"
	set category = "MOD"
	set desc = "点选或框选敌人后，由近战 AI 操控当前身体。再次使用可取消。"
	if(!check_rights_for(src, R_ADMIN))
		return
	if(z121_fight)
		z121_fight.finish("已手动停止。")
		return
	if(istype(rts_session, /datum/rts_session/z121_fight_picker))
		stop_rts()
		to_chat(src, span_notice("已取消选择敌人。"))
		return
	if(!z121_can_pilot(src, mob))
		to_chat(src, span_warning("请使用自己能操控的清醒人形身体。"))
		return
	var/mob/living/carbon/human/fighter = mob
	if(fighter.channeling_spell || fighter.atkswinging || fighter.is_swinging() || charging || active_mousedown_item || selected_target[1])
		to_chat(src, span_warning("请先结束当前攻击或施法，并松开鼠标。"))
		return
	if(rts_session)
		stop_rts()
	var/datum/rts_session/z121_fight_picker/picker = new(src)
	rts_session = picker
	if(!picker.setup_input(FALSE))
		qdel(picker)
		return
	START_PROCESSING(SSprocessing, picker)
	to_chat(src, span_notice("左键点选敌人，或按住左键拖框。框内有多人时锁定离你最近的一人。再次使用「AI代打」可取消。"))

/proc/z121_can_pilot(client/player, mob/living/carbon/human/fighter, in_fight = FALSE)
	if(!ishuman(fighter) || QDELETED(fighter) || !player || player.mob != fighter || fighter.client != player || !check_rights_for(player, R_ADMIN))
		return FALSE
	if(player.eye != fighter || fighter.focus != fighter || fighter.control_object || fighter.remote_control || fighter.buckled)
		return FALSE
	// 选敌仍须完全清醒。战中的 SOFT_CRIT 会使本体倒地，但原生仍按有意识处理。
	return isturf(fighter.loc) && (in_fight || fighter.stat == CONSCIOUS) && z121_fight_enemy_awake(fighter)

/proc/z121_fight_enemy_awake(mob/living/enemy)
	return isliving(enemy) && !QDELETED(enemy) && enemy.stat < UNCONSCIOUS && !enemy.IsUnconscious() && !enemy.IsSleeping() && !HAS_TRAIT(enemy, TRAIT_DEATHCOMA)

/proc/z121_fight_enemy_visible(mob/living/fighter, mob/living/enemy)
	return enemy != fighter && isturf(enemy?.loc) && fighter.z == enemy.z && group_mindlink_visible(fighter, enemy)

/datum/rts_session/z121_fight_picker
	var/mob/living/selected_enemy

/datum/rts_session/z121_fight_picker/setup_input(command_hud = FALSE)
	var/datum/tool = holder.click_intercept
	if(tool)
		if(QDELETED(tool))
			holder.click_intercept = null
		else if(istype(tool, /datum/rts_session))
			var/datum/rts_session/old = tool
			if(old.holder == holder)
				qdel(old)
	if(holder.click_intercept)
		var/tool_name = "[holder.click_intercept.type]"
		if(istype(holder.click_intercept, /datum/buildmode))
			tool_name = "建造模式"
		else if(istype(holder.click_intercept, /datum/mass_direct_click_intercept))
			tool_name = "群体指挥"
		else if(istype(holder.click_intercept, /datum/z121_nest_panel))
			tool_name = "巢穴取样"
		to_chat(holder, span_warning("地图正在由「[tool_name]」使用，请先退出该工具再启动 AI代打。"))
		return FALSE

	var/mob/living/carbon/human/fighter = body
	var/datum/ability = fighter.click_intercept
	if(ability)
		if(QDELETED(ability))
			fighter.click_intercept = null
		else if(istype(ability, /datum/action/cooldown))
			var/datum/action/cooldown/action = ability
			if(istype(action, /datum/action/cooldown/spell))
				var/datum/action/cooldown/spell/spell = action
				if(spell.currently_charging || spell.charged)
					to_chat(holder, span_warning("请先释放或取消正在蓄力的「[spell.name]」。"))
					return FALSE
			if(action.owner == fighter)
				action.unset_click_ability(fighter, refund_cooldown = TRUE)
		else if(istype(ability, /obj/effect/proc_holder))
			var/obj/effect/proc_holder/legacy = ability
			if(legacy.ranged_ability_user == fighter)
				legacy.deactivate(fighter)
		else if(istype(ability, /datum/action/innate))
			var/datum/action/innate/action = ability
			if(action.owner == fighter)
				action.unset_ranged_ability(fighter, action.disable_text)
				action.build_all_button_icons(UPDATE_BUTTON_STATUS)
	if(QDELETED(src) || holder?.rts_session != src || !z121_can_pilot(holder, fighter))
		return FALSE
	if(fighter.click_intercept)
		to_chat(holder, span_warning("请先取消当前角色的点选能力（[fighter.click_intercept.type]），再启动 AI代打。"))
		return FALSE
	return ..()

/datum/rts_session/z121_fight_picker/is_active()
	return ..() && z121_can_pilot(holder, body)

/datum/rts_session/z121_fight_picker/mouse_down(atom/target, list/modifiers, button)
	if(!selected_enemy && button == LEFT_CLICK)
		return ..()

/datum/rts_session/z121_fight_picker/commit_selection(turf/start, turf/finish, atom/clicked, modifier)
	var/mob/living/enemy
	if(start == finish && isliving(clicked))
		if(z121_fight_enemy_awake(clicked) && z121_fight_enemy_visible(body, clicked))
			enemy = clicked
	else
		var/nearest = INFINITY
		for(var/turf/tile as anything in block(start, finish))
			var/distance = get_dist(body, tile)
			if(distance >= nearest)
				continue
			for(var/mob/living/candidate in tile)
				if(z121_fight_enemy_awake(candidate) && z121_fight_enemy_visible(body, candidate))
					enemy = candidate
					nearest = distance
					break
	if(!enemy)
		to_chat(holder, span_warning("选区内没有可见且清醒的敌人，请重新点选或框选。"))
		return
	selected_enemy = enemy
	// 等本次选取的 MouseUp 和 Click 都被拦下，再把地图输入交还给角色。
	addtimer(CALLBACK(src, PROC_REF(start_melee)), world.tick_lag)

/datum/rts_session/z121_fight_picker/proc/start_melee()
	if(QDELETED(src))
		return
	var/mob/living/enemy = selected_enemy
	if(!is_active() || !z121_fight_enemy_awake(enemy) || !z121_fight_enemy_visible(body, enemy))
		to_chat(holder, span_notice("已取消代打，或目标已失效。"))
		qdel(src)
		return
	var/client/player = holder
	var/mob/living/carbon/human/fighter = body
	qdel(src)
	if(!player.z121_fight && z121_can_pilot(player, fighter))
		new /datum/z121_ai_fight(player, fighter, enemy)
