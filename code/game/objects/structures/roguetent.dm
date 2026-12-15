/obj/structure/roguetent
	parent_type = /obj/structure/tent_component
	name = "帐篷门帘"
	icon = 'icons/turf/roguewall.dmi'
	icon_state = "tent_door1"
	layer = WALL_OBJ_LAYER
	plane = GAME_PLANE
	density = TRUE
	opacity = TRUE
	sound_door = TRUE
	sound_opening = TRUE
	var/base_state = "tent_door"
	var/dismantle_dir
	var/obj/item/refund_material = /obj/item/natural/cloth

/obj/structure/roguetent/update_icon()
	icon_state = get_door_state()
	return ..()

/// Returns the icon state matching whether the flap is open or closed.
/obj/structure/roguetent/proc/get_door_state()
	return density ? "[base_state][pick("1","2")]" : "[base_state]0"

/obj/structure/roguetent/OnCrafted(dirin, mob/user)
	. = ..()
	if(user)
		dismantle_dir = get_dir(src, get_turf(user))

/obj/structure/roguetent/ShiftClick(mob/user)
	if(!parent_tent || !parent_tent.assembled)
		to_chat(user, span_warning("我需要一根尖木棍才能拆下这块门帘。"))
		return TRUE
	
	var/turf/T = get_turf(user)
	if(!T || !T.pseudo_roof)
		to_chat(user, span_warning("只能从帐篷里面拆掉它！"))
		return TRUE

	if(get_dist(user, src) > 1)
		to_chat(user, span_warning("我离得太远了！"))
		return TRUE

	var/confirm = alert(user, "你确定要收起[parent_tent.name]吗？", "拆除", "是", "否")
	if(confirm == "是" && get_dist(user, src) <= 1)
		parent_tent.disassemble_tent(user)
	return TRUE

/obj/structure/roguetent/attackby(obj/item/I, mob/living/user, params)
	if(istype(I, /obj/item/grown/log/tree/stake))
		return try_dismantle(user, I)
	return ..()

/obj/structure/roguetent/proc/try_dismantle(mob/user, obj/item/I)
	if(!istype(I, /obj/item/grown/log/tree/stake))
		to_chat(user, span_warning("我需要一根尖木棍才能拆下这块门帘。"))
		return TRUE
	if(!dismantle_dir)
		dismantle_dir = get_dir(src, get_turf(user))
	if(get_dist(user, src) > 1 || get_dir(src, get_turf(user)) != dismantle_dir)
		to_chat(user, span_warning("我只能从搭建时所在的一侧拆下这块门帘。"))
		return TRUE
	if(alert(user, "拆下这块帐篷门帘？", "拆除", "是", "否") != "是")
		return TRUE
	if(get_dist(user, src) > 1 || get_dir(src, get_turf(user)) != dismantle_dir)
		return TRUE
	user.visible_message(span_notice("[user]开始拆除[src]。"))
	if(!do_after(user, 4 SECONDS, target = src))
		return TRUE
	new /obj/item/grown/log/tree/stick(get_turf(user))
	new refund_material(get_turf(user))
	qdel(src)
	return TRUE

/obj/structure/roguetent/leather
	color = "#7a4a2b"
	refund_material = /obj/item/natural/hide/cured

/// Coloured tent doors, which use "-closed" and "-open" sprites.
/obj/structure/roguetent/colored
	name = "蓝色帐篷门帘"
	desc = "用彩布和木架搭成的帐篷门帘。"
	icon_state = "tentdoor_blue-closed"
	base_state = "tentdoor_blue"

/obj/structure/roguetent/colored/get_door_state()
	return "[base_state]-[density ? "closed" : "open"]"

/obj/structure/roguetent/colored/cyan
	name = "青色帐篷门帘"
	icon_state = "tentdoor_cyan-closed"
	base_state = "tentdoor_cyan"

/obj/structure/roguetent/colored/brown
	name = "棕色帐篷门帘"
	icon_state = "tentdoor_brown-closed"
	base_state = "tentdoor_brown"

/obj/structure/roguetent/colored/green
	name = "绿色帐篷门帘"
	icon_state = "tentdoor_green-closed"
	base_state = "tentdoor_green"

/obj/structure/roguetent/colored/purple
	name = "紫色帐篷门帘"
	icon_state = "tentdoor_purple-closed"
	base_state = "tentdoor_purple"

/obj/structure/roguetent/colored/red
	name = "红色帐篷门帘"
	icon_state = "tentdoor_red-closed"
	base_state = "tentdoor_red"

/obj/structure/roguetent/colored/bluedeco
	name = "金纹蓝色帐篷门帘"
	desc = "用彩布和木架搭成的帐篷门帘，压有金色花纹。"
	icon_state = "tentdoor_bluedeco-closed"
	base_state = "tentdoor_bluedeco"

/obj/structure/roguetent/colored/cyandeco
	name = "金纹青色帐篷门帘"
	desc = "用彩布和木架搭成的帐篷门帘，压有金色花纹。"
	icon_state = "tentdoor_cyandeco-closed"
	base_state = "tentdoor_cyandeco"

/obj/structure/roguetent/colored/browndeco
	name = "金纹棕色帐篷门帘"
	desc = "用彩布和木架搭成的帐篷门帘，压有金色花纹。"
	icon_state = "tentdoor_browndeco-closed"
	base_state = "tentdoor_browndeco"

/obj/structure/roguetent/colored/greendeco
	name = "金纹绿色帐篷门帘"
	desc = "用彩布和木架搭成的帐篷门帘，压有金色花纹。"
	icon_state = "tentdoor_greendeco-closed"
	base_state = "tentdoor_greendeco"

/obj/structure/roguetent/colored/purpledeco
	name = "金纹紫色帐篷门帘"
	desc = "用彩布和木架搭成的帐篷门帘，压有金色花纹。"
	icon_state = "tentdoor_purpledeco-closed"
	base_state = "tentdoor_purpledeco"

/obj/structure/roguetent/colored/reddeco
	name = "金纹红色帐篷门帘"
	desc = "用彩布和木架搭成的帐篷门帘，压有金色花纹。"
	icon_state = "tentdoor_reddeco-closed"
	base_state = "tentdoor_reddeco"

/obj/structure/roguetent/colored/noc
	name = "银纹藏蓝色帐篷门帘"
	desc = "用藏蓝色布料和木架搭成的帐篷门帘，压有银色花纹，深受诺克信徒喜爱。"
	icon_state = "tentdoor_noc-closed"
	base_state = "tentdoor_noc"

/obj/structure/roguetent/proc/open_up(mob/user)
	visible_message(span_info("[user]打开了[src]。"))
	playsound(src, 'sound/foley/equip/rummaging-02.ogg', 100, FALSE)
	density = FALSE
	set_opacity(FALSE)
	update_icon()

/obj/structure/roguetent/proc/close_up(mob/user)
	visible_message(span_info("[user]关上了[src]。"))
	playsound(src, 'sound/foley/equip/rummaging-02.ogg', 100, FALSE)
	density = TRUE
	set_opacity(TRUE)
	update_icon()

/obj/structure/roguetent/attack_hand(mob/living/user)
	. = ..()
	if(.)
		return
	if(!density)
		close_up(user)
	else
		open_up(user)
