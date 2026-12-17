// Pilgrim's room and machine layout follows Azure Peak 799a487c.
// The map uses Ratwood equipment and shops. These locks have no shared Ratwood key.
/obj/item/roguekey/pilgrim
	icon_state = "brownkey"

/obj/item/roguekey/pilgrim/brewer
	name = "酒坊栅门钥匙"
	lockid = "brewerfence"

/obj/item/roguekey/pilgrim/druid
	name = "德鲁伊树屋钥匙"
	lockid = "druidtree"

/obj/item/roguekey/pilgrim/fort
	name = "锈蚀的要塞钥匙"
	icon_state = "rustkey"
	lockid = "skellydungeon1"

/obj/item/roguekey/pilgrim/evidence
	name = "村卫证物室钥匙"
	lockid = "hamguardsevidence"

/obj/item/roguekey/pilgrim/guard
	name = "村卫钥匙"
	lockid = "hamguards"

/obj/item/roguekey/pilgrim/tunnel
	name = "村落地道钥匙"
	lockid = "hamtunnels"

/obj/item/roguekey/pilgrim/market
	name = "村落货郎钥匙"
	lockid = "hamvendor"

/obj/item/roguekey/pilgrim/gate
	name = "贵族宅邸大门钥匙"
	lockid = "noblehome1gate"

/obj/item/roguekey/pilgrim/college
	name = "旧学院钥匙"
	lockid = "oldcollege"

/obj/item/roguekey/pilgrim/dorm
	name = "旧宿舍钥匙"
	lockid = "oldorms"

/obj/item/roguekey/pilgrim/pizzard
	name = "散发怪味的钥匙"
	desc = "黄得让人心里发毛。"
	color = "#e3d015"
	lockid = "pizzard"

/obj/item/roguekey/pilgrim/sewer
	name = "下水道钥匙"
	icon_state = "rustkey"
	lockid = "sewer"

/obj/item/roguekey/pilgrim/zhurch
	name = "黄铜钥匙"
	desc = "一把黄铜打造的钥匙。"
	icon_state = "rustkey"
	lockid = "zhurch"

// Set the lock before the parent allocates its hash. The label never identifies the door.
/obj/item/roguekey/pilgrim/room/Initialize(mapload, room_id, room_label)
	lockid = room_id
	name = "[room_label]钥匙"
	return ..()

/obj/structure/roguemachine/vendor/pilgrim
	will_hawk = FALSE
	keycontrol = "lord"
	var/list/rooms

/obj/structure/roguemachine/vendor/pilgrim/Initialize(mapload)
	. = ..()
	for(var/room_id in rooms)
		store_item(new /obj/item/roguekey/pilgrim/room(src, room_id, rooms[room_id]), 0)
	update_icon()

/obj/structure/roguemachine/vendor/pilgrim/apothecaryrooms
	keycontrol = "physician"
	rooms = list("apothecary_room_one" = "药剂师一号房", "apothecary_room_two" = "药剂师二号房")

/obj/structure/roguemachine/vendor/pilgrim/church_bedroomset_grim
	keycontrol = "priest"
	rooms = list(
		"church_bedroom_up_1" = "教堂一号房", "church_bedroom_up_2" = "教堂二号房",
		"church_bedroom_up_3" = "教堂三号房", "church_bedroom_up_4" = "教堂四号房",
		"church_bedroom_up_5" = "教堂五号房", "church_bedroom_up_6" = "教堂六号房",
		"church_bedroom_up_7" = "教堂七号房", "church_bedroom_up_8" = "教堂八号房",
		"church_bedroom_up_9" = "教堂九号房", "church_bedroom_up_10" = "教堂十号房",
	)

/obj/structure/roguemachine/vendor/pilgrim/collegekeys
	keycontrol = "mage"
	rooms = list(
		"associate_one" = "魔法师助手一号房", "associate_two" = "魔法师助手二号房",
		"associate_three" = "魔法师助手三号房", "associate_four" = "魔法师助手四号房",
	)

/obj/structure/roguemachine/vendor/pilgrim/collegekeys_two
	keycontrol = "mage"
	rooms = list("wizapprentice" = "魔法学徒宿舍")

/obj/structure/roguemachine/vendor/pilgrim/collegekeys_two/Initialize(mapload)
	. = ..()
	// Both beds share a single lock.
	store_item(new /obj/item/roguekey/pilgrim/room(src, "wizapprentice", rooms["wizapprentice"]), 0)

/obj/structure/roguemachine/vendor/pilgrim/druid
	keycontrol = "druidtree"
	rooms = list("druidtree2" = "德鲁伊一号房", "druidtree3" = "德鲁伊二号房")

/obj/structure/roguemachine/vendor/pilgrim/druid/Initialize(mapload)
	. = ..()
	stock_new(list(/obj/item/roguekey/pilgrim/druid, /obj/item/storage/keyring, /obj/item/roguekey/pilgrim/druid, /obj/item/storage/keyring), 0)

/obj/structure/roguemachine/vendor/pilgrim/inq_keys
	keycontrol = "puritan"
	rooms = list("OEB1" = "审判庭一号房", "OEB2" = "审判庭二号房", "OEB3" = "审判庭三号房")

/obj/structure/roguemachine/vendor/pilgrim/keep_councillors
	rooms = list(
		"manor_councillor_one" = "参议一号房", "manor_councillor_two" = "参议二号房",
		"manor_councillor_three" = "参议三号房",
	)

/obj/structure/roguemachine/vendor/pilgrim/keep_guests
	rooms = list(
		"guest_knight_one" = "城堡一号客房", "guest_knight_two" = "城堡二号客房",
		"guest_knight_three" = "城堡三号客房", "guest_knight_four" = "城堡四号客房",
	)

/obj/structure/roguemachine/vendor/pilgrim/keep_knights
	rooms = list(
		"manor_knight_one" = "骑士一号房", "manor_knight_two" = "骑士二号房",
		"manor_knight_three" = "骑士三号房", "manor_knight_four" = "骑士四号房",
	)

/obj/structure/roguemachine/vendor/pilgrim/keep_menatarms
	rooms = list(
		"manatarms_one" = "府卫一号房", "manatarms_two" = "府卫二号房",
		"manatarms_three" = "府卫三号房", "manatarms_four" = "府卫四号房",
		"manatarms_five" = "府卫五号房", "manatarms_six" = "府卫六号房",
	)

/obj/structure/roguemachine/vendor/pilgrim/keep_princes
	rooms = list("heir1" = "继承人一号房", "heir2" = "继承人二号房")

/obj/structure/roguemachine/vendor/pilgrim/keep_servant
	rooms = list(
		"servant_room_one" = "仆役一号房", "servant_room_two" = "仆役二号房",
		"servant_room_three" = "仆役三号房", "servant_room_four" = "仆役四号房",
		"servant_room_five" = "仆役五号房", "servant_room_six" = "仆役六号房",
	)

/obj/structure/roguemachine/vendor/pilgrim/keep_squire
	rooms = list(
		"squire_room_one" = "侍从一号房", "squire_room_two" = "侍从二号房",
		"squire_room_three" = "侍从三号房", "squire_room_four" = "侍从四号房",
	)

/obj/structure/roguemachine/vendor/pilgrim/keep_vipguests
	rooms = list("guest_VIP_one" = "一号贵宾房", "guest_VIP_two" = "二号贵宾房")

/obj/structure/roguemachine/vendor/pilgrim/merc_keys
	keycontrol = "merc"
	rooms = list("merc_bunk_cell" = "佣兵营房牢门")

/obj/structure/roguemachine/vendor/pilgrim/merc_keys/Initialize(mapload)
	. = ..()
	stock_new(list(
		/obj/item/roguekey/mercenary/bedrooms, /obj/item/roguekey/mercenary/bedrooms/ii,
		/obj/item/roguekey/mercenary/bedrooms/iii, /obj/item/roguekey/mercenary/bedrooms/iv,
		/obj/item/roguekey/mercenary/bedrooms/v, /obj/item/roguekey/mercenary/bedrooms/vi,
		/obj/item/roguekey/mercenary/bedrooms/vii, /obj/item/roguekey/mercenary/bedrooms/viii,
	), 0)

/obj/structure/roguemachine/vendor/pilgrim/tavernstaff
	keycontrol = "tavern"
	rooms = list(
		"tavernstaff_one" = "旅店伙计一号房", "tavernstaff_two" = "旅店伙计二号房",
		"tavernstaff_three" = "旅店伙计三号房", "tavernstaff_four" = "旅店伙计四号房",
		"tavernstaff_five" = "旅店伙计五号房",
	)

/obj/structure/roguemachine/vendor/pilgrim/inn
	keycontrol = "tavern"

/obj/structure/roguemachine/vendor/pilgrim/inn/Initialize(mapload)
	. = ..()
	stock_new(list(
		/obj/item/roguekey/roomi, /obj/item/roguekey/roomii, /obj/item/roguekey/roomiii,
		/obj/item/roguekey/roomiv, /obj/item/roguekey/roomv, /obj/item/roguekey/roomvi,
	), 20)
	stock_new(list(
		/obj/item/storage/keyring/innfancyi, /obj/item/storage/keyring/innfancyii,
		/obj/item/storage/keyring/innfancyiii, /obj/item/storage/keyring/innfancyiv, /obj/item/storage/keyring/innfancyv,
	), 100)
	stock_new(list(/obj/item/storage/keyring/innhunt), 200)
	update_icon()

/obj/structure/roguemachine/vendor/bathhouse/pilgrim
	will_hawk = FALSE

/obj/structure/roguemachine/vendor/bathhouse/pilgrim/Initialize(mapload)
	. = ..()
	store_item(new /obj/item/roguekey/pilgrim/room(src, "locker1", "浴场一号柜"), 5)
	store_item(new /obj/item/roguekey/pilgrim/room(src, "locker2", "浴场二号柜"), 5)
	store_item(new /obj/item/roguekey/pilgrim/room(src, "locker3", "浴场三号柜"), 5)
	store_item(new /obj/item/roguekey/pilgrim/room(src, "locker4", "浴场四号柜"), 5)
	update_icon()

/obj/structure/roguemachine/vendor/pilgrim/church
	name = "教堂用品货郎"
	keycontrol = "priest"

/obj/structure/roguemachine/vendor/pilgrim/church/Initialize(mapload)
	. = ..()
	stock_new(list(/obj/item/chalk, /obj/item/candle, /obj/item/candle/incense), 5)
	stock_new(list(/obj/item/book/rogue/bookofpriests, /obj/item/clothing/neck/roguetown/psicross), 20)
	update_icon()

// AP-specific services use the local mail, fountain and druid systems.
/obj/structure/roguemachine/mail/pilgrim
	mailtag = "浴场内室"

/obj/structure/well/fountain/mana/pilgrim
	name = "梦泉"
	desc = "沉寂时，泉水和清水无异。拉动附近的机关，便能唤醒泉中的魔力。"
	redstone_structure = TRUE
	icon_state = "fountain"
	var/awakened = FALSE

/obj/structure/well/fountain/mana/pilgrim/redstone_triggered(mob/user)
	awakened = !awakened
	icon_state = awakened ? "manafountain" : "fountain"
	visible_message(span_notice(awakened ? "梦泉泛起了幽蓝的光。" : "梦泉的光芒消退了。"))

/obj/structure/well/fountain/mana/pilgrim/onbite(mob/user)
	if(!awakened)
		to_chat(user, span_notice("泉中的魔力还在沉睡。"))
		return
	return ..()

/obj/structure/well/fountain/mana/pilgrim/drink_mana(mob/user, mob/living/L)
	if(!awakened)
		return TRUE
	return ..()

/obj/structure/fluff/divine/shrine/pilgrim
	parent_type = /obj/structure/flora/roguetree/wise
	name = "苔母"
	desc = "沼泽深处的圣树。盘根错节的树根钻入泥沼，向四面八方延伸。"

/obj/structure/fluff/divine/shrine/pilgrim/travel
	name = "心根树"
	desc = "一株古老的圣树。它的根须似乎与沼泽深处的苔母相连。"

/obj/structure/fluff/divine/shrine/pilgrim_ward
	name = "苔藓神龛"
	desc = "密密的青苔掩住了神龛上古老的符文。"
	color = "#91ad7c"

// Ratwood has no echo research. Use the same chances to leave one native vial at each site.
/obj/effect/spawner/lootdrop/pilgrim_blood
	loot = list(/obj/item/heart_blood_vial/filled = 60, "" = 40)

/obj/effect/spawner/lootdrop/pilgrim_blood/fifteen
	loot = list(/obj/item/heart_blood_vial/filled = 15, "" = 85)

/obj/effect/spawner/lootdrop/pilgrim_blood/thirty
	loot = list(/obj/item/heart_blood_vial/filled = 30, "" = 70)

// A plate must not close its paired passage on the next traveller.
/obj/structure/pressure_plate/pilgrim/triggerplate()
	if(!anchored)
		return
	..()
	anchored = FALSE
	qdel(src)

/obj/item/natural/bundle/pilgrim_ash
	name = "一包灰烬"
	desc = "收拢在一起的炉灰。"
	icon = 'icons/obj/objects.dmi'
	icon_state = "ash"
	icon1 = "ash"
	icon2 = "ash"
	stacktype = /obj/item/ash
	stackname = "份灰烬"
	firefuel = 0
	resistance_flags = FIRE_PROOF

/obj/item/natural/bundle/stick/pilgrim
	amount = 10
	icon_state = "stickbundle3"

/obj/machinery/light/rogue/candle/floorcandle/pilgrim
	color = "#9fb1ff"
	bulb_colour = "#7b60f3"

/obj/machinery/light/rogue/candle/floorcandle/alt/pilgrim
	color = "#9fb1ff"
	bulb_colour = "#7b60f3"

/obj/effect/decal/cleanable/pilgrim_paint
	name = "颜料渍"
	desc = "几滴干在地上的颜料。"
	icon = 'icons/effects/blood.dmi'
	icon_state = "floor1"
	random_icon_states = list("floor1", "floor2", "floor3", "floor4")
	color = "#6364bd"

/obj/structure/pilgrim_ladder
	name = "断梯"
	desc = "梯子朽坏了，没法再爬上去。"
	icon = 'icons/roguetown/misc/structure.dmi'
	icon_state = "ladder11"
	anchored = TRUE
	density = FALSE

/obj/structure/fluff/walldeco/sign/pilgrim
	name = "药房招牌"
	desc = "一面标明药房所在的招牌。"
	icon_state = "shopsign_merchant_right"
	pixel_y = 16
	color = "#b9efbe"

/obj/structure/fluff/walldeco/sign/pilgrim/left
	icon_state = "shopsign_merchant_left"

// 朝圣城的多目的地路牌最长有 21 个汉字。沿用普通建筑的 Pterra 浮字和定位，
// 每行按 8 个全角字符预留空间，长路牌多留一行给标点换行。
/obj/structure/fluff/signage/handle_mouseover(location, control, params)
	. = ..()
	if(SSmapping?.current_map?.map_name != "Pilgrim" || LAZYACCESS(building_label_sources, "name") != name)
		return
	var/atom/movable/screen/movable/mouseover/label = usr?.client?.mouseovertext
	if(label?.screen_loc && length_char(building_label_display("name", name)) > 16)
		label.maptext_height = 64

// 客户端复用同一块浮字，离开路牌时还原高度，避免影响下一件物品。
/obj/structure/fluff/signage/handle_mouseexit(params)
	. = ..()
	var/atom/movable/screen/movable/mouseover/label = usr?.client?.mouseovertext
	if(label && SSmapping?.current_map?.map_name == "Pilgrim")
		label.maptext_height = initial(label.maptext_height)

/obj/structure/fluff/walldeco/vinez/pilgrim
	name = "微光藤蔓"
	light_outer_range = 2
	light_power = 0.5
	light_color = "#93d98c"

/obj/structure/fluff/walldeco/vinez/pilgrim/blue
	icon_state = "vinez_blue"
	light_color = "#739de8"

/obj/structure/fluff/walldeco/vinez/pilgrim/red
	icon_state = "vinez_red"
	light_color = "#db6b6b"

/mob/living/simple_animal/hostile/retaliate/rogue/bigrat/pilgrim
	name = "亡灵巨鼠"
	faction = list("undead")
	mob_biotypes = MOB_UNDEAD | MOB_BEAST

/mob/living/simple_animal/hostile/retaliate/rogue/fox/pilgrim
	name = "亡灵维纳丁狐"
	faction = list("undead")
	mob_biotypes = MOB_UNDEAD | MOB_BEAST

/mob/living/simple_animal/hostile/retaliate/rogue/troll/pilgrim
	name = "亡灵巨魔"
	faction = list("undead")
	mob_biotypes = MOB_UNDEAD | MOB_BEAST

/mob/living/simple_animal/hostile/retaliate/rogue/primordial/fire/pilgrim/Initialize(mapload, mob/user)
	. = ..()
	weather_immunities |= "lava"
