/datum/species/avali
	body_markings = list(
		/datum/body_marking/avali/stripe,
		/datum/body_marking/avali/stripe_detail,
		/datum/body_marking/avali/trim,
		/datum/body_marking/avali/trim_detail,
		/datum/body_marking/avali/trim2,
		/datum/body_marking/avali/trim2_detail,
		/datum/body_marking/avali/claw,
	)
	body_marking_sets = list(
		/datum/body_marking_set/none,
		/datum/body_marking_set/avali_stripe,
		/datum/body_marking_set/avali_trim,
		/datum/body_marking_set/avali_trim2,
		/datum/body_marking_set/avali_layered,
	)

/datum/species/avali/get_random_body_markings(list/features)
	return assemble_body_markings_from_set(GLOB.body_marking_sets_by_type[/datum/body_marking_set/avali_stripe], features, src)

// 无袖片的整件护甲会隐藏手背，也要隐藏对应羽纹。
/obj/item/bodypart/get_markings_overlays(override_color)
	if((is_prosthetic || !is_organic_limb() || (aux_hidden && (body_part & ARMS))) && istype(owner?.dna?.species, /datum/species/avali))
		return
	. = ..()
	if(!(body_part & LEGS) || !istype(owner?.dna?.species, /datum/species/avali))
		return
	var/mob/living/carbon/human/H = owner
	if(!istype(H) || !H.avali_uses_boot_legs())
		return
	for(var/mutable_appearance/part as anything in .)
		if(part.icon_state == "claw_[body_zone]")
			. -= part
			break

// 沿用原来的叠放顺序和染色，仅让手部羽纹随同侧翼手运动，仍由手套和袖口遮挡。
/obj/item/bodypart/get_specific_markings_overlays(list/specific_markings, aux = FALSE, mob/living/carbon/human/human_owner, override_color)
	. = ..()
	if(aux_zone != BODY_ZONE_PRECISE_L_HAND && aux_zone != BODY_ZONE_PRECISE_R_HAND)
		return
	var/datum/species/avali/species = human_owner?.dna?.species
	if(!istype(species))
		return
	// 上臂羽纹随手臂本体绘制。原版默认沿用手背图层，会让羽纹盖到衬衣、护腕和甲片之上。
	if(!aux)
		for(var/mutable_appearance/part as anything in .)
			if(part.icon == 'modular_z121/species/avali/icons/markings.dmi')
				part.layer = -BODY_ADJ_LAYER
		return
	if(!species.can_show_avali_wing(src) || (NO_BODYPART_FEATURES in species.species_traits))
		return
	if(!length(bodypart_features) || !(locate(/datum/bodypart_feature/avali_wing) in bodypart_features))
		return
	var/pose = species.avali_wing_pose()
	for(var/i in 1 to length(specific_markings))
		var/datum/body_marking/avali/marking = GLOB.body_markings[specific_markings[i]]
		if(!istype(marking))
			continue
		var/mutable_appearance/part = .[i]
		part.layer = -HANDS_PART_LAYER + 0.2
		if(pose != "folded")
			part.icon_state = "[marking.icon_state]_[aux_zone]_[pose]"

// 8 + 8 + 6 处身体花纹。其余 6 处随耳、尾器官移动，使用各自的配件槽。
/datum/body_marking/avali
	icon = 'modular_z121/species/avali/icons/markings.dmi'
	gendered = FALSE
	affected_bodyparts = HEAD | CHEST | ARM_LEFT | ARM_RIGHT | HAND_LEFT | HAND_RIGHT | LEG_LEFT | LEG_RIGHT
	default_color = DEFAULT_SECONDARY

/datum/body_marking/avali/stripe
	name = "Avali Stripe"
	icon_state = "stripe"
	default_color = DEFAULT_TERTIARY

/datum/body_marking/avali/stripe_detail
	name = "Avali Stripe Detail"
	icon_state = "stripe_detail"
	affected_bodyparts = HEAD | CHEST | ARM_LEFT | ARM_RIGHT | HAND_LEFT | HAND_RIGHT

/datum/body_marking/avali/trim
	name = "Avali Trim"
	icon_state = "trim"

/datum/body_marking/avali/trim_detail
	name = "Avali Trim Detail"
	icon_state = "trim_detail"
	default_color = DEFAULT_TERTIARY

/datum/body_marking/avali/trim2
	name = "Avali Double Trim"
	icon_state = "trim2"
	affected_bodyparts = HEAD | CHEST | ARM_LEFT | ARM_RIGHT | HAND_LEFT | HAND_RIGHT
	default_color = DEFAULT_TERTIARY

/datum/body_marking/avali/trim2_detail
	name = "Avali Double Trim Detail"
	icon_state = "trim2_detail"
	affected_bodyparts = HEAD | CHEST | ARM_LEFT | ARM_RIGHT | HAND_LEFT | HAND_RIGHT

/datum/body_marking/avali/claw
	name = "Avali Talons"
	icon_state = "claw"
	affected_bodyparts = LEG_LEFT | LEG_RIGHT

/datum/body_marking_set/avali_stripe
	name = "Avali Striped Plumage"
	body_marking_list = list(/datum/body_marking/avali/stripe, /datum/body_marking/avali/stripe_detail, /datum/body_marking/avali/claw)

/datum/body_marking_set/avali_trim
	name = "Avali Edged Plumage"
	body_marking_list = list(/datum/body_marking/avali/trim, /datum/body_marking/avali/trim_detail, /datum/body_marking/avali/claw)

/datum/body_marking_set/avali_trim2
	name = "Avali Double Edged Plumage"
	body_marking_list = list(/datum/body_marking/avali/trim2, /datum/body_marking/avali/trim2_detail, /datum/body_marking/avali/claw)

/datum/body_marking_set/avali_layered
	name = "Avali Layered Plumage"
	body_marking_list = list(/datum/body_marking/avali/stripe, /datum/body_marking/avali/trim, /datum/body_marking/avali/claw)

// 读档时按当前物种和部位校验。保留有效条目的顺序，避免无效花纹影响其余颜色。
/datum/preferences/validate_body_markings()
	if(!istype(pref_species, /datum/species/avali))
		avali_previous_palette = null
		return ..()
	remember_avali_palette()
	for(var/zone in body_markings)
		var/list/markings = body_markings[zone]
		if(!(zone in GLOB.marking_zones) || !islist(markings))
			body_markings -= zone
			continue
		var/list/allowed = marking_list_of_zone_for_species(zone, pref_species)
		for(var/key in markings)
			var/datum/body_marking/marking = allowed[key]
			if(!marking)
				markings -= key
				continue
			markings[key] = sanitize_hexcolor(markings[key], 6, FALSE, marking.get_default_color(features, pref_species))
		if(length(markings) > MAXIMUM_MARKINGS_PER_LIMB)
			markings.Cut(MAXIMUM_MARKINGS_PER_LIMB + 1)
		if(!length(markings))
			body_markings -= zone

// 魔镜会枚举全部耳朵和尾巴子类。装饰不能单独充当器官。
/datum/sprite_accessory/avali_decoration
	abstract_type = /datum/sprite_accessory/avali_decoration
	color_keys = 2

/datum/sprite_accessory/avali_decoration/ear
	abstract_type = /datum/sprite_accessory/avali_decoration/ear
	icon = 'modular_z121/species/avali/icons/ears.dmi'
	relevant_layers = list(BODY_ADJ_LAYER)

/datum/sprite_accessory/avali_decoration/tail
	abstract_type = /datum/sprite_accessory/avali_decoration/tail
	icon = 'modular_z121/species/avali/icons/tail.dmi'
	relevant_layers = list(BODY_BEHIND_LAYER, BODY_FRONT_LAYER)

/datum/sprite_accessory/avali_decoration/ear/pattern
	abstract_type = /datum/sprite_accessory/avali_decoration/ear/pattern
	color_keys = 4
	color_key_names = list("上耳主纹", "上耳副纹", "下耳主纹", "下耳副纹")
	color_key_defaults = list(KEY_MUT_COLOR_THREE, KEY_MUT_COLOR_TWO, KEY_MUT_COLOR_THREE, KEY_MUT_COLOR_TWO)

// 原有双色存档按上耳、下耳排列。拆分主副纹时保留每对耳朵的旧颜色。
/datum/customizer_choice/bodypart_feature/avali/ear_pattern/validate_entry(datum/preferences/prefs, datum/customizer_entry/entry)
	if(istext(entry.accessory_colors))
		var/list/saved = color_string_to_list(entry.accessory_colors)
		if(length(saved) == 2)
			entry.accessory_colors = color_list_to_string(list(saved[1], saved[1], saved[2], saved[2]))
	return ..()

/datum/sprite_accessory/avali_decoration/ear/pattern/stripe
	name = "耳羽条纹"
	icon_state = "ear_stripe"

/datum/sprite_accessory/avali_decoration/ear/pattern/trim
	name = "耳羽镶边"
	icon_state = "ear_trim"

/datum/sprite_accessory/avali_decoration/ear/pattern/trim2
	name = "耳羽双镶边"
	icon_state = "ear_trim2"

/datum/sprite_accessory/avali_decoration/tail/pattern
	abstract_type = /datum/sprite_accessory/avali_decoration/tail/pattern
	color_key_names = list("主纹", "副纹")
	color_key_defaults = list(KEY_MUT_COLOR_THREE, KEY_MUT_COLOR_TWO)

/datum/sprite_accessory/avali_decoration/tail/pattern/stripe
	name = "尾羽条纹"
	icon_state = "tail_stripe"

/datum/sprite_accessory/avali_decoration/tail/pattern/trim
	name = "尾羽镶边"
	icon_state = "tail_trim"

/datum/sprite_accessory/avali_decoration/tail/pattern/trim2
	name = "尾羽双镶边"
	icon_state = "tail_trim2"

/datum/sprite_accessory/avali_decoration/ear/ring
	abstract_type = /datum/sprite_accessory/avali_decoration/ear/ring
	color_keys = 3
	color_key_names = list("环身", "镶边", "坠饰")

/datum/sprite_accessory/avali_decoration/ear/ring/one
	name = "一式耳饰"
	icon_state = "earring1"

/datum/sprite_accessory/avali_decoration/ear/ring/two
	name = "二式耳饰"
	icon_state = "earring2"

/datum/sprite_accessory/avali_decoration/ear/ring/three
	name = "三式耳饰"
	icon_state = "earring3"

/datum/sprite_accessory/avali_decoration/ear/ring/four
	name = "四式耳饰"
	icon_state = "earring4"

/datum/sprite_accessory/avali_decoration/ear/ring/combined
	name = "成套耳饰"
	icon_state = "earring_combined"

/datum/sprite_accessory/avali_decoration/ear/ring/plain
	name = "素面耳环"
	icon_state = "earring_plain"
	color_keys = 1
	color_key_name = "耳环"

/datum/sprite_accessory/avali_decoration/tail/band
	abstract_type = /datum/sprite_accessory/avali_decoration/tail/band
	color_keys = 3
	color_key_names = list("环身", "镶边", "坠饰")

/datum/sprite_accessory/avali_decoration/tail/band/one
	name = "一式尾环"
	icon_state = "tailband1"

/datum/sprite_accessory/avali_decoration/tail/band/two
	name = "二式尾环"
	icon_state = "tailband2"
	color_keys = 2
	color_key_names = list("环身", "镶边")

/datum/sprite_accessory/avali_decoration/tail/band/three
	name = "三式尾环"
	icon_state = "tailband3"

/datum/sprite_accessory/avali_decoration/tail/band/combined
	name = "成套尾环"
	icon_state = "tailband_combined"

/datum/sprite_accessory/avali_decoration/tail/tip
	abstract_type = /datum/sprite_accessory/avali_decoration/tail/tip
	color_keys = 1
	color_key_name = "尾尖"
	color_key_defaults = list(KEY_MUT_COLOR_TWO)

/datum/sprite_accessory/avali_decoration/tail/tip/pointed
	name = "尖形尾尖"
	icon_state = "tailtip_pointed"

/datum/sprite_accessory/avali_decoration/tail/tip/chevron
	name = "人字尾尖"
	icon_state = "tailtip_chevron"
