// 仅给无法脱离原主人、全局登记或任务逻辑的物品提供惰性外壳。
/obj/item/z121_mirror_prop
	name = "训练挂件"
	desc = "仅复现外观及可独立模拟的战斗状态。"
/obj/item/clothing/z121_mirror_belt
	name = "训练腰带"
	desc = "只有外形与防护作用的腰带，不能存放物品。"
	icon = 'icons/roguetown/clothing/belts.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/belts.dmi'
	icon_state = "leather"
	item_state = "leather"
	slot_flags = ITEM_SLOT_BELT

// 每个槽位仅写入一次。原始快照和编辑稿可以共享记录，场内装备从不持有这些列表。
/datum/z121_mirror_gear
	var/obj/item/item_path
	var/source_name
	var/list/source_intents
	var/label
	var/note
	var/held_index
	var/two_handed
	var/alt_grip_type
	var/source_type
	var/selected_intent
	var/special_type
	var/list/intentsets
	var/list/effects
	var/list/stat_bonus
	var/list/values
	var/list/ratings

// 有些同系装备会在构造或装备时绑定角色、授予契约或改变世界状态。
// 在 new 之前拦截，不能依靠事后删除回滚初始化副作用。
/datum/z121_mirror_gear/proc/safe_path(obj/item/source, slot)
	var/static/list/weapon_families = typecacheof(list(
		/obj/item/rogueweapon/sword, /obj/item/rogueweapon/greatsword, /obj/item/rogueweapon/shield,
		/obj/item/rogueweapon/mace, /obj/item/rogueweapon/estoc, /obj/item/rogueweapon/handclaw,
		/obj/item/rogueweapon/katar, /obj/item/rogueweapon/huntingknife, /obj/item/rogueweapon/stoneaxe,
		/obj/item/rogueweapon/greataxe, /obj/item/rogueweapon/whip, /obj/item/rogueweapon/flail,
		/obj/item/rogueweapon/woodstaff, /obj/item/rogueweapon/spear, /obj/item/rogueweapon/fishspear,
		/obj/item/rogueweapon/halberd, /obj/item/rogueweapon/eaglebeak, /obj/item/rogueweapon/pick,
		/obj/item/rogueweapon/scythe, /obj/item/rogueweapon/scabbard))
	var/static/list/wearable_families = typecacheof(list(
		/obj/item/clothing/under/roguetown, /obj/item/clothing/suit/roguetown, /obj/item/clothing/head/roguetown,
		/obj/item/clothing/neck/roguetown, /obj/item/clothing/gloves/roguetown, /obj/item/clothing/shoes/roguetown,
		/obj/item/clothing/mask/rogue, /obj/item/clothing/wrists/roguetown, /obj/item/clothing/ring,
		/obj/item/clothing/cloak, /obj/item/storage/backpack/rogue, /obj/item/storage/belt/rogue,
		/obj/item/storage/roguebag, /obj/item/storage/keyring, /obj/item/quiver,
		/obj/item/reagent_containers/glass/bottle/waterskin))
	var/static/list/dependent = typecacheof(list(
		/obj/item/rogueweapon/sword/qingyun, /obj/item/rogueweapon/greatsword/moonlight_greatsword,
		/obj/item/rogueweapon/sword/long/judgement/vlord, /obj/item/rogueweapon/spear/keep_standard,
		/obj/item/rogueweapon/huntingknife/idagger/steel/profane, /obj/item/rogueweapon/sword/long/noise,
		/obj/item/rogueweapon/sword/sabre/rot, /obj/item/rogueweapon/huntingknife/idagger/steel/blood,
		/obj/item/rogueweapon/huntingknife/idagger/steel/pitch, /obj/item/rogueweapon/mace/maul/toil,
		/obj/item/rogueweapon/spear/bite, /obj/item/clothing/ring/fate_weaver,
		/obj/item/clothing/ring/signet/silver/inqscomm, /obj/item/clothing/ring/oathmarked,
		/obj/item/clothing/neck/roguetown/behelit, /obj/item/clothing/neck/roguetown/collar/prisoner,
		/obj/item/clothing/neck/roguetown/dragon_scale,
		/obj/item/clothing/mask/rogue/goblin_mask, /obj/item/clothing/mask/rogue/spectacles/golden,
		/obj/item/clothing/head/roguetown/cyberdeck, /obj/item/clothing/head/roguetown/helmet/heavy/vampire,
		/obj/item/clothing/cloak/cultrobe, /obj/item/clothing/suit/roguetown/armor/manual,
		/obj/item/clothing/suit/roguetown/armor/regenerating, /obj/item/clothing/suit/roguetown/armor/skin_armor,
		/obj/item/clothing/suit/roguetown/armor/leather/druid/blessed))
	var/independent = !is_type_in_typecache(source, dependent) && !findtext("[source.type]", "/dreamwalker") && !source.GetComponent(/datum/component/soulbound_weapon) && !source.GetComponent(/datum/component/dream_weapon) && !source.GetComponent(/datum/component/martyrweapon) && !source.GetComponent(/datum/component/cursed_item)
	if(independent && (is_type_in_typecache(source, weapon_families) || is_type_in_typecache(source, wearable_families)))
		// 避免原型初始化时额外产出钥匙、钱币等内容。
		if(istype(source, /obj/item/storage/keyring))
			return /obj/item/storage/keyring
		if(istype(source, /obj/item/quiver))
			return /obj/item/quiver
		if(istype(source, /obj/item/reagent_containers/glass/bottle/waterskin/noc))
			return /obj/item/reagent_containers/glass/bottle/waterskin
		if(istype(source, /obj/item/storage/belt/rogue/pouch))
			return /obj/item/storage/belt/rogue/pouch
		if(istype(source, /obj/item/storage/belt/rogue/leather/knifebelt))
			return /obj/item/storage/belt/rogue/leather/knifebelt
		if(istype(source, /obj/item/storage/backpack/rogue/satchel/mule))
			return /obj/item/storage/backpack/rogue/satchel
		return source.type
	if(istype(source, /obj/item/rogueweapon))
		var/static/list/simulations = list(/obj/item/rogueweapon/shield/tower/metal, /obj/item/rogueweapon/shield/tower,
			/obj/item/rogueweapon/shield/iron, /obj/item/rogueweapon/shield,
			/obj/item/rogueweapon/greatsword, /obj/item/rogueweapon/sword,
			/obj/item/rogueweapon/spear, /obj/item/rogueweapon/huntingknife, /obj/item/rogueweapon/mace)
		for(var/path in simulations)
			if(istype(source, path))
				return path
		return /obj/item/rogueweapon/mace
	if(istype(source, /obj/item/clothing/ring))
		return /obj/item/clothing/ring/bronze
	if(slot == SLOT_BELT)
		return /obj/item/clothing/z121_mirror_belt
	if(istype(source, /obj/item/clothing))
		var/list/options = z121_dummy_stock_equipment()
		var/list/stock = options["[slot]"]
		if(length(stock))
			return text2path(stock[1])
	return /obj/item/z121_mirror_prop

/datum/z121_mirror_gear/proc/capture(obj/item/source, slot, mob/living/carbon/human/body)
	if(item_path || QDELETED(source) || QDELETED(body) || source.loc != body || (source.item_flags & ABSTRACT))
		return FALSE
	var/obj/item/actual = slot < 0 ? body.get_item_for_held_index(-slot) : body.get_item_by_slot(slot)
	if(actual != source || istype(source, /obj/item/grabbing) || (body.dna.species.mutanthands && istype(source, body.dna.species.mutanthands)))
		return FALSE
	item_path = safe_path(source, slot)
	if(!item_path)
		return FALSE
	source_type = source.type
	label = initial(source.name) || initial(item_path.name)
	source_name = label
	if(source.type != item_path)
		note = "[label]使用[initial(item_path.name)]独立模拟，未复制专属行为、绑定或预装内容。"
	if(slot < 0)
		held_index = -slot
		source_intents = z121_mirror_hand_intents(body, held_index, source)
		selected_intent = held_index == 1 ? body.l_index : body.r_index
		two_handed = source.wielded
		alt_grip_type = source.current_alt_grip?.type
		var/grip_label = two_handed ? "双手" : "单手"
		if(alt_grip_type)
			grip_label += "·[source.current_alt_grip.name]"
		label += "（[grip_label]）"

	// 限定标量字段。强化已反映在力度、耐久等实际数值中，先去掉握法加成，穿戴后交给原生握法重算。
	var/static/list/fields = list(
		"item_quality", "has_item_quality", "obj_integrity", "max_integrity", "integrity_failure", "obj_broken",
		"force", "force_wielded", "wdefense", "wdefense_wbonus", "wlength", "wbalance", "minstr", "minstr_req",
		"can_parry", "armor_penetration", "intdamage_factor", "sharpness", "sharpness_mod", "blade_dulling",
		"blade_int", "max_blade_int", "dismember_blade_int", "block_chance", "coverage",
		"body_parts_covered", "body_parts_covered_dynamic", "body_parts_inherent", "transparent_protection",
		"armor_class", "material_category", "slowdown", "blocking_behavior", "nudist_approved", "shoddy_repair",
		"l_sleeve_status", "r_sleeve_status", "icon", "icon_state", "item_state", "mob_overlay_icon",
		"detail_color", "detail_tag", "altdetail_color", "altdetail_tag", "alternate_worn_layer", "color",
		"flags_inv", "flags_cover", "block2add", "snouting", "sleeved", "sleevetype",
		"adjusted_inv_mask", "adjusted_inv_value", "swapped_color",
		"visor_up", "visor_toggletwo", "toggle_icon_state", "hidesnout", "slot_flags", "w_class",
		"lefthand_file", "righthand_file", "experimental_inhand", "experimental_onhip", "experimental_onback",
		"grid_width", "grid_height", "weight", "powered", "mode", "charge", "charges", "on", "uses", "cooldowny",
		"heat_protection", "cold_protection", "max_heat_protection_temperature", "min_cold_protection_temperature",
		"siemens_coefficient", "resistance_flags", "reach", "throwforce", "is_silver",
		"z121_bonus_strength", "z121_bonus_perception", "z121_bonus_intelligence", "z121_bonus_constitution",
		"z121_bonus_willpower", "z121_bonus_speed", "z121_bonus_luck", "z121_stat_bonus_mode")
	values = list()
	for(var/field in fields)
		if(!(field in source.vars))
			continue
		var/value = source.get_altgrip_base_value(field, source.vars[field])
		if(isnum(value) || isnull(value) || istext(value) || ispath(value) || isfile(value))
			values[field] = value
		else if(islist(value) && field == "color")
			var/list/matrix_values = list()
			for(var/channel in value)
				if(isnum(channel))
					matrix_values += channel
			if(length(matrix_values) == length(value))
				values[field] = matrix_values
	if(istype(source, /obj/item/rogueweapon))
		var/obj/item/rogueweapon/weapon = source
		special_type = weapon.special?.type
		if(source_type == item_path)
			if(islist(weapon.vars["selection"]) && ("used" in weapon.vars))
				values["used"] = !!weapon.vars["used"]
			intentsets = list()
			for(var/field in list("possible_item_intents", "gripped_intents", "alt_grips"))
				var/list/entries = source.get_altgrip_base_value(field, source.vars[field])
				if(!islist(entries))
					continue
				var/list/paths = list()
				for(var/datum/entry as anything in entries)
					var/path = ispath(entry) ? entry : entry?.type
					if(ispath(path, /datum/intent) || ispath(path, /datum/alt_grip))
						paths += path
				if(length(paths) == length(entries))
					intentsets[field] = paths
	ratings = source.armor?.getList()
	stat_bonus = applied_stats(source, body)
	capture_effects(source)
	return TRUE

// 只对照原生已经构造的意图，不为读取玩家装备而刷新其动作、切换握法或模拟攻击。
/proc/z121_mirror_hand_intents(mob/living/carbon/human/body, hand, obj/item/item)
	var/list/options = hand == body.active_hand_index ? body.possible_a_intents : body.possible_offhand_intents
	var/list/paths = list()
	for(var/datum/intent/intent as anything in options)
		if(!QDELETED(intent) && intent.masteritem == item)
			paths |= intent.type
	return paths

/proc/z121_mirror_intent_names(list/paths)
	var/list/names = list()
	for(var/datum/intent/path as anything in paths)
		names += initial(path.name)
	return names

/datum/z121_practice_config/combat_dummy/mirror/proc/weapon_diagnostics(mob/living/carbon/human/body)
	var/list/report = list()
	for(var/hand in 1 to 2)
		var/key = "[-hand]"
		var/datum/z121_mirror_gear/entry = gear[key]
		var/obj/item/item = body.get_item_for_held_index(hand)
		if(QDELETED(item) && !entry)
			continue
		var/list/options = QDELETED(item) ? list() : z121_mirror_hand_intents(body, hand, item)
		var/list/original = entry?.source_intents || list()
		var/datum/alt_grip/grip = item?.current_alt_grip
		var/list/row = list(
			"原装备" = entry?.source_name || "无快照",
			"训练替身" = item ? initial(item.name) : "空手",
			"槽位" = (key in using_copy) ? "按快照" : "已编辑",
			"实际握法" = grip ? initial(grip.name) : (item ? (item.wielded ? "双手" : "单手") : "徒手"),
			"原意图" = z121_mirror_intent_names(original),
			"可用意图" = z121_mirror_intent_names(options),
			"缺失意图" = z121_mirror_intent_names(original - options),
		)
		var/datum/component/skill_blessed/blessing = item?.GetComponent(/datum/component/skill_blessed)
		if(blessing && blessing.original_user == body && !isnull(blessing.original_skill))
			var/datum/skill/training = blessing.weapon_skill
			row["持械技能"] = list("技能" = initial(training.name), "原等级" = blessing.original_skill, "现等级" = body.get_skill_level(training))
		report[hand == 1 ? "左手" : "右手"] = row
	return report

// 大部分标量是资源路径、类型路径或数值。剩余时间以绝对到期时间存储，
// 不以倒计时已经过去数秒为理由反复销毁、重建效果。
/datum/z121_mirror_gear/proc/matches(datum/z121_mirror_gear/other)
	if(!other || source_type != other.source_type || item_path != other.item_path || held_index != other.held_index || two_handed != other.two_handed || alt_grip_type != other.alt_grip_type || special_type != other.special_type || selected_intent != other.selected_intent)
		return FALSE
	if(length(values) != length(other.values))
		return FALSE
	for(var/field in values)
		var/value = values[field]
		if(islist(value))
			if(json_encode(value) != json_encode(other.values[field]))
				return FALSE
		else if(value != other.values[field])
			return FALSE
	return json_encode(list(intentsets, ratings, effects, stat_bonus, source_intents)) == json_encode(list(other.intentsets, other.ratings, other.effects, other.stat_bonus, other.source_intents))

/datum/z121_mirror_gear/proc/diagnostics(obj/item/item)
	var/list/result = list("来源" = source_name, "原型" = "[source_type]", "独立模拟" = source_type != item_path, "差异" = note || "无")
	if(QDELETED(item))
		result["差异"] = "未穿戴"
		return result
	result["实物"] = initial(item.name)
	result["实际原型"] = "[item.type]"
	result["当前耐久"] = item.obj_integrity
	result["耐久上限"] = item.max_integrity
	result["已损坏"] = item.obj_broken
	result["品质"] = item.item_quality
	result["锋利度"] = item.blade_int
	result["防护"] = item.body_parts_covered_dynamic
	result["穿戴图标"] = item.icon_state
	var/datum/component/adjustable_clothing/adjust = item.GetComponent(/datum/component/adjustable_clothing)
	if(adjust)
		result["调节档位"] = adjust.stage
		result["已打开"] = adjust.stage != 1
	if(istype(item, /obj/item/rogueweapon))
		var/obj/item/rogueweapon/weapon = item
		result["原战技"] = "[special_type]"
		result["实际战技"] = "[weapon.special?.type]"
		if(special_type != weapon.special?.type)
			result["差异"] = "[note]未复现原战技。"
	if(length(effects))
		result["独立效果"] = jointext(effects, "、")
		var/list/timed = effects["附魔"]
		if(timed)
			result["附魔剩余秒"] = max(0, (timed["end"] - world.time) / 10)
		var/datum/component/anti_magic/protect = item.GetComponent(/datum/component/anti_magic)
		if(protect)
			result["抗魔次数"] = protect.charges
	return result

/datum/z121_mirror_gear/proc/apply_to(obj/item/item)
	if(!item_path || QDELETED(item) || item.loc || item.type != item_path)
		return "镜像装备与快照不符。"
	// 新建的衣物只保留本次染色，不再跟随领主或领地颜色变化。
	GLOB.lordcolor -= item
	GLOB.baronycolor -= item
	var/datum/component/storage/storage = item.GetComponent(/datum/component/storage)
	storage?.set_locked(item, TRUE)
	for(var/obj/item/seeded in item.contents.Copy())
		qdel(seeded)
	item.reagents?.clear_reagents()
	// 组件各自初始化并登记自己的时钟，随后覆盖已包含强化加成的最终数值。
	restore_effects(item)
	for(var/field in values)
		if(field in item.vars)
			var/list/value = values[field]
			item.vars[field] = islist(value) ? value.Copy() : value
	for(var/field in intentsets)
		var/list/paths = intentsets[field]
		item.vars[field] = paths.Copy()
	// 仅允许恢复同原型自身可选的战技，不能复用原件正在施放的实例。
	if(item_path == source_type && istype(item, /obj/item/rogueweapon) && ispath(special_type, /datum/special_intent))
		var/obj/item/rogueweapon/weapon = item
		var/list/choices = weapon.vars["selection"]
		if(weapon.special?.type != special_type && islist(choices) && (special_type in choices))
			QDEL_NULL(weapon.special)
			weapon.special = new special_type()
	if(ratings)
		item.armor = getArmor(arglist(ratings))
	if(effects["自定义属性"] && !item.GetComponent(/datum/component/z121_item_stat_bonuses))
		item.AddComponent(/datum/component/z121_item_stat_bonuses)
	item.update_force_dynamic()
	item.update_wdefense_dynamic()
	return null

/datum/z121_mirror_gear/proc/after_equip(mob/living/carbon/human/body, obj/item/item)
	if(QDELETED(body) || QDELETED(item) || item.loc != body || item.type != item_path)
		return
	// 穿戴信号会重置档位。先按默认档还原破损，避免把放下头巾露出的部位误记为破损。
	var/list/adjustment = effects["开合"]
	if(adjustment && istype(item, /obj/item/clothing))
		var/datum/component/adjustable_clothing/adjust = item.GetComponent(/datum/component/adjustable_clothing)
		if(adjust)
			var/previous_obscured = body.obscured_flags
			var/saved_stage = adjustment["stage"]
			if(item_path == source_type && saved_stage >= 1 && saved_stage <= length(adjust.states))
				adjust.flags_removed = adjustment["lost"]
				item.body_parts_covered_dynamic = adjust.states[adjust.stage].coverage & ~adjust.flags_removed
				adjust.set_stage(saved_stage)
			for(var/field in list("body_parts_covered_dynamic", "flags_cover", "flags_inv", "icon_state", "block2add"))
				if(field in values)
					item.vars[field] = values[field]
			item.update_icon()
			item.update_slot_icon()
			body.refresh_obscured(previous_obscured)
			body.update_fov_angles()
	var/until = effects["符文冷却"]
	if(until > world.time && !body.has_status_effect(/datum/status_effect/debuff/enchantmenttriggered))
		body.apply_status_effect(/datum/status_effect/debuff/enchantmenttriggered, until - world.time)
	if(selected_intent && item_path == source_type)
		if(held_index == 1)
			body.l_index = selected_intent
		else if(held_index == 2)
			body.r_index = selected_intent

/datum/z121_mirror_gear/proc/restore_grip(mob/living/carbon/human/body, obj/item/item)
	if(!held_index)
		return null
	if(QDELETED(body) || QDELETED(item) || item.type != item_path || body.get_item_for_held_index(held_index) != item)
		return "镜像武器未在指定手中。"
	// 编辑副手、技能或特性后，复制时的握法可能失效。保留新装备并回退到合法常规握法。
	var/can_use_both = two_handed && body.get_active_held_item() == item && !body.get_inactive_held_item() && item.can_wield_two_handed(body)
	if(alt_grip_type && (!two_handed || can_use_both))
		for(var/index in 1 to length(item.alt_grips))
			var/datum/alt_grip/grip = item.get_altgrip_state(index)
			if(grip?.type != alt_grip_type || grip.is_two_handed(item) != two_handed || !grip.usable_by(item, body))
				continue
			if(!item.set_altgrip_state(index))
				break
			item.altgripped = TRUE
			item.update_transform()
			body.update_inv_hands()
			body.update_a_intents()
			return null
	if(can_use_both && length(item.gripped_intents))
		item.wield(body, FALSE)
		if(!item.wielded)
			return "无法恢复双手握法。"
	else if(!item.twohands_required && (item.wielded || item.altgripped))
		item.ungrip(body, FALSE)
	return null

#include "dummy_mirror_effects.dm"
