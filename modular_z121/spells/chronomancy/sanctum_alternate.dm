// 物品沿用通用的破损遮罩，再叠加对应帽形的裂口。头饰父类只刷新头部槽。
/obj/item/clothing/head/roguetown/roguehood/zero_sanctum/update_damaged_state()
	. = ..()
	if(obj_broken)
		add_overlay(mutable_appearance('modular_z121/spells/chronomancy/icons/uniforms/hood_damage.dmi', icon_state))
	if(iscarbon(loc))
		var/mob/living/carbon/wearer = loc
		if(wearer.wear_mask == src)
			wearer.update_inv_wear_mask()

/obj/item/clothing/head/roguetown/roguehood/zero_sanctum/on_adjusted(state_type)
	. = ..()
	if(obj_broken)
		update_damaged_state()

// 穿戴图与物品图大小不同，按当前帽形的四向轮廓裁切通用磨损纹理。
/obj/item/clothing/head/roguetown/roguehood/zero_sanctum/worn_overlays(isinhands = FALSE, icon_file)
	. = ..()
	if(isinhands || !obj_broken || !icon_file)
		return
	var/icon/wear = icon(icon_file, icon_state)
	wear.Blend("#fff", ICON_ADD)
	wear.Blend(icon('icons/effects/item_damage32.dmi', "itemdamaged"), ICON_MULTIPLY)
	. += mutable_appearance(wear)

/obj/item/clothing/cloak/zero_sanctum/embroidered
	name = "零点圣域征召者罩袍（刺绣款）"
	icon = 'modular_z121/spells/chronomancy/icons/uniforms/embroidered_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/icons/uniforms/embroidered_worn.dmi'

/obj/item/clothing/head/roguetown/roguehood/zero_sanctum/embroidered
	name = "零点圣域征召者兜帽（刺绣款）"
	icon = 'modular_z121/spells/chronomancy/icons/uniforms/embroidered_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/icons/uniforms/embroidered_worn.dmi'

/obj/item/clothing/cloak/zero_sanctum/weathered
	name = "磨损的零点圣域征召者罩袍"
	desc = "罩袍早已褪色，沙漏纹样断线残破，仍隐约可见零点圣域的徽记。"
	icon = 'modular_z121/spells/chronomancy/icons/uniforms/weathered_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/icons/uniforms/weathered_worn.dmi'

/obj/item/clothing/head/roguetown/roguehood/zero_sanctum/weathered
	name = "磨损的零点圣域征召者兜帽"
	desc = "兜帽的帽檐处留着细密的缝补痕迹，曾随征召者走过无数错乱的时序。"
	icon = 'modular_z121/spells/chronomancy/icons/uniforms/weathered_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/icons/uniforms/weathered_worn.dmi'

/obj/item/clothing/cloak/zero_sanctum/march
	name = "零点圣域征召者行军大衣"
	desc = "厚实的藏蓝皮革在肩头翻作短披，背上绣着一枚暗金色的奥塔瓦徽记。下摆留有开衩，方便长途跋涉。"
	icon = 'modular_z121/spells/chronomancy/icons/uniforms/march_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/icons/uniforms/march_worn.dmi'
	icon_state = "sanctum_greatcoat"
	item_state = "sanctum_greatcoat"

/obj/item/clothing/head/roguetown/helmet/leather/sanctum_kepi
	name = "零点圣域征召者行军帽"
	desc = "一顶内衬硬革的藏蓝军帽。短檐下缀着磨旧的黄铜徽记，贴头的帽身让人回望时毫无遮挡。"
	icon = 'modular_z121/spells/chronomancy/icons/uniforms/march_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/icons/uniforms/march_worn.dmi'
	icon_state = "sanctum_kepi"
	item_state = "sanctum_kepi"
	body_parts_covered = HAIR|EARS|HEAD
	armor = ARMOR_PADDED
	armor_class = ARMOR_CLASS_LIGHT
	max_integrity = ARMOR_INT_HELMET_STEEL - 30
	block2add = null
	clothing_flags = NONE
	resistance_flags = NONE

// 入职与赫尔墨斯使用同一份配给册，取消时不改变原有装备或扣除宝石。
/proc/chrono_uniform_kits()
	return list(
		"刺绣款" = list(/obj/item/clothing/cloak/zero_sanctum/embroidered, /obj/item/clothing/head/roguetown/roguehood/zero_sanctum/embroidered),
		"行军款" = list(/obj/item/clothing/cloak/zero_sanctum/march, /obj/item/clothing/head/roguetown/helmet/leather/sanctum_kepi),
	)

/proc/chrono_choose_uniform(mob/living/user)
	var/list/kits = chrono_uniform_kits()
	var/choice = tgui_input_list(user, "选一套随你出征的制服。刺绣款配罩袍与兜帽，行军款配皮大衣与军帽。", "零点圣域 · 时序监察院配给册", kits)
	return choice ? kits[choice] : null
