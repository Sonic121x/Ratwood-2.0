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
	return length(equipment) != length(gear) || length(using_copy) != length(gear) || attributes_changed()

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
	original_stats = list()
	for(var/id in MOBSTATS)
		original_stats[id] = clamp(round(body.get_stat(id)), 1, 20)
	original_skills = list()
	for(var/path in SSskills.all_skills)
		original_skills["[path]"] = clamp(z121_role_skill_base(body, path), SKILL_LEVEL_NONE, SKILL_LEVEL_LEGENDARY)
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
	var/list/slots = z121_practice_slots()
	var/list/stock = equipment_options()
	for(var/key in slots)
		var/slot = text2num(key)
		if(!(key in stock) && slot != SLOT_BELT && slot != SLOT_RING)
			continue
		var/obj/item/item = slot < 0 ? body.get_item_for_held_index(-slot) : body.get_item_by_slot(slot)
		if(QDELETED(item) || (item.item_flags & ABSTRACT) || istype(item, /obj/item/grabbing) || (race.mutanthands && istype(item, race.mutanthands)))
			continue
		var/datum/z121_mirror_gear/entry = new
		if(!entry.capture(item, slot, body))
			omissions += "[slots[key]]未复制，非战斗物品或没有安全的训练替身。"
			qdel(entry)
			continue
		// 训练组件会在装备时重新提高等级。避免将持械加成固化为卸装后仍存在的基础等级。
		if(slot < 0)
			var/datum/component/skill_blessed/blessing = item.GetComponent(/datum/component/skill_blessed)
			if(blessing && blessing.original_user == body && !isnull(blessing.original_skill) && (blessing.weapon_skill in SSskills.all_skills))
				original_skills["[blessing.weapon_skill]"] = clamp(blessing.original_skill, SKILL_LEVEL_NONE, SKILL_LEVEL_LEGENDARY)
		if(!(key in stock))
			extra_slots[key] = slots[key]
		gear[key] = entry
	restore_original()
	return validate_config()

/datum/z121_practice_config/combat_dummy/mirror/proc/restore_original()
	stats = original_stats.Copy()
	skills = original_skills.Copy()
	traits = original_traits.Copy()
	equipment = list()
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

/datum/z121_practice_config/combat_dummy/mirror/panel_data()
	. = ..()
	var/list/notes = omissions.Copy()
	var/list/display = equipment.Copy()
	var/list/slots = z121_practice_slots()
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
	for(var/key in using_copy)
		var/slot = text2num(key)
		if(slot >= 0)
			continue
		var/datum/z121_mirror_gear/entry = gear[key]
		var/obj/item/item = body.get_item_for_held_index(-slot)
		if(QDELETED(item) || !(item in duel.issued) || item.type != entry.item_path)
			return "镜像的手持装备发生变化，请重新配置。"
		. = entry.restore_grip(body, item)
		if(.)
			return
	body.active_hand_index = active_hand
	apply_stats(body)
	body.stamina = 0
	body.update_energy()
	body.energy = body.max_energy
	body.update_stamina()
	body.update_a_intents()
	body.regenerate_icons()
	return null
