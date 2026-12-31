#define TRAIT_Z121_CUISINE "美食知识"

/proc/register_z121_cuisine_trait()
	GLOB.roguetraits[TRAIT_Z121_CUISINE] = span_info("我已掌握《风味美食录》中的刀工与火候，能烹制春卷、狼肉火锅、东坡肉、刀削面、肉包子、菜包子、四喜丸子、佛跳墙、白切鸡、麻婆豆腐、宫保鸡丁、回锅肉、辣子鸡、水煮鱼片、酸辣土豆丝、清蒸鲈鱼、鱼香茄子、葱油饼、冰糖炖梨、元宝水饺、花生汤圆、蜜汁年糕、八宝饭、糖醋鲈鱼和如意肉卷共二十五道信义菜。")

/obj/item/book/rogue/z121_cuisine
	name = "风味美食录"
	desc = "一本记载了信义美食烹饪方法的书籍，其中烹饪方法精妙异常，只有认真研读之人才能掌握"
	icon = 'modular_z121/icon/food.dmi'
	icon_state = "cookbook_0"
	base_icon_state = "cookbook"
	var/studying = FALSE

/obj/item/book/rogue/z121_cuisine/attack_self(mob/living/user)
	if(studying || !user.mind || user.stat || user.get_active_held_item() != src)
		return
	if(HAS_TRAIT(user, TRAIT_Z121_CUISINE))
		to_chat(user, span_notice("书中的烹饪技艺你早已熟记于心。"))
		return
	studying = TRUE
	open = TRUE
	update_icon()
	user.update_inv_hands()
	to_chat(user, span_notice("你翻开《风味美食录》，细细揣摩其中的备料与火候。"))
	var/success = do_after(user, 10 SECONDS, target = src)
	if(QDELETED(src))
		return
	studying = FALSE
	open = FALSE
	update_icon()
	if(!success || QDELETED(user) || !user.mind || user.get_active_held_item() != src || HAS_TRAIT(user, TRAIT_Z121_CUISINE))
		return
	ADD_TRAIT(user, TRAIT_Z121_CUISINE, "z121_cuisine_book")
	to_chat(user, span_nicegreen("反复揣摩间，书中精妙的刀工与火候终于豁然贯通。泛黄的书页随之散尽，信义的烹饪技艺已铭记于心。"))
	qdel(src)

// 检视中的阅读链接也进入同一学习流程，不调用普通书籍的识字门槛或随机正文。
/obj/item/book/rogue/z121_cuisine/Topic(href, href_list)
	if(href_list["read"] && isliving(usr) && usr.canUseTopic(src, BE_CLOSE))
		attack_self(usr)

/obj/item/book/rogue/z121_cuisine/read(mob/user)
	if(isliving(user))
		attack_self(user)

/datum/loadout_item/z121_cuisine_book
	name = "《风味美食录》"
	desc = "一本记载了信义美食烹饪方法的书籍，其中烹饪方法精妙异常，只有认真研读之人才能掌握"
	path = /obj/item/book/rogue/z121_cuisine
	triumph_cost = 3
