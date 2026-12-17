// 朝圣城住宅沿用 Azure-Peak/Azure-Peak 799a487c 的领取资格。
// Ratwood 的住宅门负责生成随机锁号、登记住户并询问是否领取备用钥匙。
/obj/structure/mineral_door/wood/towner/generic/vagabond
	icon_state = "wcg"
	resident_role = /datum/job/roguetown/orphan // Ratwood 的流浪者职业
	resident_key_type = /obj/item/roguekey/pilgrim/sewer

// 贵族身份是额外的领房条件，已有钥匙的访客仍按正常门锁规则进出。
/obj/structure/mineral_door/wood/towner/generic/two_keys/noble/try_award_resident_key(mob/user)
	if(grant_resident_key && lockid && ishuman(user) && !HAS_TRAIT(user, TRAIT_NOBLE))
		to_chat(user, span_boldnotice("只有贵族才能继承这座宅邸。"))
		return FALSE
	return ..()

/obj/structure/mineral_door/wood/towner/potter
	resident_advclass = list(/datum/advclass/potter)
	lockid = "towner_potter"

/obj/structure/mineral_door/wood/towner/fisher/pilgrim
	resident_advclass = list(/datum/advclass/fisher, /datum/advclass/fishermaster)

/obj/structure/mineral_door/wood/towner/hunter/pilgrim
	resident_advclass = list(/datum/advclass/hunter, /datum/advclass/hunter/spear)
