// 原生腰带是容器。镜像只使用不带储物组件的腰带，避免玩家物品进入待回收的装备。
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
	var/label
	var/note
	var/held_index
	var/two_handed
	var/alt_grip_type
	var/sabrist_training = FALSE
	var/list/values
	var/list/ratings

// 只返回明确列出的原型。按细分类在前、通用原型在后的顺序匹配，
// 例如特殊大剑也只会生成普通大剑，绝不执行原物的初始化、授予能力或任务逻辑。
/datum/z121_mirror_gear/proc/weapon_path(obj/item/source)
	if(!istype(source, /obj/item/rogueweapon) || istype(source, /obj/item/rogueweapon/huntingknife/scissors))
		return null
	var/static/list/families = list(
		/obj/item/rogueweapon/greatsword/zwei, /obj/item/rogueweapon/greatsword/iron,
		/obj/item/rogueweapon/greatsword/grenz, /obj/item/rogueweapon/greatsword/nodachi, /obj/item/rogueweapon/greatsword,
		/obj/item/rogueweapon/sword/long/broadsword, /obj/item/rogueweapon/sword/long/kriegmesser,
		/obj/item/rogueweapon/sword/long,
		/obj/item/rogueweapon/sword/rapier, /obj/item/rogueweapon/sword/sabre/iron,
		/obj/item/rogueweapon/sword/sabre, /obj/item/rogueweapon/sword/short/falchion,
		/obj/item/rogueweapon/sword/short/iron, /obj/item/rogueweapon/sword/short,
		/obj/item/rogueweapon/sword/cutlass, /obj/item/rogueweapon/sword/bronze,
		/obj/item/rogueweapon/sword/iron, /obj/item/rogueweapon/sword,
		/obj/item/rogueweapon/estoc, /obj/item/rogueweapon/handclaw, /obj/item/rogueweapon/katar,
		/obj/item/rogueweapon/huntingknife/idagger/steel, /obj/item/rogueweapon/huntingknife/idagger,
		/obj/item/rogueweapon/huntingknife/combat, /obj/item/rogueweapon/huntingknife,
		/obj/item/rogueweapon/stoneaxe/battle, /obj/item/rogueweapon/stoneaxe/boneaxe,
		/obj/item/rogueweapon/stoneaxe/handaxe, /obj/item/rogueweapon/stoneaxe/woodcut, /obj/item/rogueweapon/stoneaxe,
		/obj/item/rogueweapon/greataxe/poleaxe, /obj/item/rogueweapon/greataxe/steel, /obj/item/rogueweapon/greataxe,
		/obj/item/rogueweapon/mace/maul, /obj/item/rogueweapon/mace/warhammer,
		/obj/item/rogueweapon/mace/wsword, /obj/item/rogueweapon/mace/goden,
		/obj/item/rogueweapon/mace/cudgel, /obj/item/rogueweapon/mace/steel, /obj/item/rogueweapon/mace,
		/obj/item/rogueweapon/whip, /obj/item/rogueweapon/flail/sflail, /obj/item/rogueweapon/flail,
		/obj/item/rogueweapon/woodstaff/quarterstaff, /obj/item/rogueweapon/woodstaff,
		/obj/item/rogueweapon/spear/partizan, /obj/item/rogueweapon/spear/trident,
		/obj/item/rogueweapon/spear/billhook, /obj/item/rogueweapon/spear/naginata, /obj/item/rogueweapon/spear,
		/obj/item/rogueweapon/halberd/bardiche, /obj/item/rogueweapon/halberd/glaive, /obj/item/rogueweapon/halberd,
		/obj/item/rogueweapon/eaglebeak, /obj/item/rogueweapon/shield/buckler,
		/obj/item/rogueweapon/shield/heater, /obj/item/rogueweapon/shield/tower, /obj/item/rogueweapon/shield/bronze,
		/obj/item/rogueweapon/shield/wood, /obj/item/rogueweapon/shield/iron)
	for(var/path in families)
		if(istype(source, path))
			return path
	if(istype(source, /obj/item/rogueweapon/shield))
		return /obj/item/rogueweapon/shield/iron
	if(istype(source, /obj/item/rogueweapon/fishspear))
		return /obj/item/rogueweapon/spear
	if(istype(source, /obj/item/rogueweapon/lordscepter))
		return /obj/item/rogueweapon/mace
	return null

/datum/z121_mirror_gear/proc/safe_path(obj/item/source, slot)
	if(slot == -1 || slot == -2)
		return weapon_path(source)
	if(slot == SLOT_BELT)
		return istype(source, /obj/item/storage/belt/rogue) ? /obj/item/clothing/z121_mirror_belt : null
	if(!istype(source, /obj/item/clothing))
		return null
	var/obj/item/clothing/worn = source
	if(slot == SLOT_RING || (slot == SLOT_GLOVES && istype(worn, /obj/item/clothing/ring)))
		return /obj/item/clothing/ring/bronze
	var/list/options = z121_dummy_stock_equipment()
	var/list/slot_options = options["[slot]"]
	if(!slot_options)
		return null
	var/static/list/ordinary = list(
		/obj/item/clothing/under/roguetown/trou, /obj/item/clothing/under/roguetown/chainlegs,
		/obj/item/clothing/suit/roguetown/armor/plate, /obj/item/clothing/suit/roguetown/armor/plate/iron,
		/obj/item/clothing/suit/roguetown/armor/plate/full, /obj/item/clothing/suit/roguetown/armor/chainmail,
		/obj/item/clothing/suit/roguetown/armor/chainmail/iron, /obj/item/clothing/suit/roguetown/armor/chainmail/hauberk,
		/obj/item/clothing/head/roguetown/helmet/heavy, /obj/item/clothing/head/roguetown/helmet/bascinet,
		/obj/item/clothing/neck/roguetown/chaincoif, /obj/item/clothing/neck/roguetown/gorget,
		/obj/item/clothing/gloves/roguetown/chain, /obj/item/clothing/shoes/roguetown/boots/maille)
	if(("[worn.type]" in slot_options) || ((worn.type in ordinary) && (initial(worn.slot_flags) & slotdefine2slotbit(slot))))
		return worn.type
	// 使用同槽位、同防护级别的普通装备，保留真实覆盖范围及叠穿限制。
	var/obj/item/clothing/fallback
	for(var/id in slot_options)
		var/obj/item/clothing/path = text2path(id)
		if(!fallback)
			fallback = path
		if(initial(path.armor_class) == worn.armor_class)
			if(initial(path.material_category) == worn.material_category)
				return path
			fallback = path
	return fallback

/datum/z121_mirror_gear/proc/capture(obj/item/source, slot, mob/living/carbon/human/body)
	if(item_path || QDELETED(source) || QDELETED(body) || source.loc != body || (source.item_flags & ABSTRACT))
		return FALSE
	var/obj/item/actual = slot < 0 ? body.get_item_for_held_index(-slot) : body.get_item_by_slot(slot)
	if(actual != source || istype(source, /obj/item/grabbing) || (body.dna.species.mutanthands && istype(source, body.dna.species.mutanthands)))
		return FALSE
	item_path = safe_path(source, slot)
	if(!item_path)
		return FALSE
	label = initial(source.name) || initial(item_path.name)
	if(source.type != item_path)
		note = "[label]使用[initial(item_path.name)]作为训练替身，仅复现战斗数值，不复制原物特效、专属招式或储物功能。"
	else if(source.GetComponent(/datum/component/enchanted_weapon))
		note = "[label]保留复制时的附魔数值，不复制附魔效果和时限。"
	if(slot < 0)
		held_index = -slot
		// 特制军刀只复现特性带来的技能等级，不生成原物或授予其专属招式。
		sabrist_training = istype(source, /obj/item/rogueweapon/sword/sabre/freifechter) && item_path == /obj/item/rogueweapon/sword/sabre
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
		"l_sleeve_status", "r_sleeve_status")
	values = list()
	for(var/field in fields)
		if(!(field in source.vars))
			continue
		var/value = source.get_altgrip_base_value(field, source.vars[field])
		if(isnum(value) || isnull(value))
			values[field] = value
	ratings = source.armor?.getList()
	return TRUE

/datum/z121_mirror_gear/proc/apply_to(obj/item/item)
	if(!item_path || QDELETED(item) || item.type != item_path)
		return "镜像装备与快照不符。"
	for(var/field in values)
		if(field in item.vars)
			item.vars[field] = values[field]
	if(ratings)
		item.armor = getArmor(arglist(ratings))
	if(sabrist_training)
		item.AddComponent(/datum/component/skill_blessed, TRAIT_SABRIST, /datum/skill/combat/swords, SKILL_LEVEL_MASTER)
	item.update_force_dynamic()
	item.update_wdefense_dynamic()
	return null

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
