/obj/item/clothing/neck/roguetown/chaincoif/iron/full
	var/missing_coif_coverage = NONE

/obj/item/clothing/neck/roguetown/chaincoif/iron/full/proc/set_coif_coverage(new_coverage)
	// 只记录当前穿法本应覆盖、却因破损而失去防护的部位。
	missing_coif_coverage |= body_parts_covered & ~body_parts_covered_dynamic
	body_parts_covered = new_coverage
	body_parts_covered_dynamic = new_coverage & ~missing_coif_coverage

/obj/item/clothing/neck/roguetown/chaincoif/iron/full/ResetAdjust(mob/user)
	set_coif_coverage(initial(body_parts_covered))
	return ..()

/obj/item/clothing/neck/roguetown/chaincoif/iron/full/repair_coverage()
	missing_coif_coverage = NONE
	return ..()
