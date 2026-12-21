/mob/living/carbon/human
	var/obj/item/clothing/suit/roguetown/armor/skin_armor/harpy_skin/harpy_foot_skin

/datum/species/harpy/proc/remove_harpy_foot_skin_on_species_loss(mob/living/carbon/C, datum/species/new_species)
	if(ishuman(C) && !istype(new_species, /datum/species/harpy))
		var/mob/living/carbon/human/H = C
		H.set_harpy_foot_skin(FALSE)

/mob/living/carbon/human/proc/set_harpy_foot_skin(present)
	if(present)
		if(!QDELETED(harpy_foot_skin))
			return
		harpy_foot_skin = new
	else
		if(!harpy_foot_skin)
			return
		QDEL_NULL(harpy_foot_skin)

	var/obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/ward = skin_armor
	if(istype(ward))
		ward.recalculate_coverage()

/obj/item/clothing/suit/roguetown/armor/skin_armor/harpy_skin/proc/heal_during_sleep(mob/living/carbon/human/wearer, amount = max_integrity)
	if(QDELETED(src) || (obj_integrity >= max_integrity && !obj_broken))
		return

	obj_integrity = min(obj_integrity + amount, max_integrity)
	if(obj_integrity < max_integrity)
		to_chat(wearer, "我能感觉到双脚的皮肤正在愈合……")
		return

	obj_broken = FALSE
	to_chat(wearer, span_notice("我双脚的皮肤已经完全愈合了。"))
	wearer.balloon_alert(wearer, "足部表皮已愈合")

/obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward
	/// 仅记录本可防护、但让给哈比表皮的部位，便于失去表皮时恢复覆盖。
	var/coverage_under_harpy_skin = NONE

/obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/proc/apply_coverage_with_harpy_skin(coverage, preserve_damage)
	if(preserve_damage)
		coverage &= (body_parts_covered_dynamic | coverage_under_harpy_skin)
	coverage_under_harpy_skin = ward_owner.harpy_foot_skin ? (coverage & ward_owner.harpy_foot_skin.body_parts_inherent) : NONE
	body_parts_covered_dynamic = coverage & ~coverage_under_harpy_skin
