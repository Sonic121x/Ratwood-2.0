/datum/patron/inhumen/baotha
	name = "巴奥莎"
	holy_knife = /obj/item/rogueweapon/huntingknife/idagger/steel/rondel/baotha
	domain = "享乐、放荡、成瘾、碎心"
	desc = "放纵之女是唯一从齐佐屠杀中幸存的雪精灵——这仅仅是因为她当时身处格里莫里亚魔法防护最森严的建筑之中。那场恐怖仪式令她的灵辉痛苦地半锚定、空洞。她的痛苦被香料与粉尘钝化，她的灵魂借亲密得以抚慰。但这永远不够。作为首个因堕落与瘾欲而生、并被其吞噬的魅魔，她在发现一块西昂彗星碎片后，从她所爱的诺克手中将其取走，并登临神位。她的追随者只渴望体验那些足以腐蚀心智的欢愉。"
	worshippers = "寡妇、赌徒、瘾君子、失意恋人、彻底沉沦的娼妓"
	virtues = "色欲、暴食、寻求刺激"
	sins = "贞洁、节制、阴郁"
	mob_traits = list(TRAIT_DEPRAVED, TRAIT_CRACKHEAD)
	miracles = list(/obj/effect/proc_holder/spell/targeted/touch/orison					= CLERIC_ORI,
					/obj/effect/proc_holder/spell/invoked/baothavice					= CLERIC_T0,
					/obj/effect/proc_holder/spell/targeted/touch/loversruin				= CLERIC_T0,
					/obj/effect/proc_holder/spell/invoked/lesser_heal 					= CLERIC_T1,
					/obj/effect/proc_holder/spell/invoked/baothablessings				= CLERIC_T1,
					/obj/effect/proc_holder/spell/invoked/griefflower					= CLERIC_T1,
					/obj/effect/proc_holder/spell/invoked/blood_heal					= CLERIC_T1,
					/obj/effect/proc_holder/spell/invoked/projectile/blowingdust		= CLERIC_T2,
					/obj/effect/proc_holder/spell/invoked/joyride						= CLERIC_T2,
					/obj/effect/proc_holder/spell/invoked/lasthigh						= CLERIC_T3,
					/obj/effect/proc_holder/spell/invoked/painkiller					= CLERIC_T3,
					/obj/effect/proc_holder/spell/invoked/resurrect/baotha				= CLERIC_T4,
	)
	energy_color = COLOR_PATRON_BAOTHA
	confess_lines = list(
		"巴奥莎渴求欢愉！",
		"活着，欢笑，去爱！",
		"巴奥莎就是我的快乐！",
	)
	storyteller = /datum/storyteller/baotha
	sign_icon_state = "sign_Baotha"
/datum/patron/inhumen/baotha/can_pray(mob/living/follower)
	. = ..()
	// Allows prayer in the Zzzzzzzurch(!)
	if(istype(get_area(follower), /area/rogue/indoors/shelter/mountains))
		return TRUE
	// Allows prayer at any heretical cross, but interrupts it when near holy ones.
	for(var/obj/structure/fluff/psycross/cross in view(4, get_turf(follower)))
		if(cross.divine == TRUE)
			to_chat(follower, span_danger("那座遭诅咒的十字架打断了我的祈祷！"))
			return FALSE
		return TRUE
	// Allows prayers in the bath house - whore.
	if(istype(get_area(follower), /area/rogue/indoors/town/bath))
		return TRUE
	// Allows prayers if actively high on drugs.
	if(follower.has_status_effect(/datum/status_effect/buff/ozium) || follower.has_status_effect(/datum/status_effect/buff/moondust) || follower.has_status_effect(/datum/status_effect/buff/moondust_purest) || follower.has_status_effect(/datum/status_effect/buff/druqks) || follower.has_status_effect(/datum/status_effect/buff/starsugar))
		return TRUE
	// Allows prayers if the user is drunk.
	if(follower.has_status_effect(/datum/status_effect/buff/drunk))
		return TRUE
	// Allows praying atop ritual chalk of the god.
	for(var/obj/structure/ritualcircle/baotha in view(1, get_turf(follower)))
		return TRUE
	to_chat(follower, span_danger("若想让巴奥莎听见我的祈祷，我必须身处被遗弃者的教堂、不洁十字附近、镇上的浴场之中、站在绘制的巴奥莎符号之上，或正主动服食药物或饮酒！"))
	return FALSE

#define BAOTHA_SUFFERING_DIVIDER 3.535 // max bonus at 50 pain/bleedrate and pain_mod = 1

/datum/patron/inhumen/baotha/on_lesser_heal(
	mob/living/user,
	mob/living/target,
	message_out,
	message_self,
	conditional_buff,
	situational_bonus,
	is_inhumen
)
	*is_inhumen = TRUE
	*message_out = span_info("自[target]体内迸发出阵阵享乐冲动与炽烈情绪。")
	*message_self = span_notice("一阵令人沉醉的麻醉快感抚平了我的痛苦！")

	if(!ishuman(target))
		*message_self = span_notice("一阵令人沉醉的麻醉快感流遍了我的全身！")
		return

	var/mob/living/carbon/human/human_target = target
	var/bonus = 0

	if(human_target.has_status_effect(/datum/status_effect/buff/druqks) \
	|| human_target.has_status_effect(/datum/status_effect/buff/drunk))
		bonus += 0.5

	if(human_target.get_stress_event(/datum/stressevent/lasthigh))
		bonus += 0.5

	if(!HAS_TRAIT(target, TRAIT_NOPAIN) || HAS_TRAIT(target, TRAIT_CRACKHEAD))
		var/raw_suffering = 0

		for(var/datum/wound/wound in human_target.get_wounds())
			raw_suffering += wound.woundpain + wound.bleed_rate

		var/suffering = sqrt(raw_suffering) / BAOTHA_SUFFERING_DIVIDER
		var/to_add = HAS_TRAIT(target, TRAIT_DEPRAVED) ? suffering : suffering * human_target.physiology.pain_mod
		bonus += min(to_add, 2)

	*conditional_buff = TRUE
	*situational_bonus = bonus

#undef BAOTHA_SUFFERING_DIVIDER
