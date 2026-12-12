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

// 两款铁制巴尔布特盔的穿戴图和装饰都在 32×32 图集，不能沿用钢盔的 64×64 图层。
/obj/item/clothing/head/roguetown/helmet/heavy/barbute/iron
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/head.dmi'
	worn_x_dimension = 32
	worn_y_dimension = 32
	bloody_icon = 'icons/effects/blood.dmi'

/obj/item/clothing/head/roguetown/helmet/heavy/barbute/visor/iron
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/head.dmi'
	worn_x_dimension = 32
	worn_y_dimension = 32
	bloody_icon = 'icons/effects/blood.dmi'

// 铁制翼饰盔只有物品图。缺少专属穿戴图时，沿用同款翼饰盔的穿戴外观。
/obj/item/clothing/head/roguetown/helmet/winged/iron/build_worn_icon(default_layer, default_icon_file, isinhands, femaleuniform, override_state, female, customi, sleeveindex, boobed_overlay, icon/clip_mask)
	if(!isinhands && !override_state && icon_state == "iwingedcap" && !icon_exists(mob_overlay_icon, icon_state))
		override_state = "wingedcap"
	return ..()

// 巨羽饰使用 64×64 图层。铁盔抬起面甲时仅有 32×32 底图，暂用同尺寸的开面骑士盔。
/obj/item/clothing/head/roguetown/helmet/heavy/knight/iron/greatplume/build_worn_icon(default_layer, default_icon_file, isinhands, femaleuniform, override_state, female, customi, sleeveindex, boobed_overlay, icon/clip_mask)
	if(!isinhands && !override_state && icon_state == "iknight_t" && !icon_exists(mob_overlay_icon, icon_state))
		override_state = "knight_t"
	return ..()
