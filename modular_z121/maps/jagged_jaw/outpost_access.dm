// Azure-Peak/Azure-Peak 799a487c，弃民海岸。各牢房沿用原图独立锁号，公共门仍用 inhumen。
/obj/item/roguekey/inhumen/one
	name = "一号牢房钥匙"
	lockid = "inhumen1"

/obj/item/roguekey/inhumen/two
	name = "二号牢房钥匙"
	lockid = "inhumen2"

/obj/item/roguekey/inhumen/three
	name = "三号牢房钥匙"
	lockid = "inhumen3"

/obj/item/roguekey/inhumen/four
	name = "四号牢房钥匙"
	lockid = "inhumen4"

/obj/item/roguekey/zurch_bedroom
	name = "一号卧室钥匙"
	desc = "一把锈迹斑斑的古旧钥匙。"
	icon_state = "rustkey"
	lockid = "zurch_bedroom_1"

/obj/item/roguekey/zurch_bedroom/two
	name = "二号卧室钥匙"
	lockid = "zurch_bedroom_2"

/obj/item/roguekey/zurch_bedroom/three
	name = "三号卧室钥匙"
	lockid = "zurch_bedroom_3"

/obj/item/roguekey/zurch_bedroom/four
	name = "四号卧室钥匙"
	lockid = "zurch_bedroom_4"

/obj/item/roguekey/zurch_bedroom/five
	name = "五号卧室钥匙"
	lockid = "zurch_bedroom_5"

/obj/item/roguekey/zurch_bedroom/six
	name = "六号卧室钥匙"
	lockid = "zurch_bedroom_6"

/obj/item/roguekey/zurch_bedroom/seven
	name = "七号卧室钥匙"
	lockid = "zurch_bedroom_7"

/obj/item/roguekey/zurch_bedroom/eight
	name = "八号卧室钥匙"
	lockid = "zurch_bedroom_8"

/obj/item/roguekey/zurch_bedroom/nine
	name = "九号卧室钥匙"
	lockid = "zurch_bedroom_9"

/obj/item/roguekey/zurch_bedroom/ten
	name = "十号卧室钥匙"
	lockid = "zurch_bedroom_10"

/obj/item/roguekey/zurch_bedroom/eleven
	name = "十一号卧室钥匙"
	lockid = "zurch_bedroom_11"

/obj/item/roguekey/zurch_bedroom/twelve
	name = "十二号卧室钥匙"
	lockid = "zurch_bedroom_12"

/obj/item/roguekey/zurch_bedroom/admin
	name = "古旧钥匙"
	lockid = "admin_event_door"

// 维丝莉沿用铜面的货单与收费规则，只改变商人的形象和招呼语。
/obj/structure/roguemachine/goldface/copperface/pilgrim
	name = /obj/structure/roguemachine/goldface/public/wretch_cat::name
	desc = /obj/structure/roguemachine/goldface/public/wretch_cat::desc
	motto = "嘶……"
	icon = 'modular_z121/maps/jagged_jaw/vheslie.dmi'
	icon_state = "vheslie"

// 保留售货机的照明。猫的动画不需要金面的 vendor-merch 叠图。
/obj/structure/roguemachine/goldface/copperface/pilgrim/update_icon()
	if(obj_broken)
		set_light(0)
		return
	set_light(1, 1, 1, l_color = "#1b7bf1")
