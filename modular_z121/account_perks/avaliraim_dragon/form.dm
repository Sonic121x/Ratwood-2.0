/mob/living/carbon/human/species/wildshape/avaliraim_dragon
	name = "西方幼龙"
	desc = "一只短吻的小龙，背生一对膜翼，细长的尾巴末端像枚小小的箭头。"
	race = /datum/species/z121_avaliraim_dragon
	footstep_type = FOOTSTEP_MOB_CLAW
	wildshape_icon = 'modular_z121/account_perks/avaliraim_dragon/icons/dragon.dmi'
	wildshape_icon_state = "idle"
	pixel_x = -8
	pixel_y = -4
	rotate_on_lying = FALSE
	var/list/dragon_style
	var/dragon_pose = "idle"
	var/dragon_wagging = FALSE
	var/dragon_held = FALSE

// 龙形没有普通兽形自带的神术等级和祷告指令。原有职业法术仍由心智持有。
/mob/living/carbon/human/species/wildshape/avaliraim_dragon/gain_inherent_skills()
	var/mob/living/carbon/human/body = stored_mob
	if(!mind || !istype(body))
		return
	real_name = client?.prefs?.wildshape_name ? "西方幼龙（[body.real_name]）" : "西方幼龙"
	name = real_name
	STASTR = 5
	STACON = 8
	STASPD = 14
	STAPER = 13
	STAINT = body.STAINT
	STAWIL = body.STAWIL
	var/datum/skill_holder/dragon_skills = ensure_skills()
	dragon_skills.known_skills = stored_skills.Copy()
	dragon_skills.skill_experience = stored_experience.Copy()
	max_energy = body.max_energy
	max_stamina = body.max_stamina
	energy = body.energy
	stamina = body.stamina
	last_fatigued = body.last_fatigued
	update_energy_hud()
	update_stamina_hud()
	// 原版变形会在此回调结束后同步虔诚值。仅为已有虔诚的角色提供容器。
	if(body.devotion && patron)
		if(!devotion)
			devotion = new /datum/devotion(src, patron)
		devotion.level = body.devotion.level
		devotion.last_level = devotion.level
		devotion.suppress_grants = TRUE
		devotion.able_to_progress = FALSE
	// 这些能力都是身体指令，无需通过原版的逐对法术比较移除旧法术。
	stored_spells = list()
	z121_refresh_dragon()
	to_chat(src, span_notice("我化作了一只西方幼龙。再次使用「化龙」就能恢复原形。"))

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/wildshape_untransform(dead, gibbed)
	var/mob/living/carbon/human/body = stored_mob
	if(z121_dragon_changing || QDELETED(body) || !mind || mind.current != src)
		return
	z121_dragon_changing = TRUE
	z121_release_dragon()
	z121_reset_dragon_actions()
	// 只移除 wildshape_transformation 额外授予的兽语来源，保留原本会说的语言。
	var/list/old_sources = stored_language?.languages[/datum/language/beast]
	if(!(LANGUAGE_SOURCE_GENERIC in old_sources))
		remove_language(/datum/language/beast)
	body.energy = clamp(energy, 0, body.max_energy)
	body.stamina = stamina
	body.last_fatigued = last_fatigued
	// 原版还原负责转移装备、伤势、死亡状态和心智，并删除龙形。
	. = ..()
	if(!QDELETED(body))
		body.update_stamina_hud()
		body.update_energy_hud()

/mob/living/carbon/human/proc/z121_apply_dragon_style()
	return

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/z121_apply_dragon_style()
	if(!z121_is_dragon_account())
		return
	dragon_style = z121_current_dragon_style()
	z121_refresh_dragon()

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_refresh_dragon()
	if(QDELETED(src) || z121_dragon_changing)
		return
	icon = z121_dragon_icon(dragon_style, dragon_pose, dragon_wagging)
	icon_state = ""
	if(dragon_held && istype(loc, /obj/item/clothing/head/mob_holder/avaliraim_dragon))
		var/obj/item/clothing/head/mob_holder/avaliraim_dragon/cradle = loc
		cradle.update_visuals(src)

// 人形的延迟肢体刷新不能把人形身体画在龙的像素图上。
/mob/living/carbon/human/species/wildshape/avaliraim_dragon/render_bodypart(obj/item/bodypart/BP)
	BP.update_limb()
	return list()

/datum/species/z121_avaliraim_dragon
	name = "西方幼龙"
	id = "z121_avaliraim_dragon"
	changesource_flags = NONE
	species_traits = list(NO_UNDERWEAR, NO_ORGAN_FEATURES, NO_BODYPART_FEATURES)
	inherent_traits = list(TRAIT_NIGHT_VISION, TRAIT_HARDDISMEMBER, TRAIT_WILD_EATER)
	inherent_biotypes = MOB_HUMANOID
	no_equip = list(SLOT_SHIRT, SLOT_HEAD, SLOT_WEAR_MASK, SLOT_ARMOR, SLOT_GLOVES, SLOT_SHOES, SLOT_PANTS, SLOT_CLOAK, SLOT_BELT, SLOT_BACK_R, SLOT_BACK_L, SLOT_S_STORE)
	nojumpsuit = TRUE
	sexes = TRUE
	organs = list(
		ORGAN_SLOT_BRAIN = /obj/item/organ/brain,
		ORGAN_SLOT_HEART = /obj/item/organ/heart,
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes/night_vision,
		ORGAN_SLOT_EARS = /obj/item/organ/ears,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach,
		ORGAN_SLOT_APPENDIX = /obj/item/organ/appendix,
	)

/datum/species/z121_avaliraim_dragon/regenerate_icons(mob/living/carbon/human/H)
	var/mob/living/carbon/human/species/wildshape/avaliraim_dragon/dragon = H
	if(!istype(dragon))
		return FALSE
	dragon.z121_refresh_dragon()
	return TRUE

/datum/species/z121_avaliraim_dragon/handle_body(mob/living/carbon/human/H)
	H.remove_overlay(BODY_LAYER)
	H.remove_overlay(ABOVE_BODY_FRONT_LAYER)

/datum/species/z121_avaliraim_dragon/update_damage_overlays(mob/living/carbon/human/H)
	H.remove_overlay(DAMAGE_LAYER)
	return TRUE

// 拟态会创建第二个藏身容器，在消耗法力前阻止叠加。其他职业法术仍沿用原有检查。
/obj/effect/proc_holder/spell/targeted/shapeshift/cast_check(skipcharge, mob/user = usr)
	if(istype(user, /mob/living/carbon/human/species/wildshape/avaliraim_dragon))
		to_chat(user, span_warning("我得先解除龙形，再变成其他形态。"))
		return FALSE
	return ..()
