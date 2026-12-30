/datum/species/avali
	organs = list(
		ORGAN_SLOT_BRAIN = /obj/item/organ/brain,
		ORGAN_SLOT_HEART = /obj/item/organ/heart,
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes/avali,
		ORGAN_SLOT_EARS = /obj/item/organ/ears/avali,
		ORGAN_SLOT_SNOUT = /obj/item/organ/snout/avali,
		ORGAN_SLOT_TAIL = /obj/item/organ/tail/avali,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/avali,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach,
		ORGAN_SLOT_APPENDIX = /obj/item/organ/appendix,
	)

	// 未经过玩家偏好的角色也应有冠羽和一对翼手。
	bodypart_features = list(
		/datum/bodypart_feature/crest/avali,
		/datum/bodypart_feature/avali_wing/left,
		/datum/bodypart_feature/avali_wing/right,
	)

/obj/item/organ/tongue/avali
	name = "阿瓦利舌头"
	desc = "一条细长灵活的舌头，能发出清亮的颤鸣。"

/obj/item/organ/eyes/avali
	name = "阿瓦利眼睛"
	accessory_type = /datum/sprite_accessory/eyes/avali
	eye_color = "#30647A"

/obj/item/organ/ears/avali
	name = "阿瓦利四耳"
	accessory_type = /datum/sprite_accessory/ears/avali

/obj/item/organ/snout/avali
	name = "阿瓦利吻部"
	accessory_type = /datum/sprite_accessory/snout/avali

/obj/item/organ/tail/avali
	accessory_type = /datum/sprite_accessory/tail/avali

// 专属配件和分肢共用画布原点。普通面部装饰仍按 OFFSET_FACE 校准。
/datum/sprite_accessory/eyes/avali
	name = "阿瓦利眼睛"
	icon = 'modular_z121/species/avali/icons/eyes.dmi'
	icon_state = "avali_eyes"

/datum/sprite_accessory/eyes/avali/adjust_appearance_list(list/appearance_list, obj/item/organ/organ, obj/item/bodypart/bodypart, mob/living/carbon/owner)
	return

/datum/sprite_accessory/snout/avali
	name = "阿瓦利吻部"
	icon = 'modular_z121/species/avali/icons/snout.dmi'
	icon_state = "avali_snout"
	color_keys = 2
	color_key_names = list("上吻", "下颚")

/datum/sprite_accessory/snout/avali/adjust_appearance_list(list/appearance_list, obj/item/organ/organ, obj/item/bodypart/bodypart, mob/living/carbon/owner)
	return

/datum/sprite_accessory/ears/avali
	name = "阿瓦利四耳"
	icon = 'modular_z121/species/avali/icons/ears.dmi'
	icon_state = "avali_ears"
	relevant_layers = list(BODY_ADJ_LAYER)
	can_flick = TRUE
	color_keys = 2
	color_key_names = list("上耳", "下耳")

/datum/sprite_accessory/ears/avali/adjust_appearance_list(list/appearance_list, obj/item/organ/organ, obj/item/bodypart/bodypart, mob/living/carbon/owner)
	return

/datum/sprite_accessory/tail/avali
	name = "阿瓦利羽尾"
	icon = 'modular_z121/species/avali/icons/tail.dmi'
	icon_state = "avali_tail"
	can_wag = TRUE
	color_keys = 2
	color_key_names = list("尾羽", "尾腹")

/datum/bodypart_feature/crest/avali
	name = "冠羽"
	accessory_type = /datum/sprite_accessory/head_feature/avali/jay
	accessory_colors = "#D6E2EB#56B9DF"

/datum/sprite_accessory/head_feature/avali
	abstract_type = /datum/sprite_accessory/head_feature/avali
	icon = 'modular_z121/species/avali/icons/crests.dmi'
	relevant_layers = list(BODY_ADJ_LAYER)
	color_keys = 2
	color_key_names = list("冠羽", "羽尖")
	color_key_defaults = list(KEY_MUT_COLOR_ONE, KEY_MUT_COLOR_THREE)

/datum/sprite_accessory/head_feature/avali/adjust_appearance_list(list/appearance_list, obj/item/organ/organ, obj/item/bodypart/bodypart, mob/living/carbon/owner)
	return

/datum/sprite_accessory/head_feature/avali/jay
	name = "松鸦冠"
	icon_state = "crest_jay"

/datum/sprite_accessory/head_feature/avali/bigponytail
	name = "长马尾"
	icon_state = "crest_bigponytail"
	color_keys = 3
	color_key_names = list("冠羽", "羽尖", "内羽")
	color_key_defaults = list(KEY_MUT_COLOR_ONE, KEY_MUT_COLOR_THREE, KEY_MUT_COLOR_TWO)

/datum/sprite_accessory/head_feature/avali/cockatiel
	name = "玄凤冠"
	icon_state = "crest_cockatiel"

/datum/sprite_accessory/head_feature/avali/cockatoo
	name = "葵花冠"
	icon_state = "crest_cockatoo"

/datum/sprite_accessory/head_feature/avali/dualfeather
	name = "双羽"
	icon_state = "crest_dualfeather"

/datum/sprite_accessory/head_feature/avali/hooked
	name = "钩羽"
	icon_state = "crest_hooked"

/datum/sprite_accessory/head_feature/avali/longfeather
	name = "长羽"
	icon_state = "crest_longfeather"

/datum/sprite_accessory/head_feature/avali/punk
	name = "朋克冠"
	icon_state = "crest_punk"
