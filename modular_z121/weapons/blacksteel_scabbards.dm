// 普通入鞘由组件拼接图态，直接刷新和武器移出则由鞘本身处理。
// 仅在新图集中有对应的鞘型和刀柄组合时切换，拔出后恢复原图集。
/obj/item/rogueweapon/scabbard/proc/z121_select_blacksteel_scabbard(obj/item/rogueweapon/blade)
	var/blacksteel_icons = 'modular_z121/icon/weapons/blacksteel_scabbards.dmi'
	if(blade && icon_exists(blacksteel_icons, "[initial(icon_state)]_[blade.sheathe_icon]"))
		icon = blacksteel_icons
		return TRUE
	if(icon == blacksteel_icons)
		icon = initial(icon)
		return TRUE
	return FALSE

/obj/item/rogueweapon/scabbard/update_icon(mob/living/user)
	z121_select_blacksteel_scabbard(hol_comp?.sheathed)
	return ..()

// 召回或强制移出只会刷新背带本体。让组件恢复空背带，避免在武器图集中查找背带图态。
/obj/item/rogueweapon/scabbard/gwstrap/update_icon(mob/living/user)
	if(hol_comp && !istype(src, /obj/item/rogueweapon/scabbard/gwstrap/nodachi))
		var/current_icon = hol_comp.sheathed ? hol_comp.sheathed.icon : icon
		if(current_icon == 'modular_z121/icon/weapons/blacksteel32.dmi' || current_icon == 'modular_z121/icon/weapons/blacksteel64.dmi')
			return hol_comp.update_icon(user)
	return ..()

// 物品图使用带鞘护腕，穿戴图和左右袖则按 bracers 读取性别、种族和断肢变体。
/obj/item/clothing/wrists/roguetown/artificedbracers
	icon = 'icons/roguetown/clothing/special/hand.dmi'
	item_state = "bracers"

/obj/item/clothing/wrists/roguetown/artificedbracers/Initialize(mapload)
	. = ..()
	z121_set_bracer_icon()

/obj/item/clothing/wrists/roguetown/bracers/sheathed/Initialize(mapload)
	. = ..()
	z121_set_bracer_icon()

/obj/item/clothing/wrists/roguetown/proc/z121_set_bracer_icon(obj/item/rogueweapon/blade)
	var/state = initial(icon_state)
	if(blade)
		state = "[state]_[blade.sheathe_icon]"
		if(!icon_exists(initial(icon), state))
			state = "bracersheath_combatknife"
	// 每种刀柄仅缓存一张物品图，入鞘和拔刀时都保持穿戴图态不变。
	var/static/list/bracer_icons = list()
	if(!bracer_icons[state])
		var/icon/bracer_icon = new()
		bracer_icon.Insert(icon(initial(icon), state), "bracers")
		bracer_icons[state] = bracer_icon
	icon = bracer_icons[state]
	icon_state = "bracers"

// 破损蒙版从初始物品图集取样，使用其中的空鞘轮廓。
/obj/item/clothing/wrists/roguetown/update_damaged_state()
	if(!obj_broken || initial(icon_state) != "bracersheath" || icon_state != "bracers")
		return ..()
	var/worn_state = icon_state
	icon_state = initial(icon_state)
	. = ..()
	icon_state = worn_state

/datum/component/holster/update_icon(atom/source, mob/living/user)
	if(!use_icons)
		return ..()
	if(istype(parent, /obj/item/clothing/wrists/roguetown/bracers/sheathed) || istype(parent, /obj/item/clothing/wrists/roguetown/artificedbracers))
		var/obj/item/clothing/wrists/roguetown/wrist_guard = parent
		return wrist_guard.z121_set_bracer_icon(sheathed)
	// 黑钢护腕也能收纳短刀，护腕图集只有现成的战斗刀柄。
	if(istype(parent, /obj/item/clothing/wrists/roguetown/bracers/arbiter) && istype(sheathed, /obj/item/rogueweapon/huntingknife/combat/messer/blacksteel))
		var/obj/item/bracers = parent
		bracers.icon_state = "bracersheath_combatknife"
		return
	var/obj/item/rogueweapon/scabbard/scabbard = parent
	if(istype(scabbard) && scabbard.z121_select_blacksteel_scabbard(sheathed) && isliving(source))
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
