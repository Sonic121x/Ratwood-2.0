/mob/living/carbon/human/proc/z121_role_draw()
	set name = "绘制献祭法阵"
	set category = "反派"
	if(z121_sling_blocks_ability(src))
		return
	var/datum/antagonist/custom/z121_generated/role = z121_current_role()
	var/turf/tile = loc
	if(!role || !length(role.config["rites"]) || stat != CONSCIOUS || !istype(tile, /turf/open))
		return
	if(locate(/obj/structure/ritualcircle) in tile)
		to_chat(src, span_warning("这里已有法阵。"))
		return
	visible_message(span_notice("[src]开始在地面勾画阵纹。"))
	if(!do_after(src, 3 SECONDS, target = tile) || loc != tile || stat != CONSCIOUS || z121_sling_blocks_ability(src) || z121_current_role() != role || (locate(/obj/structure/ritualcircle) in tile))
		return
	var/obj/structure/ritualcircle/sacrifice/z121_faction/circle = new(tile)
	circle.faction = role.custom_team
	circle.pattern = role.config["pattern"] || initial(circle.icon_state)
	circle.reset_rune_state()
	circle.name = "[circle.faction.name]的献祭法阵"

/obj/structure/ritualcircle/sacrifice/z121_faction
	name = "阵营献祭法阵"
	desc = "将祭品置于阵纹中心。本阵营掌握献祭技能的成员可以触碰阵纹，主持仪式。"
	var/datum/team/z121_custom/faction
	var/pattern = "psydon_chalky"

/obj/structure/ritualcircle/sacrifice/z121_faction/reset_rune_state()
	icon_state = pattern

/obj/structure/ritualcircle/sacrifice/z121_faction/valid_rite_user(mob/living/user, selection, datum/z121_sacrifice_session/session, check_cooldown = TRUE)
	if(!ishuman(user) || QDELETED(src) || !isturf(user.loc) || !user.client || user.stat != CONSCIOUS || !Adjacent(user) || z121_sling_blocks_ability(user, FALSE))
		return FALSE
	var/mob/living/carbon/human/body = user
	var/datum/antagonist/custom/z121_generated/role = body.z121_current_role()
	return role && role.custom_team == faction && length(role.config["rites"]) && (!user.z121_sacrifice_session || user.z121_sacrifice_session == session)

/obj/structure/ritualcircle/sacrifice/z121_faction/attack_hand(mob/living/user)
	if(!valid_rite_user(user))
		to_chat(user, span_warning("你现在无法主持此阵营的献祭。"))
		return
	var/mob/living/carbon/human/body = user
	var/datum/antagonist/custom/z121_generated/role = body.z121_current_role()
	var/list/choices = list()
	for(var/list/rite as anything in role.config["rites"])
		choices[rite["name"]] = rite
	var/key = tgui_input_list(body, "将祭品放在阵上，选择要主持的仪式。", name, choices)
	if(!key || !valid_rite_user(body) || role != body.z121_current_role())
		return
	var/datum/z121_sacrifice_session/faction/session = new(src, body, key)
	session.role = role
	try
		session.perform(choices[key])
	catch(var/exception/error)
		qdel(session)
		throw error
	qdel(session)

/datum/z121_sacrifice_session/faction
	var/datum/antagonist/custom/z121_generated/role
	var/list/parts = list()
	var/mob/living/carbon/human/victim
	var/datum/mind/victim_mind
	var/mode

/datum/z121_sacrifice_session/faction/proc/victim_ok(mob/living/carbon/human/body)
	if(!istype(body) || QDELETED(body) || body.loc != circle.loc || body == user)
		return FALSE
	var/datum/mind/identity = body.z121_offering_identity()
	var/datum/team/z121_custom/team = role.custom_team
	if(identity && ((identity in team.members) || (WEAKREF(identity) in team.offered_minds)))
		return FALSE
	return !(WEAKREF(body) in team.offered_minds) && ((body.stat == DEAD) == (mode == "corpse"))

/datum/z121_sacrifice_session/faction/proc/available(obj/item/item)
	if(istype(item, /obj/item/z121_fulu_paper))
		var/obj/item/z121_fulu_paper/paper = item
		return paper.quantity
	if(istype(item, /obj/item/z121_fulu))
		var/obj/item/z121_fulu/formula = item
		return formula.quantity
	if(istype(item, /obj/item/roguecoin))
		var/obj/item/roguecoin/coin = item
		return coin.quantity
	if(istype(item, /obj/item/natural/bundle))
		var/obj/item/natural/bundle/bundle = item
		return bundle.amount
	if(istype(item, /obj/item/construction/bundle))
		var/obj/item/construction/bundle/bundle = item
		return bundle.amount
	return 1

/datum/z121_sacrifice_session/faction/proc/collect(list/rows)
	for(var/list/row as anything in rows)
		var/needed = row["n"]
		var/path = text2path(row["id"])
		for(var/obj/item/item in circle.loc)
			if(QDELETED(item))
				continue
			var/unit = item.type
			if(istype(item, /obj/item/natural/bundle))
				var/obj/item/natural/bundle/bundle = item
				unit = bundle.stacktype
			else if(istype(item, /obj/item/construction/bundle))
				var/obj/item/construction/bundle/bundle = item
				unit = bundle.stacktype
			if(unit != path && item.type != path && !(istype(item, /obj/item/roguecoin) && istype(item, path)))
				continue
			var/take = min(needed, available(item) - (parts[item] || 0))
			if(take <= 0)
				continue
			parts[item] = (parts[item] || 0) + take
			needed -= take
			if(!needed)
				break
		if(needed)
			var/obj/item/missing = path
			to_chat(user, span_warning("阵上还缺 [needed] 份[initial(missing.name)]。"))
			return FALSE
	return TRUE

/datum/z121_sacrifice_session/faction/valid()
	if(!..() || QDELETED(role) || original_mind.has_antag_datum(/datum/antagonist/custom/z121_generated) != role)
		return FALSE
	if(victim && (!victim_ok(victim) || victim.z121_offering_identity() != victim_mind))
		return FALSE
	for(var/obj/item/item as anything in parts)
		if(QDELETED(item) || item.loc != circle.loc || available(item) < parts[item])
			return FALSE
	return TRUE

/datum/z121_sacrifice_session/faction/proc/watch(atom/movable/offering)
	RegisterSignal(offering, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING), PROC_REF(cancel))

/datum/z121_sacrifice_session/faction/Destroy()
	for(var/obj/item/item as anything in parts)
		UnregisterSignal(item, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	if(victim)
		UnregisterSignal(victim, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	parts = null
	victim = null
	victim_mind = null
	role = null
	return ..()

/datum/z121_sacrifice_session/faction/proc/perform(list/rite)
	mode = rite["mode"]
	if(mode == "item")
		if(!collect(rite["offerings"]))
			return
		for(var/obj/item/item as anything in parts)
			watch(item)
	else
		var/list/choices = list()
		for(var/mob/living/carbon/human/body in circle.loc)
			if(victim_ok(body))
				choices["[body.real_name]（[length(choices) + 1]）"] = body
		if(!length(choices))
			to_chat(user, span_warning("阵上没有符合条件且尚未被本阵营献祭过的角色。"))
			return
		var/key = tgui_input_list(user, mode == "lethal" ? "此仪式将导致目标死亡。" : "选择阵上的目标。", selection, choices)
		if(!key || !valid())
			return
		victim = choices[key]
		if(!victim_ok(victim))
			return
		victim_mind = victim.z121_offering_identity()
		watch(victim)
	var/list/rewards = list("abilities" = rite["abilities"], "skills" = list(), "add" = rite["traits"], "remove" = list())
	var/problem = z121_role_powers(user, rewards, list())
	if(problem)
		to_chat(user, span_warning(html_encode(problem)))
		return
	user.visible_message(span_warning("[user]开始主持「[html_encode(selection)]」。"))
	if(!circle.wait_for_rite(user, 10 SECONDS) || !valid())
		return
	problem = z121_role_powers(user, rewards, list())
	if(problem)
		to_chat(user, span_warning(html_encode(problem)))
		return
	var/datum/team/z121_custom/team = role.custom_team
	var/datum/objective/z121_faction_rite/goal = team.ritual_goals[json_encode(rite)]
	if(QDELETED(goal))
		return
	// 最终复核至扣除祭品、标记与记功之间没有输入或等待。
	if(victim)
		var/list/marks = list(WEAKREF(victim))
		if(victim_mind)
			marks += WEAKREF(victim_mind)
		team.offered_minds |= marks
		if(mode == "lethal")
			victim.death()
			if(victim.stat != DEAD)
				team.offered_minds -= marks
				to_chat(user, span_warning("目标抵抗了仪式。"))
				return
		else
			victim.visible_message(span_warning("一道献祭印记在[victim]身上浮现。"))
		if(!QDELETED(victim))
			victim.AddElement(/datum/element/z121_offering_mark)
		var/datum/objective/z121_sacrifice_target/designated = team.pending_sacrifice(victim_mind)
		if(designated)
			designated.completed = TRUE
			designated.update_explanation_text()
			to_chat(user, span_notice("阵营目标已完成：[designated.explanation_text]"))
	else
		for(var/obj/item/item as anything in parts)
			var/amount = parts[item]
			if(amount == available(item))
				qdel(item)
			else if(istype(item, /obj/item/roguecoin))
				var/obj/item/roguecoin/coin = item
				coin.set_quantity(coin.quantity - amount)
			else if(istype(item, /obj/item/z121_fulu_paper))
				var/obj/item/z121_fulu_paper/paper = item
				paper.use_sheets(amount)
			else if(istype(item, /obj/item/z121_fulu))
				var/obj/item/z121_fulu/formula = item
				formula.quantity -= amount
			else
				item.use(amount)
	goal.progress++
	goal.refresh()
	var/list/catalog = z121_role_catalog()
	var/list/delivered = list()
	for(var/list/row as anything in rite["stats"])
		var/stat = row["id"]
		var/amount = row["n"]
		z121_stat_delta(user, stat, amount)
		delivered += "[catalog["stats"][stat]] [amount > 0 ? "+" : ""][amount]"
	for(var/id in rite["traits"])
		ADD_TRAIT(user, id, "z121_sacrifice_reward")
		delivered += "特性：[catalog["traits"][id]]"
	if(length(rite["stats"]) || length(rite["traits"]))
		user.update_stamina()
		user.updatehealth()
	problem = z121_role_powers(user, rewards, list(), TRUE)
	if(problem)
		to_chat(user, span_warning(html_encode(problem)))
		log_admin("阵营 [team.name] 献祭能力奖励发放失败：[problem]")
	delivered += z121_role_deliver(user, rite["rewards"])
	to_chat(user, span_notice("献祭成功：[goal.explanation_text]。[delivered.Join("；")]"))
	log_admin("[key_name(user)] 在阵营 [team.name] ([REF(team)]) 完成 [goal.explanation_text]。[victim ? key_name(victim) : "物品献祭"]。奖励 [json_encode(rewards["abilities"])] [delivered.Join("；")]。")

/datum/element/z121_offering_mark/Attach(datum/target)
	. = ..()
	if(!ishuman(target))
		return ELEMENT_INCOMPATIBLE
	RegisterSignal(target, COMSIG_PARENT_EXAMINE, PROC_REF(show_mark), override = TRUE)

/datum/element/z121_offering_mark/Detach(datum/target)
	UnregisterSignal(target, COMSIG_PARENT_EXAMINE)
	return ..()

/datum/element/z121_offering_mark/proc/show_mark(datum/source, mob/viewer, list/lines)
	SIGNAL_HANDLER
	lines += span_warning("身上留着一道献祭印记。")
