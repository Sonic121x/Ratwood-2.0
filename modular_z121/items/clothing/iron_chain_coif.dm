/obj/item/clothing/neck/roguetown/chaincoif/iron/full/repair_coverage()
	. = ..()
	// 修复所有档位的破损，放下头巾时仍只防护当前覆盖的部位。
	var/datum/component/adjustable_clothing/adjust = GetComponent(/datum/component/adjustable_clothing)
	if(adjust)
		adjust.flags_removed = NONE
		body_parts_covered_dynamic = adjust.states[adjust.stage].coverage
