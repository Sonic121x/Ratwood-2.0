/mob/living/carbon/human/species/avali
	race = /datum/species/avali

/datum/species/avali
	name = "Avali"
	id = "avali"
	race_groups = list("Beastvolk")
	desc = "<b>阿瓦利</b><br>\
	阿瓦利身披细羽，生有两对长耳，常结伴穿行于寒冷的山林。他们脚步轻快，擅长侦察，能隔墙向附近的同族传讯。<br>\
	感知、速度各 +1，力量、体质各 -1。<br>\
	天生具备生食习性。肉食和鱼类提供完整营养，其他食物只提供一半。基础饥饿消耗增加 20%。<br>\
	在严寒中降温慢 20%，在酷热中升温快 20%。火焰仍会照常灼伤他们。"
	expanded_desc = "阿瓦利猎手在雪地中追踪猎物时，常分散到山道两侧。即使隔着岩壁，他们也能凭族群共鸣交换消息。\
	这份天赋也会泄露秘密，同一楼层七格内的清醒同族都能听见，哪怕对方正埋伏在暗处。<br><br>\
	他们的翼羽长在手臂上，能在跌落一层时缓冲冲击，落地后需停步一秒。再高的落差就有摔伤的危险。\
	空手时，他们可以握拳出击，也可以伸爪抓挠。手套会挡住爪尖。<br><br>\
	受伤的阿瓦利会用双翼裹住身体，短暂休眠，让身体损伤和一处轻微割伤或淤伤逐渐愈合。\
	休眠时依然会受伤，累计受到 20 点伤害就会惊醒。遇到骨折、大出血等重伤，仍须及时求医。"

	species_traits = list(MUTCOLORS, EYECOLOR)
	inherent_traits = list(TRAIT_RAW_EATER, TRAIT_NOFALLDAMAGE1)
	restricted_quirks = list(/datum/quirk/rawdiet)
	changesource_flags = MIRROR_BADMIN | WABBAJACK | MIRROR_MAGIC | MIRROR_PRIDE | RACE_SWAP | SLIME_EXTRACT
	race_bonus = list(STAT_PERCEPTION = 1, STAT_SPEED = 1, STAT_STRENGTH = -1, STAT_CONSTITUTION = -1)

	limbs_id = "avali"
	limbs_icon_m = 'modular_z121/species/avali/icons/body_m.dmi'
	limbs_icon_f = 'modular_z121/species/avali/icons/body_f.dmi'
	dam_icon = 'icons/roguetown/mob/bodies/dam/dam_male.dmi'
	dam_icon_f = 'icons/roguetown/mob/bodies/dam/dam_female.dmi'
	enflamed_icon = "widefire"
	default_color = "D6E2EB"
	skin_tone_wording = "羽色"

	descriptor_choices = list(
		/datum/descriptor_choice/trait,
		/datum/descriptor_choice/stature,
		/datum/descriptor_choice/height,
		/datum/descriptor_choice/body,
		/datum/descriptor_choice/face,
		/datum/descriptor_choice/face_exp,
		/datum/descriptor_choice/skin_all,
		/datum/descriptor_choice/voice,
		/datum/descriptor_choice/prominent_one_wild,
		/datum/descriptor_choice/prominent_two_wild,
		/datum/descriptor_choice/prominent_three_wild,
		/datum/descriptor_choice/prominent_four_wild,
	)

/datum/species/avali/New()
	. = ..()
	// 护头巾等装备可戴在头部或颈部，两处沿用相同偏移，避免换槽时盖住眼睛和吻部。
	for(var/feature in list(OFFSET_HEAD, OFFSET_HEAD_F, OFFSET_NECK, OFFSET_NECK_F, OFFSET_FACEMASK, OFFSET_FACEMASK_F, OFFSET_GLASSES, OFFSET_FACE, OFFSET_FACE_F, OFFSET_MOUTH, OFFSET_MOUTH_F))
		offset_features[feature] = list(0, -2)

/datum/species/avali/check_roundstart_eligible()
	return TRUE

/datum/species/avali/qualifies_for_rank(rank, list/features)
	return TRUE

/datum/species/avali/get_random_features()
	var/list/features = MANDATORY_FEATURE_LIST
	features["mcolor"] = default_color
	features["mcolor2"] = "FFF6E0"
	features["mcolor3"] = "56B9DF"
	return features

/datum/species/avali/on_species_gain(mob/living/carbon/C, datum/species/old_species, datum/preferences/pref_load)
	. = ..()
	if(ishuman(C))
		var/mob/living/carbon/human/H = C
		RegisterSignal(H, COMSIG_MOB_SAY, PROC_REF(handle_speech))
		RegisterSignal(H, COMSIG_ITEM_DROPPED, PROC_REF(on_avali_item_dropped))
		setup_avali_appearance(H)
		grant_avali_abilities(H)

/datum/species/avali/on_species_loss(mob/living/carbon/human/C, datum/species/new_species, pref_load)
	if(ishuman(C))
		remove_avali_abilities(C)
		clear_avali_appearance(C)
		UnregisterSignal(C, COMSIG_MOB_SAY)
		UnregisterSignal(C, COMSIG_ITEM_DROPPED)
	return ..()
