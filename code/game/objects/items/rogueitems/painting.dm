
/obj/item/rogue/painting
	name = "画作"
	icon_state = "painting"
	desc = ""
	w_class = WEIGHT_CLASS_NORMAL
	static_price = TRUE
	sellprice = 100
	icon = 'icons/roguetown/items/misc.dmi'
	var/deployed_structure = /obj/structure/fluff/walldeco/painting
	display_category = ITEM_CAT_DECORATION //This painting is pure loot and has no recipe, so it must be labeled seperately

/obj/item/rogue/painting/attack_turf(turf/T, mob/living/user)
	if(isclosedturf(T))
		if(get_dir(T,user) in GLOB.cardinals)
			to_chat(user, span_warning("我把[src]挂到了墙上。"))
			var/obj/structure/S = new deployed_structure(user.loc)
			switch(get_dir(T,user))
				if(NORTH)
					S.pixel_y = -32
				if(SOUTH)
					S.pixel_y = 32
				if(WEST)
					S.pixel_x = 32
				if(EAST)
					S.pixel_x = -32
			qdel(src)
			return
	..()

/obj/structure/fluff/walldeco/painting
	name = "模糊的画作"
	desc = "作者不详，题材不详。也许是对某具尸体的纪念，这具尸体在通往此现实的道路上曾遭践踏。"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "painting_deployed"
	anchored = TRUE
	density = FALSE
	max_integrity = 0
	layer = ABOVE_MOB_LAYER
	var/stolen_painting = /obj/item/rogue/painting

/obj/structure/fluff/walldeco/painting/attack_hand(mob/user)
	if(do_after(user, 30, target = src))
		var/obj/item/I = new stolen_painting(user.loc)
		user.put_in_hands(I)
		qdel(src)
		return
	..()

/obj/structure/fluff/walldeco/painting/queen
	name = "亚历克西娅女王画像"
	desc = "画中是费伦提亚的亚历克西娅一世“正直者”瓦尔蒙女王。二十年前，在其父马蒂梅奥国王被巴奥莎魅魔诱惑后，她起兵反叛，并以异端罪名将其绑上十字架焚烧。"
	icon_state = "queenpainting_deployed"
	stolen_painting = /obj/item/rogue/painting/queen

/obj/item/rogue/painting/queen
	icon_state = "queenpainting"
	name = "亚历克西娅女王画像"
	desc = "画中是费伦提亚的亚历克西娅一世“正直者”瓦尔蒙女王。二十年前，在其父马蒂梅奥国王被巴奥莎魅魔诱惑后，她起兵反叛，并以异端罪名将其绑上十字架焚烧。这些大量复制的画作已经贬值。"
	dropshrink = 0.5
	sellprice = 200
	deployed_structure = /obj/structure/fluff/walldeco/painting/queen

/obj/item/rogue/painting/seraphina
	icon_state = "seraphinapainting"
	name = "圣职者塞拉菲娜画像"
	desc = "画中是圣职者塞拉菲娜，她是阿斯特拉塔太阳教派的首任领袖，在普赛顿消失后统一了诸神的十个教派。她被视为信仰的伟大统一者，正值千年前腐朽纪元开启之时。"
	dropshrink = 0.5
	sellprice = 200
	deployed_structure = /obj/structure/fluff/walldeco/painting/seraphina

/obj/structure/fluff/walldeco/painting/seraphina
	name = "圣职者塞拉菲娜画像"
	desc = "画中是圣职者塞拉菲娜，她是阿斯特拉塔太阳教派的首任领袖，在普赛顿消失后统一了诸神的十个教派。她被视为信仰的伟大统一者，正值千年前腐朽纪元开启之时。"
	icon_state = "seraphinapainting_deployed"
	stolen_painting = /obj/item/rogue/painting/seraphina

/obj/item/rogue/painting/skullzhg
	icon_state = "skullpainting"
	name = "阴森画作"
	desc = "一幅描绘铺着桌布的桌上放有枝形烛台和人头骨的画作，既适度阴森又不失品味。勿忘人终有一死。"
	sellprice = 200
	deployed_structure = /obj/structure/fluff/walldeco/painting/skull

/obj/structure/fluff/walldeco/painting/skull
	name = "阴森画作"
	desc = "一幅描绘铺着桌布的桌上放有枝形烛台和人头骨的画作，既适度阴森又不失品味。勿忘人终有一死。"
	icon_state = "skullpainting_deployed"
	stolen_painting = /obj/item/rogue/painting/skullzhg

/obj/item/rogue/painting/moon
	icon_state = "moonpainting"
	name = "画作《月下海岸》"
	desc = "画中，月光洒在崎岖的海岸上。"
	sellprice = 40
	deployed_structure = /obj/structure/fluff/walldeco/painting/moon

/obj/structure/fluff/walldeco/painting/moon
	name = "画作《月下海岸》"
	desc = "画中，月光洒在崎岖的海岸上。"
	icon_state = "moonpainting_deployed"
	stolen_painting = /obj/item/rogue/painting/moon

/obj/item/rogue/painting/flower
	icon_state = "flowerpainting"
	name = "画作《瓶花》"
	desc = "画中，灯笼映亮了一瓶鲜花。"
	sellprice = 40
	deployed_structure = /obj/structure/fluff/walldeco/painting/flower

/obj/structure/fluff/walldeco/painting/flower
	name = "画作《瓶花》"
	desc = "画中，灯笼映亮了一瓶鲜花。"
	icon_state = "flowerpainting_deployed"
	stolen_painting = /obj/item/rogue/painting/flower

/obj/item/rogue/painting/dawn
	icon_state = "dawnpainting"
	name = "画作《灿烂黎明》"
	desc = "画中是阿斯特拉塔带来的灿烂黎明。"
	sellprice = 40
	deployed_structure = /obj/structure/fluff/walldeco/painting/dawn

/obj/structure/fluff/walldeco/painting/dawn
	name = "画作《灿烂黎明》"
	desc = "画中是阿斯特拉塔带来的灿烂黎明。"
	icon_state = "dawnpainting_deployed"
	stolen_painting = /obj/item/rogue/painting/dawn

/obj/item/rogue/painting/vamp
	name = "威廉·德拉戈维拉画像"
	desc = "一幅古老的肖像画。画中的男人面目可怖，看上去倒是颇有生气。"
	icon = 'icons/roguetown/misc/domotan/painting_vamp.dmi'
	icon_state = "painting_vamp1"
	sellprice = 90
	deployed_structure = /obj/structure/fluff/walldeco/painting/vamp

/obj/structure/fluff/walldeco/painting/vamp
	name = "威廉·德拉戈维拉画像"
	desc = "一幅古老的肖像画。画中的男人面目可怖，看上去倒是颇有生气。"
	icon = 'icons/roguetown/misc/domotan/painting_vamp.dmi'
	icon_state = "painting_vamp1_deployed"
	stolen_painting = /obj/item/rogue/painting/vamp

/obj/item/rogue/painting/vamp/two
	name = "伊翁·德拉戈维拉画像"
	desc = "一幅古老的肖像画，画中是一位早已被世人遗忘的领主。"
	icon_state = "painting_vamp2"
	deployed_structure = /obj/structure/fluff/walldeco/painting/vamp/two

/obj/structure/fluff/walldeco/painting/vamp/two
	name = "伊翁·德拉戈维拉画像"
	desc = "一幅古老的肖像画，画中是一位早已被世人遗忘的领主。"
	icon_state = "painting_vamp2_deployed"
	stolen_painting = /obj/item/rogue/painting/vamp/two

/obj/item/rogue/painting/vamp/three
	name = "乌尔苏拉·德拉戈维拉画像"
	desc = "一幅古老的肖像画，画中女子有一头乌黑的秀发。"
	icon_state = "painting_vamp3"
	deployed_structure = /obj/structure/fluff/walldeco/painting/vamp/three

/obj/structure/fluff/walldeco/painting/vamp/three
	name = "乌尔苏拉·德拉戈维拉画像"
	desc = "一幅古老的肖像画，画中女子有一头乌黑的秀发。"
	icon_state = "painting_vamp3_deployed"
	stolen_painting = /obj/item/rogue/painting/vamp/three

/obj/item/rogue/painting/vamp/four
	name = "安东·德拉戈维拉画像"
	desc = "一幅古老的肖像画，画中是一位早已被世人遗忘的领主。"
	icon_state = "painting_vamp4"
	deployed_structure = /obj/structure/fluff/walldeco/painting/vamp/four

/obj/structure/fluff/walldeco/painting/vamp/four
	name = "安东·德拉戈维拉画像"
	desc = "一幅古老的肖像画，画中是一位早已被世人遗忘的领主。"
	icon_state = "painting_vamp4_deployed"
	stolen_painting = /obj/item/rogue/painting/vamp/four
