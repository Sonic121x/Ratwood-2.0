// 追加到共用的普通尾巴列表，保留原有默认外观和存档路径。
/datum/customizer_choice/organ/tail/New()
	. = ..()
	if(type in list(
		/datum/customizer_choice/organ/tail/axian,
		/datum/customizer_choice/organ/tail/lizard,
		/datum/customizer_choice/organ/tail/anthro,
		/datum/customizer_choice/organ/tail/demihuman,
	))
		sprite_accessories |= typesof(/datum/sprite_accessory/tail/wide)

// 64×32 贴图居中对齐 32×32 的角色。基类本身也是可选的单色蓬松尾。
/datum/sprite_accessory/tail/wide
	name = "蓬松大尾"
	icon = 'modular_z121/species/icons/tails64x32.dmi'
	icon_state = "bigandfluffy"
	pixel_x = -16

// 原图使用文字色层名，摇尾时切换前缀。沿用尾巴原有的前后分层和外观缓存。
/datum/sprite_accessory/tail/wide/generate_icon_state(overlay_icon_state, color_list, passed_layer, suffix)
	var/static/list/channels = list("primary", "secondary", "tertiary")
	var/prefix = overlay_icon_state == "[icon_state]_wagging" ? "m_waggingtail" : "m_tail"
	var/icon/result
	for(var/index in 1 to color_keys)
		var/icon/part = icon(icon, "[prefix]_[icon_state]_[suffix]_[channels[index]]")
		part.Blend(color_list[index], ICON_MULTIPLY)
		if(!result)
			result = part
		else
			result.Blend(part, ICON_OVERLAY)
	result.GetPixel(1, 1)
	return result

/datum/sprite_accessory/tail/wide/shark
	name = "巨鲨尾"
	icon_state = "large-shark"
	color_keys = 3
	color_key_names = list("尾巴", "鳍尖", "腹侧")

/datum/sprite_accessory/tail/wide/shark/finless
	name = "巨鲨尾（无背鳍）"
	icon_state = "large-shark-finless"

/datum/sprite_accessory/tail/wide/shark/striped
	name = "巨鲨尾（条纹）"
	icon_state = "large-shark-s"
	color_key_names = list("尾巴", "条纹", "腹侧")

/datum/sprite_accessory/tail/wide/shark/striped/finless
	name = "巨鲨尾（条纹无背鳍）"
	icon_state = "large-shark-finless-s"

/datum/sprite_accessory/tail/wide/longstalker
	name = "花纹卷尾"
	icon_state = "longstalker"
	color_keys = 2
	color_key_names = list("尾巴", "花纹")
	can_wag = TRUE

/datum/sprite_accessory/tail/wide/seikret
	name = "三色羽尾（下垂）"
	icon_state = "seikret"
	color_keys = 3
	color_key_names = list("下层尾羽", "中层尾羽", "上层尾羽")

/datum/sprite_accessory/tail/wide/seikret/alt
	name = "三色羽尾（平展）"
	icon_state = "seikret_alt"
