// 普通入鞘由组件拼接图态，直接刷新和武器移出则由鞘本身处理。
// 仅在新图集中有对应的鞘型和刀柄组合时切换，拔出后恢复原图集。
/obj/item/rogueweapon/scabbard/proc/z121_select_scabbard_icon(obj/item/rogueweapon/blade)
	var/blacksteel_icons = 'modular_z121/icon/weapons/blacksteel_scabbards.dmi'
	var/diamond_icons = 'modular_z121/weapons/diamond_sword.dmi'
	var/scabbard_icons = istype(blade, /obj/item/rogueweapon/sword/diamond) ? diamond_icons : blacksteel_icons
	if(blade && icon_exists(scabbard_icons, "[initial(icon_state)]_[blade.sheathe_icon]"))
		icon = scabbard_icons
		return TRUE
	if(icon == blacksteel_icons || icon == diamond_icons)
		icon = initial(icon)
		return TRUE
	return FALSE

/obj/item/rogueweapon/scabbard/update_icon(mob/living/user)
	z121_select_scabbard_icon(hol_comp?.sheathed)
	return ..()

// 召回或强制移出只会刷新背带本体。让组件恢复空背带，避免在武器图集中查找背带图态。
/obj/item/rogueweapon/scabbard/gwstrap/update_icon(mob/living/user)
	if(hol_comp && !istype(src, /obj/item/rogueweapon/scabbard/gwstrap/nodachi))
		var/current_icon = hol_comp.sheathed ? hol_comp.sheathed.icon : icon
		if(current_icon == 'modular_z121/icon/weapons/blacksteel32.dmi' || current_icon == 'modular_z121/icon/weapons/blacksteel64.dmi' || current_icon == 'modular_z121/weapons/diamond_sword.dmi')
			return hol_comp.update_icon(user)
	return ..()

/datum/component/holster/update_icon(atom/source, mob/living/user)
	if(!use_icons)
		return ..()
	// 黑钢护腕也能收纳短刀，护腕图集只有现成的战斗刀柄。
	if(istype(parent, /obj/item/clothing/wrists/roguetown/bracers/arbiter) && istype(sheathed, /obj/item/rogueweapon/huntingknife/combat/messer/blacksteel))
		var/obj/item/bracers = parent
		bracers.icon_state = "bracersheath_combatknife"
		return
	var/obj/item/rogueweapon/scabbard/scabbard = parent
	if(istype(scabbard) && scabbard.z121_select_scabbard_icon(sheathed) && isliving(source))
		// eat_sword 直接调用时，操作者在第一个参数。传给原逻辑以同步手持、腰挂和背挂。
		return ..(scabbard, source)
	return ..()

/obj/item/rogueweapon/scabbard/gwstrap/nodachi/ComponentInitialize()
	valid_blades = valid_blades | list(/obj/item/rogueweapon/greatsword/nodachi/blacksteel)
	return ..()

// 普通巨型武器背带直接显示武器。只有黑钢野太刀装入专鞘时才使用带鞘图。
/datum/component/holster/gwstrap/update_icon(mob/living/user)
	var/obj/item/rogueweapon/scabbard/gwstrap/nodachi/saya = parent
	if(istype(saya) && istype(sheathed, /obj/item/rogueweapon/greatsword/nodachi/blacksteel))
		return saya.update_icon(isliving(user) ? user : null)
	return ..()

/obj/item/rogueweapon/scabbard/gwstrap/nodachi/update_icon(mob/living/user)
	if(!istype(hol_comp?.sheathed, /obj/item/rogueweapon/greatsword/nodachi/blacksteel))
		return ..()
	. = ..(null)
	icon = 'modular_z121/icon/weapons/blacksteel_saya.dmi'
	icon_state = "bs_saya1"
	if(user)
		user.update_inv_back()
