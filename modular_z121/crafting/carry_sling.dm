/datum/crafting_recipe/roguetown/leather/container/carry_sling
	name = "载人束带"
	result = /obj/item/carry_sling
	reqs = list(
		/obj/item/natural/hide/cured = 2,
		/obj/item/rope = 1,
	)
	// 铁链和其他特殊绳索不能代替普通绳索。
	subtype_reqs = FALSE
	craftdiff = 2
	verbage_simple = "缝制"
	verbage = "缝制"
