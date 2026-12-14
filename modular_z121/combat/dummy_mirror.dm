// 镜像只属于这次连接的这个角色。切换流派时仅切换编辑对象，重新复制成功才替换旧快照。
/datum/z121_dummy_settings/proc/select_mirror(mob/living/carbon/human/user, recopy)
	if(mirror_config && mirror_owner?.resolve() != user)
		clear_mirror()
	if(!mirror_config || recopy)
		var/datum/z121_practice_config/combat_dummy/mirror/fresh = new
		var/error = fresh.copy_from(user)
		if(error)
			qdel(fresh)
			return error
		if(!mirror_config)
			mirror_owner = WEAKREF(user)
			RegisterSignal(user, list(COMSIG_MOB_LOGOUT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_QDELETING), PROC_REF(clear_mirror))
		else
			if(config == mirror_config)
				config = null
			QDEL_NULL(mirror_config)
		mirror_config = fresh
	config = mirror_config
	return null

/datum/z121_dummy_settings/proc/clear_mirror()
	SIGNAL_HANDLER
	var/mob/owner = mirror_owner?.resolve()
	if(owner)
		UnregisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_QDELETING))
	mirror_owner = null
	if(config == mirror_config)
		config = regular_config
	QDEL_NULL(mirror_config)

// 原始数据不保存来源角色、物品实例、容器内容或身份信息。装备快照按槽位只读复用。
/datum/z121_practice_config/combat_dummy/mirror
	preset = "mirror"
	tier = null
	var/race_path
	var/body_scale
	var/size_trait
	var/list/trait_choices
	var/list/gear = list()
	var/list/using_copy
	// 手动留空也必须锁定，不能仅根据 equipment 里是否有物品来判断。
	var/list/manual_slots = list()
	var/list/extra_slots = list()
	var/list/omissions = list()

/datum/z121_practice_config/combat_dummy/mirror/Destroy()
	for(var/key in gear)
		var/datum/z121_mirror_gear/entry = gear[key]
		qdel(entry)
	gear = null
	return ..()

/datum/z121_practice_config/combat_dummy/mirror/preset_name()
	return "镜像"

/datum/z121_practice_config/combat_dummy/mirror/is_customized()
	// 即使换成同类型的普通装备，也已丢失原快照的强化值。
	return length(manual_slots) || attributes_changed()

/datum/z121_practice_config/combat_dummy/mirror/editable_skills()
	return SSskills.all_skills

/datum/z121_practice_config/combat_dummy/mirror/editable_traits()
	return trait_choices

/datum/z121_practice_config/combat_dummy/mirror/proc/permanent(list/sources)
	var/static/list/allowed = list(JOB_TRAIT, ORIGIN_TRAIT, ROUNDSTART_TRAIT, INNATE_TRAIT, TRAIT_VIRTUE, ADVENTURER_TRAIT, TRAIT_GENERIC)
	for(var/source in sources)
		if(source in allowed)
			return TRUE
	return FALSE

/datum/z121_practice_config/combat_dummy/mirror/copy_from(mob/living/carbon/human/body)
	var/datum/species/race = body.dna?.species
	if(!race || !("[race.type]" in z121_practice_species()) || (!race.check_roundstart_eligible() && race.type != /datum/species/orc))
		return "当前形态无法安全生成同族镜像，请恢复可用的角色形态。"
	if(body.skills && body.skills.current != body)
		return "角色的技能尚未就绪，请稍后重新复制。"
	race_path = race.type
	body_scale = clamp(body.dna.current_body_size, BODY_SIZE_MIN, BODY_SIZE_MAX)
	species_id = "[race_path]"
	active_hand = body.active_hand_index
	original_skills = list()
	for(var/path in SSskills.all_skills)
		original_skills["[path]"] = clamp(z121_role_skill_base(body, path), SKILL_LEVEL_NONE, SKILL_LEVEL_LEGENDARY)
	// 工匠胸甲仅在已通晓对应技能且未满级时实际提高一级，穿戴副本时由原生流程重算。
	var/obj/item/clothing/suit/roguetown/armor/plate/ancient/artificer/plate = body.wear_armor
	if(istype(plate) && plate.active_item)
		var/training
		if(plate.mode == 1 && !plate.legendaryarcane)
			training = /datum/skill/magic/arcane
		if(plate.mode == 2 && !plate.legendaryathletics)
			training = /datum/skill/misc/athletics
		if(training && original_skills["[training]"])
			original_skills["[training]"]--
	// 种族固有特性由新身体生成。排除法术、临时状态、管理来源和种族禁用特性。
	trait_choices = allowed_traits | list(TRAIT_LONGSWORDSMAN, TRAIT_SABRIST, TRAIT_BARBARICFIGHTER,
		TRAIT_TAVERN_FIGHTER, TRAIT_STRONGKICK, TRAIT_CIVILIZEDBARBARIAN, TRAIT_BLOOD_RESISTANCE,
		TRAIT_CRITICAL_WEAKNESS, TRAIT_STEELHEARTED, TRAIT_LIGHT_STEP, TRAIT_BREADY, TRAIT_SHARPER_BLADES)
	trait_choices -= race.inherent_traits
	trait_choices -= race.banned_traits
	original_traits = list()
	for(var/id in trait_choices)
		if(permanent(body.status_traits?[id]))
			original_traits += id
	for(var/id in list(TRAIT_BIGGUY, TRAIT_PETITE))
		if(permanent(body.status_traits?[id]) && !(id in race.inherent_traits))
			size_trait = id
			break
	capture_gear(body)
	original_stats = base_attributes(body)
	restore_original()
	return validate_config()

/datum/z121_practice_config/combat_dummy/mirror/proc/capture_gear(mob/living/carbon/human/body)
	var/datum/species/race = body.dna.species
	var/list/slots = z121_practice_slots()
	var/list/stock = equipment_options()
	var/skip_belt = ("[SLOT_BELT]" in manual_slots) && !equipment["[SLOT_BELT]"]
	var/skip_pockets = ("[SLOT_PANTS]" in manual_slots) && !equipment["[SLOT_PANTS]"]
	for(var/key in slots)
		var/slot = text2num(key)
		if(key in manual_slots)
			continue
		var/obj/item/item = slot < 0 ? body.get_item_for_held_index(-slot) : body.get_item_by_slot(slot)
		if(QDELETED(item) || item.loc != body || (item.item_flags & ABSTRACT) || istype(item, /obj/item/grabbing) || (race.mutanthands && istype(item, race.mutanthands)))
			continue
		if((skip_belt && (slot == SLOT_BELT_L || slot == SLOT_BELT_R)) || (skip_pockets && (slot == SLOT_L_STORE || slot == SLOT_R_STORE)))
			omissions += "[slots[key]]未同步，配置已手动清空对应的穿戴槽。"
			continue
		// 即使本件装备无法生成训练替身，也不能把暂时的持械技能固化为基础技能。
		if(slot < 0 && original_skills)
			var/datum/component/skill_blessed/blessing = item.GetComponent(/datum/component/skill_blessed)
			if(blessing && blessing.original_user == body && !isnull(blessing.original_skill) && (blessing.weapon_skill in SSskills.all_skills))
				original_skills["[blessing.weapon_skill]"] = clamp(blessing.original_skill, SKILL_LEVEL_NONE, SKILL_LEVEL_LEGENDARY)
		var/datum/z121_mirror_gear/entry = new
		if(!entry.capture(item, slot, body))
			omissions += "[slots[key]]未复制，没有安全的训练替身。"
			qdel(entry)
			continue
		if(!(key in stock))
			extra_slots[key] = slots[key]
		gear[key] = entry
	if(body.glasses || body.s_store || body.back)
		omissions += "旧版眼部、外衣储物或背部槽位不支持安全穿戴，未复制。"

// 编辑稿与场次分离。只重新读取装备和持物手，不改动已保存的属性、技能、特性或手动装备。
/datum/z121_practice_config/combat_dummy/mirror/proc/for_round(datum/z121_practice_config/combat_dummy/mirror/saved, mob/living/carbon/human/body)
	if(QDELETED(saved) || !body.dna?.species || saved.race_path != body.dna.species.type)
		return "镜像角色或种族已变化，请重新复制。"
	race_path = saved.race_path
	species_id = saved.species_id
	body_scale = saved.body_scale
	size_trait = saved.size_trait
	trait_choices = saved.trait_choices.Copy()
	stats = saved.stats.Copy()
	skills = saved.skills.Copy()
	traits = saved.traits.Copy()
	active_hand = body.active_hand_index
	manual_slots = saved.manual_slots.Copy()
	for(var/key in manual_slots)
		if(saved.equipment[key])
			equipment[key] = saved.equipment[key]
	capture_gear(body)
	load_copies()
	return validate_config()

/datum/z121_practice_config/combat_dummy/mirror/proc/restore_original()
	stats = original_stats.Copy()
	skills = original_skills.Copy()
	traits = original_traits.Copy()
	equipment = list()
	manual_slots.Cut()
	load_copies()

/datum/z121_practice_config/combat_dummy/mirror/proc/load_copies()
	using_copy = list()
	for(var/key in gear)
		var/datum/z121_mirror_gear/entry = gear[key]
		equipment[key] = "[entry.item_path]"
		using_copy += key

/datum/z121_practice_config/combat_dummy/mirror/valid_preset()
	return preset == "mirror" && isnull(tier) && ispath(race_path, /datum/species) && species_id == "[race_path]"

/datum/z121_practice_config/combat_dummy/mirror/valid_item(slot)
	if(!(slot in using_copy))
		return ..()
	var/datum/z121_mirror_gear/entry = gear[slot]
	return entry && ispath(entry.item_path, /obj/item) && equipment[slot] == "[entry.item_path]"

/datum/z121_practice_config/combat_dummy/mirror/edit(action, list/params)
	if(action == "reset")
		restore_original()
		return null
	if(action != "equip" || !islist(params) || !istext(params["id"]))
		return ..()
	var/key = params["id"]
	if((key in extra_slots) && isnull(params["value"]))
		equipment -= key
	else
		. = ..()
		if(.)
			return
	// 换成同类型普通装备也会丢弃本槽的强化值。只能通过重置整份镜像取回。
	using_copy -= key
	manual_slots |= key

/datum/z121_practice_config/combat_dummy/mirror/panel_data()
	. = ..()
	var/list/notes = omissions.Copy()
	notes += "配置为基础属性。每次开战时按挑战者当时的剩余时间复制可独立生效的战斗增益。"
	var/list/display = equipment.Copy()
	var/list/slots = z121_practice_slots()
	for(var/key in manual_slots)
		notes += "[slots[key]] · [equipment[key] ? "手动指定" : "手动留空"]，不随开战更新。"
	for(var/key in using_copy)
		var/datum/z121_mirror_gear/entry = gear[key]
		display[key] = "mirror"
		.["labels"][key] = entry.label
		if(entry.note)
			notes += "[slots[key]] · [entry.note]"
		if(entry.two_handed && equipment[key == "-1" ? "-2" : "-1"])
			notes += "[slots[key]] · 另一只手已有装备，原双手握法无法使用。必须双手持用的武器需先清空另一只手。"
		else if(entry.alt_grip_type)
			notes += "[slots[key]] · 若替身、技能或特性不支持复制时的特殊握法，开局将使用常规握法。"
	.["equipment"] = display
	.["mirror"] = list("species" = z121_practice_species()[species_id], "size" = "[size_trait || "原生体型"] [round(body_scale * 100)]%",
		"hand" = active_hand == 1 ? "左手" : "右手", "slots" = extra_slots, "notes" = notes)

/datum/z121_practice_config/combat_dummy/mirror/prepare_item(obj/item/item, key, datum/z121_practice_round/duel)
	. = ..()
	if(. || !(key in using_copy))
		return
	var/datum/z121_mirror_gear/entry = gear[key]
	if(!entry || item.type != entry.item_path)
		return "训练替身与快照不符。"
	return entry.apply_to(item)

/datum/z121_practice_config/combat_dummy/mirror/prepare(datum/z121_practice_round/duel)
	var/mob/living/carbon/human/body = duel.pawn
	// 不沿用新生角色随机的轻度饥渴，避免倒计时里先被扣去意志。
	body.set_nutrition(NUTRITION_LEVEL_WELL_FED)
	body.set_hydration((HYDRATION_LEVEL_SMALLTHIRST + HYDRATION_LEVEL_HYDRATED) / 2)
	// 只取原生常驻缩放，不复制含临时法术、动画和倒地方向的 transform。
	body.dna.features["body_size"] = body_scale
	body.dna.update_body_size()
	if(size_trait && !HAS_TRAIT(body, size_trait))
		ADD_TRAIT(body, size_trait, "z121_practice")
		if(size_trait == TRAIT_PETITE)
			z121_apply_small_size_scale(body)
		else
			body.transform = body.transform.Scale(1.25, 1.25)
			body.transform = body.transform.Translate(0, 4)
			body.update_transform()
	. = ..()
	if(.)
		return
	return finish_gear(duel)

/datum/z121_practice_config/combat_dummy/mirror/proc/finish_gear(datum/z121_practice_round/duel, list/updated)
	var/mob/living/carbon/human/body = duel.pawn
	body.active_hand_index = active_hand
	var/list/slots = z121_practice_slots()
	for(var/key in equipment)
		var/slot = text2num(key)
		var/obj/item/item = duel.issued_slots[key]
		var/obj/item/actual = slot < 0 ? body.get_item_for_held_index(-slot) : body.get_item_by_slot(slot)
		if(QDELETED(item) || item != actual || item.loc != body || !(item in duel.issued) || "[item.type]" != equipment[key])
			return "镜像[slots[key]]的装备发生变化，请重新配置。"
		if(!(key in using_copy) || (updated && !(key in updated)))
			continue
		var/datum/z121_mirror_gear/entry = gear[key]
		entry.after_equip(body, item)
		if(slot < 0)
			. = entry.restore_grip(body, item)
			if(.)
				return
		var/datum/component/z121_item_stat_bonuses/bonus = item.GetComponent(/datum/component/z121_item_stat_bonuses)
		bonus?.refresh()
	body.stamina = 0
	body.updatehealth()
	body.update_energy()
	body.energy = body.max_energy
	body.update_stamina()
	body.update_move_intent_slowdown()
	body.update_a_intents()
	body.regenerate_icons()
	return null

// 只替换玩家在倒计时内实际改变的自动槽位。不重建身体，也不重复穿戴未变化的附魔装备。
/datum/z121_practice_round/combat_dummy/proc/sync_mirror_gear()
	if(settings.mirror_owner?.resolve() != target || !istype(settings.config, /datum/z121_practice_config/combat_dummy/mirror))
		return "无法确认原镜像角色。"
	var/datum/z121_practice_config/combat_dummy/mirror/fresh = new
	try
		. = fresh.for_round(round_mirror, target)
		if(!.)
			. = replace_mirror_slots(fresh)
	catch(var/exception/error)
		qdel(fresh)
		throw error
	if(.)
		qdel(fresh)
		return
	qdel(round_mirror)
	round_mirror = fresh

/datum/z121_practice_round/combat_dummy/proc/replace_mirror_slots(datum/z121_practice_config/combat_dummy/mirror/fresh)
	var/list/slots = z121_practice_slots()
	var/list/changed = list()
	synced_slots = list()
	for(var/key in (round_mirror.using_copy | fresh.using_copy))
		var/datum/z121_mirror_gear/before = round_mirror.gear[key]
		var/datum/z121_mirror_gear/after = fresh.gear[key]
		if(before && after && before.matches(after))
			continue
		changed += key
		synced_slots[slots[key]] = !before ? "新增" : (!after ? "清空" : "更新")
	pawn.active_hand_index = fresh.active_hand
	if(!("[SLOT_SHOES]" in changed) && !check_shoes())
		return "原鞋已失效。"
	if(!length(changed))
		return fresh.finish_gear(src, changed)
	var/list/refit = changed.Copy()
	// 原生卸腰带会把挂件丢在地上。先取下挂件，腰带换好后复用原实例。
	if("[SLOT_BELT]" in changed)
		refit |= list("[SLOT_BELT_L]", "[SLOT_BELT_R]")
	if("[SLOT_PANTS]" in changed)
		refit |= list("[SLOT_L_STORE]", "[SLOT_R_STORE]")
	if("[SLOT_SHOES]" in changed)
		if(!QDELETED(training_shoes))
			UnregisterSignal(training_shoes, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_BROKEN, COMSIG_QDELETING))
		training_shoes = null
		shoe_type = fresh.equipment["[SLOT_SHOES]"]
	for(var/i = length(slots), i >= 1, i--)
		var/key = slots[i]
		if(!(key in refit) || !round_mirror.equipment[key])
			continue
		var/obj/item/item = issued_slots[key]
		if(QDELETED(item) || !(item in issued) || item.loc != pawn || !pawn.temporarilyRemoveItemFromInventory(item, TRUE, FALSE))
			return "无法安全卸下[slots[key]]的旧装备。"
		if(key in changed)
			issued_slots -= key
			if(!QDELETED(item))
				release_contents(item)
				qdel(item)
	var/list/previous = issued.Copy()
	. = fresh.equip_items(src, refit)
	if(.)
		return
	. = fresh.finish_gear(src, refit)
	if(.)
		return
	secure_training_items(issued - previous)
	if(("[SLOT_SHOES]" in changed) && training_shoes)
		RegisterSignal(training_shoes, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_BROKEN, COMSIG_QDELETING), PROC_REF(log_shoe_loss))

#include "dummy_mirror_buffs.dm"
