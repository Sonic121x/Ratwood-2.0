/datum/charflaw/limbloss
	var/lost_zone
	/// The fitted prosthetic that replaces the lost limb.
	var/obj/item/bodypart/prosthetic_type

/datum/charflaw/limbloss/on_mob_creation(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	// Checked on the mob too, as a randomly rolled vice never went through the picker.
	if(!H.can_fit_prosthetics(lost_leg()))
		return
	var/obj/item/bodypart/O = H.get_bodypart(lost_zone)
	if(O)
		O.drop_limb(TRUE)
		qdel(O)
	var/obj/item/bodypart/prosthetic = new prosthetic_type()
	prosthetic.attach_limb(H)

/datum/charflaw/limbloss/fits_preferences(datum/preferences/prefs)
	return prefs.can_fit_prosthetics(lost_leg())

/datum/charflaw/limbloss/proc/lost_leg()
	return lost_zone == BODY_ZONE_L_LEG || lost_zone == BODY_ZONE_R_LEG

/datum/charflaw/limbloss/arm_r
	name = "木臂 (右)"
	desc = "我很久以前就失去了右臂。木制义臂不会流血，也不知疼痛，却容易损坏，握不住武器。<br><i>（与青铜右义臂、青铜魔像不兼容。构装体、人偶和软泥怪不可选。）</i>"
	lost_zone = BODY_ZONE_R_ARM
	prosthetic_type = /obj/item/bodypart/r_arm/prosthetic/woodright/fitted
	point_value = 2

/datum/charflaw/limbloss/arm_l
	name = "木臂 (左)"
	desc = "我很久以前就失去了左臂。木制义臂不会流血，也不知疼痛，却容易损坏，握不住武器。<br><i>（与青铜左义臂、青铜魔像不兼容。构装体、人偶和软泥怪不可选。）</i>"
	lost_zone = BODY_ZONE_L_ARM
	prosthetic_type = /obj/item/bodypart/l_arm/prosthetic/woodleft/fitted
	point_value = 2

/datum/charflaw/limbloss/leg_r
	name = "木腿 (右)"
	desc = "我很久以前就失去了右腿。木制义腿不会流血，也不知疼痛，却容易损坏。<br><i>（与青铜右义腿、青铜魔像不兼容。构装体、人偶、软泥怪、鹰身人及半人马类不可选。）</i>"
	lost_zone = BODY_ZONE_R_LEG
	prosthetic_type = /obj/item/bodypart/r_leg/prosthetic/fitted // The root leg prosthetic is the wooden one.
	point_value = 2

/datum/charflaw/limbloss/leg_l
	name = "木腿 (左)"
	desc = "我很久以前就失去了左腿。木制义腿不会流血，也不知疼痛，却容易损坏。<br><i>（与青铜左义腿、青铜魔像不兼容。构装体、人偶、软泥怪、鹰身人及半人马类不可选。）</i>"
	lost_zone = BODY_ZONE_L_LEG
	prosthetic_type = /obj/item/bodypart/l_leg/prosthetic/fitted // The root leg prosthetic is the wooden one.
	point_value = 2
