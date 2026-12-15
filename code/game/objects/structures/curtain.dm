/obj/structure/curtain
	name = "帘子"
	desc = ""
	icon = 'icons/roguetown/misc/structure.dmi'
	var/icon_type = "curtain" // used in making the icon state
	icon_state = "curtain-open"
	color = "#ffffff" // Default color, mappers can easily change it.
	alpha = 255 // Mappers can set this to 200 if they want it slightly see-through
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE_UPPER
	anchored = TRUE
	opacity = 0
	sound_door = TRUE
	sound_opening = TRUE
	density = FALSE
	var/open = TRUE
	var/closedir = 0
	var/directional = FALSE//Do these care about which side you open from in the first place?

/obj/structure/curtain/directional
	icon_state = "curtaindir"
	directional = TRUE//Do these care about which side you open from in the first place?

//Because we don't want existing curtains to update on spawn like this.
/obj/structure/curtain/directional/Initialize(mapload)
	closedir = dir
	update_icon()
	return ..()

//Crafted directional curtain - only openable from one side
/obj/structure/curtain/directional/crafted

/obj/structure/curtain/directional/crafted/OnCrafted(dirin)
	dir = turn(dirin, 180)
	closedir = dir

/obj/structure/curtain/proc/toggle()
	open = !open
	update_icon()

/obj/structure/curtain/update_icon()
	if(!open)
		icon_state = "[icon_type]-closed"
		layer = ABOVE_MOB_LAYER
		set_opacity(TRUE)
		open = FALSE

	else
		icon_state = "[icon_type]-open"
		layer = ABOVE_MOB_LAYER
		set_opacity(FALSE)
		open = TRUE

/obj/structure/curtain/wrench_act(mob/living/user, obj/item/I)
	..()
	default_unfasten_wrench(user, I, 50)
	return TRUE

/obj/structure/curtain/wirecutter_act(mob/living/user, obj/item/I)
	..()
	if(anchored)
		return TRUE

	user.visible_message("<span class='warning'>[user]开始拆开[src]。</span>",
		"<span class='notice'>我开始拆开[src]。</span>", "<span class='hear'>我听见剪裁声。</span>")
	if(I.use_tool(src, user, 50, volume=100) && !anchored)
		to_chat(user, "<span class='notice'>我拆开了[src]。</span>")
		deconstruct()

	return TRUE


/obj/structure/curtain/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	if(directional)
		if(get_dir(src,user) == closedir)
			toggle()
			playsound(loc, 'sound/foley/doors/curtain.ogg', 50, TRUE)
		else
			to_chat(user, span_warning("这些帘子只能从另一侧操作。"))
	else
		toggle()
		playsound(loc, 'sound/foley/doors/curtain.ogg', 50, TRUE)


/obj/structure/curtain/deconstruct(disassembled = TRUE)
	qdel(src)

/obj/structure/curtain/play_attack_sound(damage_amount, damage_type = BRUTE, damage_flag = 0)
	switch(damage_type)
		if(BRUTE)
			if(damage_amount)
				playsound(src.loc, 'sound/blank.ogg', 80, TRUE)
			else
				playsound(loc, 'sound/blank.ogg', 50, TRUE)
		if(BURN)
			playsound(loc, 'sound/blank.ogg', 80, TRUE)

/obj/structure/curtain/attackby(obj/item/dyingbrush, mob/living/user)
	if(!istype(dyingbrush, /obj/item/dye_brush))
		. = ..()
		return
	var/obj/item/dye_brush/brush = dyingbrush
	if(!brush.dye)
		to_chat(user, span_warning("染色刷上没有染料。"))
		return
	if(do_after(user, 2 SECONDS, target = src))
		user.visible_message(span_notice("[user]完成了对[src]的<font color=[brush.dye]>染色</font>。"), \
			span_notice("我完成了对[src]的<font color=[brush.dye]>染色</font>。")
		)
		playsound(loc, "sound/foley/scrubbing[pick(1,2)].ogg", 60, TRUE)
		color = brush.dye

/obj/structure/curtain/red
	color = "#a32121"

/obj/structure/curtain/blue
	color = CLOTHING_BLUE

/obj/structure/curtain/green
	color = CLOTHING_DARK_GREEN

/obj/structure/curtain/brown
	color = CLOTHING_BROWN

/obj/structure/curtain/purple
	color = "#8747b1"

/obj/structure/curtain/magenta
	color = "#962e5c"

/obj/structure/curtain/black
	color = "#414143"

/obj/structure/curtain/drab
	color = CLOTHING_DRAB

/obj/structure/curtain/orange
	color = "#a3622c"

/obj/structure/curtain/yellow
	color = "#a18727"


//This is awful and I apologise.
/obj/structure/curtain/directional/red
	color = "#a32121"

/obj/structure/curtain/directional/blue
	color = CLOTHING_BLUE

/obj/structure/curtain/directional/green
	color = CLOTHING_DARK_GREEN

/obj/structure/curtain/directional/brown
	color = CLOTHING_BROWN

/obj/structure/curtain/directional/purple
	color = "#8747b1"

/obj/structure/curtain/directional/magenta
	color = "#962e5c"

/obj/structure/curtain/directional/black
	color = "#414143"

/obj/structure/curtain/directional/orange
	color = "#a3622c"

/obj/structure/curtain/directional/yellow
	color = "#a18727"

/obj/structure/curtain/directional/drab
	color = CLOTHING_DRAB

// Fancy curtains have their own sprites instead of being tinted.
/obj/structure/curtain/fancy
	name = "华美的蓝色帘子"
	desc = "用上等蓝布制成的装饰帘。"
	icon_type = "curtain_blue"
	icon_state = "curtain_blue-open"
	color = null

/obj/structure/curtain/fancy/cyan
	name = "华美的青色帘子"
	desc = "用上等青布制成的装饰帘。"
	icon_type = "curtain_cyan"
	icon_state = "curtain_cyan-open"

/obj/structure/curtain/fancy/brown
	name = "华美的棕色帘子"
	desc = "用上等棕色布料制成的装饰帘。"
	icon_type = "curtain_brown"
	icon_state = "curtain_brown-open"

/obj/structure/curtain/fancy/green
	name = "华美的绿色帘子"
	desc = "用上等绿布制成的装饰帘。"
	icon_type = "curtain_green"
	icon_state = "curtain_green-open"

/obj/structure/curtain/fancy/purple
	name = "华美的紫色帘子"
	desc = "用上等紫布制成的装饰帘。"
	icon_type = "curtain_purple"
	icon_state = "curtain_purple-open"

/obj/structure/curtain/fancy/red
	name = "华美的红色帘子"
	desc = "用上等红布制成的装饰帘。"
	icon_type = "curtain_red"
	icon_state = "curtain_red-open"

/obj/structure/curtain/fancy/noc
	name = "华美的藏蓝色帘子"
	desc = "深受诺克信徒喜爱的藏蓝色装饰帘。"
	icon_type = "curtain_noc"
	icon_state = "curtain_noc-open"

/obj/structure/curtain/fancy/old
	name = "棕色旧帘子"
	desc = "一幅落满灰尘的棕色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_brown"
	icon_state = "old_curtain_brown-open"

/obj/structure/curtain/fancy/old/beige
	name = "米色旧帘子"
	desc = "一幅落满灰尘的米色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_beige"
	icon_state = "old_curtain_beige-open"

/obj/structure/curtain/fancy/old/red
	name = "红色旧帘子"
	desc = "一幅落满灰尘的红色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_red"
	icon_state = "old_curtain_red-open"

/obj/structure/curtain/fancy/old/blue
	name = "蓝色旧帘子"
	desc = "一幅落满灰尘的蓝色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_blue"
	icon_state = "old_curtain_blue-open"

/obj/structure/curtain/fancy/old/green
	name = "绿色旧帘子"
	desc = "一幅落满灰尘的绿色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_green"
	icon_state = "old_curtain_green-open"

/obj/structure/curtain/fancy/old/purple
	name = "紫色旧帘子"
	desc = "一幅落满灰尘的紫色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_purple"
	icon_state = "old_curtain_purple-open"

/obj/structure/curtain/fancy/sun
	name = "太阳帘"
	desc = "用暖色丝线织成的帘子，把寒意挡在外面。"
	icon_type = "sun_curtain"
	icon_state = "sun_curtain-open"

/obj/structure/curtain/directional/fancy
	name = "华美的蓝色帘子"
	desc = "用上等蓝布制成的装饰帘。"
	icon_type = "curtain_blue"
	icon_state = "curtain_bluedir"
	color = null

/obj/structure/curtain/directional/fancy/cyan
	name = "华美的青色帘子"
	desc = "用上等青布制成的装饰帘。"
	icon_type = "curtain_cyan"
	icon_state = "curtain_cyandir"

/obj/structure/curtain/directional/fancy/brown
	name = "华美的棕色帘子"
	desc = "用上等棕色布料制成的装饰帘。"
	icon_type = "curtain_brown"
	icon_state = "curtain_browndir"

/obj/structure/curtain/directional/fancy/green
	name = "华美的绿色帘子"
	desc = "用上等绿布制成的装饰帘。"
	icon_type = "curtain_green"
	icon_state = "curtain_greendir"

/obj/structure/curtain/directional/fancy/purple
	name = "华美的紫色帘子"
	desc = "用上等紫布制成的装饰帘。"
	icon_type = "curtain_purple"
	icon_state = "curtain_purpledir"

/obj/structure/curtain/directional/fancy/red
	name = "华美的红色帘子"
	desc = "用上等红布制成的装饰帘。"
	icon_type = "curtain_red"
	icon_state = "curtain_reddir"

/obj/structure/curtain/directional/fancy/noc
	name = "华美的藏蓝色帘子"
	desc = "深受诺克信徒喜爱的藏蓝色装饰帘。"
	icon_type = "curtain_noc"
	icon_state = "curtain_nocdir"

/obj/structure/curtain/directional/fancy/old
	name = "棕色旧帘子"
	desc = "一幅落满灰尘的棕色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_brown"
	icon_state = "old_curtain_browndir"

/obj/structure/curtain/directional/fancy/old/beige
	name = "米色旧帘子"
	desc = "一幅落满灰尘的米色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_beige"
	icon_state = "old_curtain_beigedir"

/obj/structure/curtain/directional/fancy/old/red
	name = "红色旧帘子"
	desc = "一幅落满灰尘的红色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_red"
	icon_state = "old_curtain_reddir"

/obj/structure/curtain/directional/fancy/old/blue
	name = "蓝色旧帘子"
	desc = "一幅落满灰尘的蓝色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_blue"
	icon_state = "old_curtain_bluedir"

/obj/structure/curtain/directional/fancy/old/green
	name = "绿色旧帘子"
	desc = "一幅落满灰尘的绿色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_green"
	icon_state = "old_curtain_greendir"

/obj/structure/curtain/directional/fancy/old/purple
	name = "紫色旧帘子"
	desc = "一幅落满灰尘的紫色旧帘子，满是虫蛀的破洞。"
	icon_type = "old_curtain_purple"
	icon_state = "old_curtain_purpledir"

/obj/structure/curtain/directional/fancy/sun
	name = "太阳帘"
	desc = "用暖色丝线织成的帘子，把寒意挡在外面。"
	icon_type = "sun_curtain"
	icon_state = "sun_curtaindir"
