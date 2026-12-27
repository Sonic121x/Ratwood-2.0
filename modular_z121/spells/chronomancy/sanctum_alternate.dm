/obj/item/clothing/head/roguetown/roguehood/zero_sanctum
	dam_icon = 'modular_z121/spells/chronomancy/hood_damage.dmi'
	dam_icon_state = "sanctumhood"

// 帽形切换只会更换底图。破损时须同步重建裂口，避免旧轮廓悬在领口上方。
/obj/item/clothing/head/roguetown/roguehood/zero_sanctum/on_adjusted(state_type)
	. = ..()
	dam_icon_state = icon_state
	if(obj_broken)
		update_damaged_state()

/obj/item/clothing/cloak/zero_sanctum/embroidered
	name = "零点圣域征召者罩袍（刺绣款）"
	icon = 'modular_z121/spells/chronomancy/embroidered_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/embroidered_worn.dmi'

/obj/item/clothing/head/roguetown/roguehood/zero_sanctum/embroidered
	name = "零点圣域征召者兜帽（刺绣款）"
	icon = 'modular_z121/spells/chronomancy/embroidered_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/embroidered_worn.dmi'

/obj/item/clothing/cloak/zero_sanctum/weathered
	name = "磨损的零点圣域征召者罩袍"
	desc = "罩袍早已褪色，沙漏纹样断线残破，仍隐约可见零点圣域的徽记。"
	icon = 'modular_z121/spells/chronomancy/weathered_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/weathered_worn.dmi'

/obj/item/clothing/head/roguetown/roguehood/zero_sanctum/weathered
	name = "磨损的零点圣域征召者兜帽"
	desc = "兜帽的帽檐处留着细密的缝补痕迹，曾随征召者走过无数错乱的时序。"
	icon = 'modular_z121/spells/chronomancy/weathered_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/weathered_worn.dmi'
