//AKA cryosleep.

/obj/structure/far_travel //Shamelessly jury-rigged from the way Fallout13 handles this.
	name = "远行"
	desc = "哪里都比这里好。\n(把你的角色拖到这里即可退出本轮！)"
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "fartravel"
	layer = BELOW_OBJ_LAYER
	density = FALSE
	anchored = TRUE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	var/in_use = FALSE

/obj/structure/far_travel/MouseDrop_T(atom/dropping, mob/user)
	. = ..()
	if(!isliving(user) || user.incapacitated())
		return //No ghosts or incapacitated folk allowed to do this.
	if(!ishuman(dropping))
		return //Only humans have job slots to be freed.
	if(in_use) // Someone's already going in.
		return
	var/mob/living/carbon/human/departing_mob = dropping
	var/datum/job/mob_job
	if(departing_mob != user && departing_mob.client)
		to_chat(user, "<span class='warning'>此人仍保有自由意志。是否离开本轮，应由他们自己决定。</span>")
		return
	if(departing_mob.stat == DEAD && !departing_mob.client) //died and respawned or disconnected, no free slots for far-traveling someone that already opened a slot
		to_chat(user, "<span class='warning'>此人早已死去并去了别处。他们已经离开了。</span>")
		return
	var/refund_notice = ""
	if(departing_mob == user)
		var/refund = departing_mob.mind?.get_spawn_triumph_refund(departing_mob)
		if(refund)
			refund_notice = "\n如果你在五分钟期限内完成离开，且没有取过任何藏匿物品，创建角色时花费的 [refund] 点凯旋将会退还。"
	if(alert("确定要[departing_mob == user ? "永久离开本轮" : "将此人送离本轮"]并腾出职业名额吗？[refund_notice]", "离开", "确认", "取消") != "确认")
		return
	if(user.incapacitated() || QDELETED(departing_mob) || (departing_mob != user && departing_mob.client) || get_dist(src, dropping) > 2 || get_dist(src, user) > 2)
		return //Things have changed since the alert happened.
	user.visible_message("<span class='warning'>[user][departing_mob == user ? "正试图离开[SSticker.realm_name]！" : "正试图送走[departing_mob]！"]</span>", "<span class='notice'>你[departing_mob == user ? "正试图离开[SSticker.realm_name]。" : "正试图送走[departing_mob]。"]</span>")
	in_use = TRUE
	if(!do_after(user, 50, target = src))
		in_use = FALSE
		return
	in_use = FALSE
	update_icon()
	var/dat = "[ADMIN_LOOKUPFLW(user)]在[AREACOORD(src)]送走了[departing_mob == user ? "自己" : departing_mob]，职业为[html_encode(departing_mob.get_role_title_override() || get_job_title_display(departing_mob.job) || "未知")]。一同移除的物品："
	if(departing_mob.mind)
		mob_job = SSjob.GetJob(departing_mob.mind.assigned_role)
		if(mob_job)
			mob_job.current_positions = max(0, mob_job.current_positions - 1)
			var/target_job = SSrole_class_handler.get_advclass_by_name(departing_mob.advjob)
			if(target_job)
				SSrole_class_handler.adjust_class_amount(target_job, -1)
	if(!length(departing_mob.contents))
		dat += "无。"
	else
		var/atom/movable/content = departing_mob.contents[1]
		dat += "[html_encode(content.name == initial(content.name) ? z121_game_catalog_display(content.type, content.name, TRUE) : content.name)]"
		for(var/i in 2 to length(departing_mob.contents))
			content = departing_mob.contents[i]
			dat += "、[html_encode(content.name == initial(content.name) ? z121_game_catalog_display(content.type, content.name, TRUE) : content.name)]"
		dat += "。"
	if(departing_mob.mind)
		departing_mob.mind.unknow_all_people()
		for(var/datum/mind/MF in get_minds())
			departing_mob.mind.become_unknown_to(MF)
		for(var/datum/bounty/removing_bounty in GLOB.head_bounties)
			if(removing_bounty.target == departing_mob.real_name)
				GLOB.head_bounties -= removing_bounty
	if(SSticker.rulermob == departing_mob)
		SSticker.rulermob = null
	if(SSticker.regentmob == departing_mob)
		SSticker.regentmob = null
	GLOB.chosen_names -= departing_mob.real_name
	if(!mob_job)
		LAZYREMOVE(GLOB.actors_list[SSjob.bitflag_to_department(WANDERERS, FALSE)], departing_mob.mobid)
	else
		LAZYREMOVE(GLOB.actors_list[SSjob.bitflag_to_department(mob_job.department_flag, mob_job.obsfuscated_job)], departing_mob.mobid)
	LAZYREMOVE(GLOB.roleplay_ads, departing_mob.mobid)
	message_admins(dat)
	log_admin(dat)
	if(departing_mob.stat == DEAD)
		departing_mob.visible_message("<span class='notice'>[user]把[departing_mob]的尸体送走了。现在这成了别人的麻烦。</span>")
	else
		departing_mob.visible_message("<span class='notice'>[departing_mob == user ? "出于自己的意愿，" : "在[user]的引导下，"][departing_mob]离开了[SSmapping.map_adjustment.realm_name]。</span>")
	if(departing_mob == user && departing_mob.client)
		departing_mob.mind?.refund_spawn_triumphs(departing_mob)
	departing_mob.far_travel_cleanup(departing_mob.mind, departing_mob.ckey)
	if(departing_mob.client)
		// Move players to lobby/new_player so they can choose if they want to spectate. For potential latency reduction
		departing_mob.returntolobby()
	QDEL_NULL(departing_mob)

