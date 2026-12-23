// 镜像只属于这次连接的这个角色。切换流派时仅切换编辑对象，重新复制成功才替换旧快照。
/datum/z121_dummy_settings/proc/select_mirror(mob/living/carbon/human/user, recopy)
	if(mirror_config && mirror_owner?.resolve() != user)
		clear_mirror()
	if(!mirror_config || recopy)
		var/datum/z121_practice_config/combat_dummy/mirror/fresh = new
		var/error
		try
			error = fresh.copy_from(user)
		catch(var/exception/problem)
			log_runtime("战斗人偶读取镜像失败：[problem]")
			error = "无法读取角色镜像，原配置未更改。请检查装备后重新复制。"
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
	var/list/manual_stats = list()
	var/list/manual_skills = list()
	var/list/manual_traits = list()
	// 面板仍只接受 1～20。原身已有的溢出和小数只从服务器快照取值。
	var/list/base_offsets = list()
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
	return length(manual_slots) || length(manual_stats) || length(manual_skills) || length(manual_traits) || attributes_changed()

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
		TRAIT_CRITICAL_WEAKNESS, TRAIT_STEELHEARTED, TRAIT_LIGHT_STEP, TRAIT_BREADY, TRAIT_SHARPER_BLADES,
		TRAIT_NATURALARMOR, TRAIT_COMBAT_AWARE, TRAIT_MAGEARMOR, TRAIT_MAGEDEXTERITY,
		TRAIT_UNCAPPED_SPEED, TRAIT_SHATTER_WEAKNESS, TRAIT_HARDDISMEMBER, TRAIT_EASYDISMEMBER,
		TRAIT_IGNOREDAMAGESLOWDOWN, TRAIT_FIRE_RESIST)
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
	for(var/key in slots)
		var/slot = text2num(key)
		var/obj/item/item = slot < 0 ? body.get_item_for_held_index(-slot) : body.get_item_by_slot(slot)
		if(QDELETED(item) || item.loc != body || (item.item_flags & ABSTRACT) || istype(item, /obj/item/grabbing) || (race.mutanthands && istype(item, race.mutanthands)))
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

// 先还原玩家的裸身值，再套用逐项修改。即使手动留空，也必须先剥离玩家穿戴该件装备的加成。
/datum/z121_practice_config/combat_dummy/mirror/proc/for_round(datum/z121_practice_config/combat_dummy/mirror/saved, mob/living/carbon/human/body)
	if(QDELETED(saved) || !body.dna?.species || saved.race_path != body.dna.species.type)
		return "镜像角色或种族已变化，请重新复制。"
	. = copy_from(body)
	if(.)
		return
	manual_stats = saved.manual_stats.Copy()
	manual_skills = saved.manual_skills.Copy()
	manual_traits = saved.manual_traits.Copy()
	for(var/id in manual_stats)
		stats[id] = saved.stats[id]
	for(var/id in manual_skills)
		skills[id] = saved.skills[id]
	for(var/id in manual_traits)
		if(id in saved.traits)
			traits |= id
		else
			traits -= id
	manual_slots = saved.manual_slots.Copy()
	for(var/key in manual_slots)
		using_copy -= key
		equipment -= key
		if(saved.equipment[key])
			equipment[key] = saved.equipment[key]
	var/list/slots = z121_practice_slots()
	for(var/key in using_copy.Copy())
		var/slot = text2num(key)
		if(((slot == SLOT_BELT_L || slot == SLOT_BELT_R) && !equipment["[SLOT_BELT]"]) || ((slot == SLOT_L_STORE || slot == SLOT_R_STORE) && !equipment["[SLOT_PANTS]"]))
			using_copy -= key
			equipment -= key
			omissions += "[slots[key]]缺少腰带或裤子，无法佩戴。"
	// 强制双手的非武器（如原木）会锁住空手，两个纯道具也会占满双手。
	// 只为这两种情况预留一只手。武器、手动槽和手位冲突仍交给原生穿戴检查。
	for(var/key in list("-1", "-2"))
		if(!(key in using_copy))
			continue
		var/datum/z121_mirror_gear/entry = gear[key]
		if(entry.item_path != /obj/item/z121_mirror_prop || length(entry.intentsets))
			continue
		var/other = key == "-1" ? "-2" : "-1"
		var/datum/z121_mirror_gear/second = gear[other]
		if(entry.values["twohands_required"])
			if(equipment[other])
				continue
		else if(!(other in using_copy) || second.item_path != /obj/item/z121_mirror_prop || length(second.intentsets) || second.values["twohands_required"])
			continue
		omissions += "[slots[key]] · [entry.source_name]没有可用的近战动作，已留出空手用于近战。"
		using_copy -= key
		equipment -= key
		active_hand = -text2num(key)
		break
	return validate_config()

/datum/z121_practice_config/combat_dummy/mirror/proc/base_value(id)
	return stats[id] + ((id in manual_stats) ? 0 : (base_offsets[id] || 0))

/datum/z121_practice_config/combat_dummy/mirror/apply_stats(mob/living/carbon/human/body)
	for(var/id in stats)
		z121_stat_delta(body, id, base_value(id) - z121_stat_total(body, id))

/datum/z121_practice_config/combat_dummy/mirror/proc/restore_original()
	stats = original_stats.Copy()
	skills = original_skills.Copy()
	traits = original_traits.Copy()
	equipment = list()
	manual_slots.Cut()
	manual_stats.Cut()
	manual_skills.Cut()
	manual_traits.Cut()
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
	if(!islist(params) || !istext(params["id"]))
		return ..()
	var/key = params["id"]
	if(action != "equip")
		. = ..()
		if(!.)
			switch(action)
				if("stat")
					manual_stats |= key
				if("skill")
					manual_skills |= key
				if("trait")
					manual_traits |= key
		return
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
	notes += "面板显示保存的基础值。每次开战重读未手调的项目和独立增益，人偶满耐力、满精力出战。"
	for(var/id in manual_stats)
		notes += "[get_stat_display_name(id)] · 手调为 [stats[id]]。"
	for(var/id in manual_skills)
		var/datum/skill/skill = GetSkillRef(text2path(id))
		notes += "[skill.name] · 手调为 [skills[id]] 级。"
	for(var/id in manual_traits)
		notes += "[get_rogue_trait_display(id)] · 手动[(id in traits) ? "启用" : "关闭"]。"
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

// 仅允许本场自动槽位降级。手调、旧实例失效及实际手位冲突必须明确中止。
/datum/z121_practice_config/combat_dummy/mirror/equip_slot(datum/z121_practice_round/combat_dummy/duel, key)
	var/reusing = !!duel.issued_slots[key]
	. = ..()
	if(!. || duel.ending || reusing || !(key in using_copy) || (key in manual_slots))
		return
	var/datum/z121_mirror_gear/entry = gear[key]
	var/obj/item/item = duel.issued_slots[key]
	if(!entry || QDELETED(duel.pawn) || (!QDELETED(item) && (!(item in duel.issued) || item.loc)))
		return
	var/slot = text2num(key)
	if(slot < 0)
		var/other = slot == -1 ? "-2" : "-1"
		if(duel.pawn.get_item_for_held_index(-slot) || !duel.pawn.has_hand_for_held_index(-slot) || entry.values["obj_broken"] || (entry.values["twohands_required"] && (equipment[other] || duel.pawn.get_num_arms() < 2)))
			return
	if(!QDELETED(item))
		duel.release_contents(item)
		qdel(item)
	duel.issued_slots -= key
	var/list/slots = z121_practice_slots()
	if(slot < 0)
		// 未登记或无法生成的武器只重试一次受控训练原型，仍走原生持握检查。
		var/obj/item/replacement = ispath(entry.source_type, /obj/item/rogueweapon/shield) ? /obj/item/rogueweapon/shield/iron : /obj/item/rogueweapon/mace
		if(!ispath(entry.source_type, /obj/item/rogueweapon) || entry.item_path == replacement)
			return
		entry.note += "[slots[key]]使用[initial(replacement.name)]模拟，原型无法直接持用。"
		entry.item_path = replacement
		entry.intentsets = null
		entry.special_settings = null
		equipment[key] = "[replacement]"
		return ..()
	var/problem = .
	omissions |= "[slots[key]] · [entry.source_name]未穿戴。[problem]"
	if(slot == SLOT_SHOES)
		duel.training_shoes = null
		duel.shoe_type = null
	using_copy -= key
	equipment -= key
	return null

/datum/z121_practice_config/combat_dummy/mirror/prepare(datum/z121_practice_round/duel)
	var/mob/living/carbon/human/body = duel.pawn
	// 不沿用新生角色随机的轻度饥渴，避免倒计时里先被扣去意志。
	body.set_nutrition(NUTRITION_LEVEL_WELL_FED)
	body.set_hydration((HYDRATION_LEVEL_SMALLTHIRST + HYDRATION_LEVEL_HYDRATED) / 2)
	apply_appearance(body, duel.target)
	. = ..()
	if(.)
		return
	return finish_gear(duel)

// 不能使用 copy_physical_features()，它会转移身份、职业、阵营并共享头部特征实例。
/datum/z121_practice_config/combat_dummy/mirror/proc/apply_appearance(mob/living/carbon/human/body, mob/living/carbon/human/player, previous_size)
	body.set_gender(player.gender)
	body.age = player.age
	body.set_skin_tone(player.skin_tone)
	body.set_mutant_skin(player.mutant_skin)
	body.set_mutant_color(player.dna.features["mcolor"])
	body.detail_color = player.detail_color
	body.lip_style = player.lip_style
	body.lip_color = player.lip_color
	body.shavelevel = player.shavelevel
	body.has_stubble = player.has_stubble
	for(var/obj/item/bodypart/part as anything in body.bodyparts)
		var/obj/item/bodypart/original = player.bodyparts_by_zone[part.body_zone]
		if(!original)
			continue
		part.markings = original.markings?.Copy()
		part.aux_markings = original.aux_markings?.Copy()
		part.set_render_dirty()
		if(part.body_zone != BODY_ZONE_HEAD)
			continue
		for(var/datum/bodypart_feature/old as anything in part.bodypart_features?.Copy())
			if(istype(old, /datum/bodypart_feature/hair) || istype(old, /datum/bodypart_feature/face_detail) || istype(old, /datum/bodypart_feature/accessory) || istype(old, /datum/bodypart_feature/crest))
				part.remove_bodypart_feature(old)
		for(var/datum/bodypart_feature/feature as anything in original.bodypart_features)
			if(!istype(feature, /datum/bodypart_feature/hair) && !istype(feature, /datum/bodypart_feature/face_detail) && !istype(feature, /datum/bodypart_feature/accessory) && !istype(feature, /datum/bodypart_feature/crest))
				continue
			var/datum/bodypart_feature/fresh = new feature.type()
			fresh.accessory_type = feature.accessory_type
			fresh.accessory_colors = feature.accessory_colors
			if(istype(feature, /datum/bodypart_feature/hair))
				var/datum/bodypart_feature/hair/from_hair = feature
				var/datum/bodypart_feature/hair/to_hair = fresh
				to_hair.hair_color = from_hair.hair_color
				to_hair.natural_gradient = from_hair.natural_gradient
				to_hair.natural_color = from_hair.natural_color
				to_hair.hair_dye_gradient = from_hair.hair_dye_gradient
				to_hair.hair_dye_color = from_hair.hair_dye_color
			part.add_bodypart_feature(fresh)
	var/obj/item/organ/eyes/eyes = player.getorganslot(ORGAN_SLOT_EYES)
	var/obj/item/organ/eyes/mirror_eyes = body.getorganslot(ORGAN_SLOT_EYES)
	if(eyes && mirror_eyes)
		// 原生 setter 只会开启异瞳，复核时也要能从异瞳恢复为单色。
		mirror_eyes.heterochromia = eyes.heterochromia
		mirror_eyes.second_color = eyes.heterochromia ? eyes.second_color : eyes.eye_color
		body.set_eye_color(eyes.eye_color, eyes.heterochromia ? eyes.second_color : null)
	for(var/slot in list(ORGAN_SLOT_EARS, ORGAN_SLOT_TAIL, ORGAN_SLOT_TAIL_FEATURE, ORGAN_SLOT_HORNS, ORGAN_SLOT_SNOUT, ORGAN_SLOT_FRILLS, ORGAN_SLOT_WINGS))
		var/obj/item/organ/source = player.getorganslot(slot)
		var/obj/item/organ/copy = body.getorganslot(slot)
		if(source && copy && source.type == copy.type)
			copy.set_accessory_type(source.accessory_type, source.accessory_colors)
			copy.set_render_dirty()
	// 只取常驻缩放。开战复核时不重复叠加大个子或娇小。
	if(previous_size && previous_size != size_trait && HAS_TRAIT_FROM(body, previous_size, "z121_practice"))
		REMOVE_TRAIT(body, previous_size, "z121_practice")
		if(previous_size == TRAIT_PETITE)
			if(!z121_small_size_exempt(body))
				z121_remove_small_size_scale(body)
		else
			body.transform = body.transform.Translate(0, -4)
			body.transform = body.transform.Scale(0.8, 0.8)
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
	body.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)

/datum/z121_practice_config/combat_dummy/mirror/proc/finish_gear(datum/z121_practice_round/duel, list/updated)
	var/mob/living/carbon/human/body = duel.pawn
	var/list/slots = z121_practice_slots()
	// 手动换上强制双手装备时，玩家取样时的活动手可能恰好是留空的那一侧。
	for(var/key in list("-1", "-2"))
		var/obj/item/held = duel.issued_slots[key]
		if(!held?.twohands_required)
			continue
		var/hand = -text2num(key)
		if(active_hand != hand)
			omissions |= "[slots[key]]需要双手持握，已切至该手。"
			active_hand = hand
		if(!held.wielded || body.get_item_for_held_index(3 - hand))
			return "[slots[key]]需要双手持握，当前握法已失效，请复核两手配置。"
	body.active_hand_index = active_hand
	reconcile_blessing(body)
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

// 复核时继续使用独立的本场配置，不能把再次采样的值写回玩家编辑稿。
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
	var/refit_skills = !z121_dummy_config_matches(round_mirror.skills, fresh.skills) || length(round_mirror.traits ^ fresh.traits)
	for(var/key in (round_mirror.using_copy | fresh.using_copy))
		var/datum/z121_mirror_gear/before = (key in round_mirror.using_copy) ? round_mirror.gear[key] : null
		var/datum/z121_mirror_gear/after = (key in fresh.using_copy) ? fresh.gear[key] : null
		var/obj/item/worn = issued_slots[key]
		var/skill_item = refit_skills && worn && (worn.GetComponent(/datum/component/skill_blessed) || istype(worn, /obj/item/clothing/suit/roguetown/armor/plate/ancient/artificer))
		if(before && after && !skill_item && before.matches(after, worn))
			continue
		changed += key
		synced_slots[slots[key]] = !before ? "新增" : (!after ? "清空" : "更新")
	pawn.active_hand_index = fresh.active_hand
	if(!("[SLOT_SHOES]" in changed) && !check_shoes())
		return "原鞋已失效。"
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
	// 仅应用裸身变化的差值，未卸下的装备加成仍由各自的组件管理。
	for(var/id in MOBSTATS)
		z121_stat_delta(pawn, id, fresh.base_value(id) - round_mirror.base_value(id))
	for(var/id in (round_mirror.traits - fresh.traits))
		REMOVE_TRAIT(pawn, id, "z121_practice")
	for(var/id in (fresh.traits - round_mirror.traits))
		ADD_TRAIT(pawn, id, "z121_practice")
	if(refit_skills)
		fresh.apply_skills(pawn, round_mirror.skills)
	fresh.apply_appearance(pawn, target, round_mirror.size_trait)
	if(!length(refit))
		return fresh.finish_gear(src, changed)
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
