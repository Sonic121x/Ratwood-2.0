/datum/species/avali
	customizers = list(
		/datum/customizer/organ/eyes/avali,
		/datum/customizer/organ/snout/avali,
		/datum/customizer/organ/ears/avali,
		/datum/customizer/bodypart_feature/avali/crest,
		/datum/customizer/bodypart_feature/avali/ear_pattern,
		/datum/customizer/bodypart_feature/avali/earring,
		/datum/customizer/bodypart_feature/avali/left_wing,
		/datum/customizer/bodypart_feature/avali/right_wing,
		/datum/customizer/organ/tail/avali,
		/datum/customizer/bodypart_feature/avali/tail_pattern,
		/datum/customizer/bodypart_feature/avali/tailtip,
		/datum/customizer/bodypart_feature/avali/tailband,
		/datum/customizer/bodypart_feature/avali/scar,
		/datum/customizer/bodypart_feature/avali/warpaint,
		/datum/customizer/bodypart_feature/avali/eyeliner,
		/datum/customizer/bodypart_feature/underwear,
		/datum/customizer/bodypart_feature/legwear,
		/datum/customizer/organ/testicles/anthro,
		/datum/customizer/organ/penis/anthro,
		/datum/customizer/organ/breasts/animal,
		/datum/customizer/organ/vagina/anthro,
		/datum/customizer/bodypart_feature/pubes/feathered,
		/datum/customizer/bodypart_feature/pits/feathered,
	)

/datum/customizer/organ/eyes/avali
	customizer_choices = list(/datum/customizer_choice/organ/eyes/avali)

/datum/customizer_choice/organ/eyes/avali
	organ_type = /obj/item/organ/eyes/avali
	sprite_accessories = list(/datum/sprite_accessory/eyes/avali)

/datum/customizer/organ/snout/avali
	customizer_choices = list(/datum/customizer_choice/organ/snout/avali)

/datum/customizer_choice/organ/snout/avali
	organ_type = /obj/item/organ/snout/avali
	sprite_accessories = list(/datum/sprite_accessory/snout/avali)

/datum/customizer/organ/ears/avali
	name = "四耳"
	customizer_choices = list(/datum/customizer_choice/organ/ears/avali)

/datum/customizer_choice/organ/ears/avali
	organ_type = /obj/item/organ/ears/avali
	sprite_accessories = list(/datum/sprite_accessory/ears/avali)

/datum/customizer/organ/tail/avali
	name = "羽尾"
	customizer_choices = list(/datum/customizer_choice/organ/tail/avali)

/datum/customizer_choice/organ/tail/avali
	organ_type = /obj/item/organ/tail/avali
	sprite_accessories = list(/datum/sprite_accessory/tail/avali)

/datum/customizer/bodypart_feature/avali
	abstract_type = /datum/customizer/bodypart_feature/avali
	allows_disabling = TRUE
	default_disabled = TRUE

/datum/customizer_choice/bodypart_feature/avali
	abstract_type = /datum/customizer_choice/bodypart_feature/avali

/datum/customizer/bodypart_feature/avali/crest
	name = "冠羽"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/avali/crest)
	allows_disabling = FALSE
	default_disabled = FALSE

/datum/customizer_choice/bodypart_feature/avali/crest
	name = "冠羽"
	feature_type = /datum/bodypart_feature/crest/avali
	sprite_accessories = list(
		/datum/sprite_accessory/head_feature/avali/jay,
		/datum/sprite_accessory/head_feature/avali/bigponytail,
		/datum/sprite_accessory/head_feature/avali/cockatiel,
		/datum/sprite_accessory/head_feature/avali/cockatoo,
		/datum/sprite_accessory/head_feature/avali/dualfeather,
		/datum/sprite_accessory/head_feature/avali/hooked,
		/datum/sprite_accessory/head_feature/avali/longfeather,
		/datum/sprite_accessory/head_feature/avali/punk,
	)

/datum/customizer/bodypart_feature/avali/ear_pattern
	name = "耳羽纹"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/avali/ear_pattern)

/datum/customizer_choice/bodypart_feature/avali/ear_pattern
	name = "耳羽纹"
	feature_type = /datum/bodypart_feature/avali_decoration/ear_pattern
	sprite_accessories = list(
		/datum/sprite_accessory/avali_decoration/ear/pattern/stripe,
		/datum/sprite_accessory/avali_decoration/ear/pattern/trim,
		/datum/sprite_accessory/avali_decoration/ear/pattern/trim2,
	)

/datum/customizer/bodypart_feature/avali/earring
	name = "耳饰"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/avali/earring)

/datum/customizer_choice/bodypart_feature/avali/earring
	name = "耳饰"
	feature_type = /datum/bodypart_feature/avali_decoration/earring
	sprite_accessories = list(
		/datum/sprite_accessory/avali_decoration/ear/ring/one,
		/datum/sprite_accessory/avali_decoration/ear/ring/two,
		/datum/sprite_accessory/avali_decoration/ear/ring/three,
		/datum/sprite_accessory/avali_decoration/ear/ring/four,
		/datum/sprite_accessory/avali_decoration/ear/ring/combined,
		/datum/sprite_accessory/avali_decoration/ear/ring/plain,
	)

/datum/customizer/bodypart_feature/avali/tail_pattern
	name = "尾羽纹"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/avali/tail_pattern)

/datum/customizer_choice/bodypart_feature/avali/tail_pattern
	name = "尾羽纹"
	feature_type = /datum/bodypart_feature/avali_decoration/tail_pattern
	sprite_accessories = list(
		/datum/sprite_accessory/avali_decoration/tail/pattern/stripe,
		/datum/sprite_accessory/avali_decoration/tail/pattern/trim,
		/datum/sprite_accessory/avali_decoration/tail/pattern/trim2,
	)

/datum/customizer/bodypart_feature/avali/tailtip
	name = "尾尖"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/avali/tailtip)
	default_disabled = FALSE

/datum/customizer_choice/bodypart_feature/avali/tailtip
	name = "尾尖"
	feature_type = /datum/bodypart_feature/avali_decoration/tailtip
	sprite_accessories = list(
		/datum/sprite_accessory/avali_decoration/tail/tip/pointed,
		/datum/sprite_accessory/avali_decoration/tail/tip/chevron,
	)

/datum/customizer/bodypart_feature/avali/tailband
	name = "尾环"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/avali/tailband)

/datum/customizer_choice/bodypart_feature/avali/tailband
	name = "尾环"
	feature_type = /datum/bodypart_feature/avali_decoration/tailband
	sprite_accessories = list(
		/datum/sprite_accessory/avali_decoration/tail/band/one,
		/datum/sprite_accessory/avali_decoration/tail/band/two,
		/datum/sprite_accessory/avali_decoration/tail/band/three,
		/datum/sprite_accessory/avali_decoration/tail/band/combined,
	)

/datum/customizer/bodypart_feature/avali/left_wing
	name = "左翼手"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/avali/wing/left)
	allows_disabling = FALSE
	default_disabled = FALSE

/datum/customizer/bodypart_feature/avali/right_wing
	name = "右翼手"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/avali/wing/right)
	allows_disabling = FALSE
	default_disabled = FALSE

/datum/customizer_choice/bodypart_feature/avali/wing
	abstract_type = /datum/customizer_choice/bodypart_feature/avali/wing
	sprite_accessories = list(
		/datum/sprite_accessory/avali_wing/bicolor/tipped,
		/datum/sprite_accessory/avali_wing/bicolor,
		/datum/sprite_accessory/avali_wing/layered,
		/datum/sprite_accessory/avali_wing/layered/tipped,
	)

/datum/customizer_choice/bodypart_feature/avali/wing/left
	name = "左翼手"
	feature_type = /datum/bodypart_feature/avali_wing/left

/datum/customizer_choice/bodypart_feature/avali/wing/right
	name = "右翼手"
	feature_type = /datum/bodypart_feature/avali_wing/right

/datum/customizer/bodypart_feature/avali/scar
	name = "面部疤痕"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/avali/scar)

/datum/customizer_choice/bodypart_feature/avali/scar
	name = "面部疤痕"
	feature_type = /datum/bodypart_feature/face_detail
	sprite_accessories = list(
		/datum/sprite_accessory/face_detail/scar,
		/datum/sprite_accessory/face_detail/scart,
		/datum/sprite_accessory/face_detail/slashedeye_l,
		/datum/sprite_accessory/face_detail/slashedeye_r,
		/datum/sprite_accessory/face_detail/scarhead,
	)

/datum/customizer/bodypart_feature/avali/warpaint
	name = "战纹"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/avali/warpaint)

/datum/customizer_choice/bodypart_feature/avali/warpaint
	name = "战纹"
	feature_type = /datum/bodypart_feature/accessory
	sprite_accessories = list(/datum/sprite_accessory/accessory/warpaint)

/datum/customizer/bodypart_feature/avali/eyeliner
	name = "眼线"
	customizer_choices = list(/datum/customizer_choice/bodypart_feature/avali/eyeliner)

/datum/customizer_choice/bodypart_feature/avali/eyeliner
	name = "眼线"
	feature_type = /datum/bodypart_feature/accessory/avali_eyeliner
	sprite_accessories = list(/datum/sprite_accessory/accessory/eyeliner)

/datum/bodypart_feature/accessory/avali_eyeliner
	feature_slot = "avali_eyeliner"

// 切换造型只继承同名颜色槽。翼尖在三色和五色款间移动，不能按下标复制。
/datum/customizer_choice/bodypart_feature/avali/set_accessory_type(datum/preferences/prefs, new_accessory_type, datum/customizer_entry/entry)
	var/datum/sprite_accessory/previous = SPRITE_ACCESSORY(entry.accessory_type)
	var/list/old_colors = color_string_to_list(entry.accessory_colors)
	. = ..()
	if(!previous || !length(old_colors) || previous.type == entry.accessory_type)
		return
	var/datum/sprite_accessory/current = SPRITE_ACCESSORY(entry.accessory_type)
	var/list/colors = color_string_to_list(entry.accessory_colors)
	for(var/i in 1 to current.color_keys)
		var/key = current.color_keys == 1 ? current.color_key_name : current.color_key_names[i]
		var/index = previous.color_keys == 1 ? (previous.color_key_name == key) : previous.color_key_names.Find(key)
		if(index && index <= length(old_colors))
			colors[i] = sanitize_hexcolor(old_colors[index], 6, TRUE, colors[i])
	entry.accessory_colors = color_list_to_string(colors)

/datum/customizer_choice/bodypart_feature/avali/validate_entry(datum/preferences/prefs, datum/customizer_entry/entry)
	var/datum/customizer/customizer = CUSTOMIZER(entry.customizer_type)
	if(!customizer.allows_disabling)
		entry.disabled = FALSE
	if(!(entry.accessory_type in sprite_accessories))
		entry.accessory_type = null
		entry.accessory_colors = null
	else
		var/datum/sprite_accessory/accessory = SPRITE_ACCESSORY(entry.accessory_type)
		var/list/colors = color_string_to_list(accessory.get_default_colors(color_key_source_list_from_prefs(prefs)))
		var/list/saved = istext(entry.accessory_colors) ? color_string_to_list(entry.accessory_colors) : null
		for(var/i in 1 to min(length(saved), length(colors)))
			colors[i] = sanitize_hexcolor(saved[i], 6, TRUE, colors[i])
		entry.accessory_colors = color_list_to_string(colors)
	return ..()

// 只在本次偏好编辑中保留上一套通用色，不增加存档字段。
/datum/preferences
	var/tmp/list/avali_previous_palette

/datum/preferences/proc/remember_avali_palette()
	avali_previous_palette = list("mcolor" = features["mcolor"], "mcolor2" = features["mcolor2"], "mcolor3" = features["mcolor3"])

/datum/preferences/reset_all_customizer_accessory_colors()
	if(istype(pref_species, /datum/species/avali))
		remember_avali_palette()
	else
		avali_previous_palette = null
	return ..()

/datum/preferences/try_update_mutant_colors()
	if(!istype(pref_species, /datum/species/avali))
		return ..()
	var/list/old_features = avali_previous_palette
	remember_avali_palette()
	if(!update_mutant_colors || !old_features)
		return

	// 只有原本跟随默认色的通道才联动，独立调过的色值由“重置颜色”恢复。
	var/list/current_keys = color_key_source_list_from_prefs(src)
	var/list/old_keys = current_keys.Copy()
	old_keys[KEY_MUT_COLOR_ONE] = old_features["mcolor"]
	old_keys[KEY_MUT_COLOR_TWO] = old_features["mcolor2"]
	old_keys[KEY_MUT_COLOR_THREE] = old_features["mcolor3"]
	old_keys[KEY_SKIN_COLOR] = old_features["mcolor"]
	for(var/datum/customizer_entry/entry as anything in customizer_entries)
		var/datum/sprite_accessory/accessory = SPRITE_ACCESSORY(entry.accessory_type)
		if(!accessory || accessory.color_disabled || !entry.accessory_colors)
			continue
		var/list/colors = color_string_to_list(entry.accessory_colors)
		var/list/old_defaults = color_string_to_list(accessory.get_default_colors(old_keys))
		var/list/new_defaults = color_string_to_list(accessory.get_default_colors(current_keys))
		for(var/i in 1 to min(length(colors), length(old_defaults)))
			if(lowertext(colors[i]) == lowertext(old_defaults[i]))
				colors[i] = new_defaults[i]
		entry.accessory_colors = color_list_to_string(colors)
	for(var/zone in body_markings)
		var/list/markings = body_markings[zone]
		for(var/key in markings)
			var/datum/body_marking/marking = GLOB.body_markings[key]
			if(marking && lowertext(markings[key]) == lowertext(marking.get_default_color(old_features, pref_species)))
				markings[key] = marking.get_default_color(features, pref_species)
