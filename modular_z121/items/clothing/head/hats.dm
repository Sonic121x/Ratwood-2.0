/obj/item/clothing/head/roguetown/expmagichat
	name = "爆裂魔法师之帽"
	desc = "一顶华丽的法师帽。"
	icon = 'modular_z121/icon/clothes/mmhaticon.dmi'
	mob_overlay_icon = 'modular_z121/icon/clothes/onhead/mmhaticon.dmi'
	icon_state = "mmhaticon"
	item_state = "mmhaticon"
	flags_inv = HIDEEARS
	sewrepair = TRUE
	var/hides_ears = TRUE

/obj/item/clothing/head/roguetown/expmagichat/MiddleClick(mob/user, params)
	. = ..()
	hides_ears = !hides_ears
	flags_inv = hides_ears ? HIDEEARS : null
