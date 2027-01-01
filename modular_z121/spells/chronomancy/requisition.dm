// 寄存实物归角色所有。页面只接受当前角色、当前机器和当前版本的操作。
/datum/component/chronomancy
	var/list/held_gems = list()
	var/obj/structure/roguemachine/mail/quartermaster
	var/requisition_revision = 0
	var/requisition_busy = FALSE
	var/static/list/gem_names = list(
		/obj/item/roguegem/yellow = "托珀石",
		/obj/item/roguegem/green = "翠晶",
		/obj/item/roguegem/violet = "蓝晶",
		/obj/item/roguegem/blue = "石英",
		/obj/item/roguegem/ruby = "隆兹石",
		/obj/item/roguegem/diamond = "多佩尔石",
	)

// 强效药水库存按整局全服共享，每局开始重置。
GLOBAL_LIST_INIT(chrono_potion_stock, list(
	"healthpotnew" = 3,
	"strongmanapot" = 3,
))

/proc/chrono_potion_left(key)
	if(!key)
		return 0
	var/left = GLOB.chrono_potion_stock[key]
	if(!isnum(left))
		return 0
	return left

/proc/chrono_potion_reserve(key)
	if(!key)
		return TRUE
	var/left = chrono_potion_left(key)
	if(left <= 0)
		return FALSE
	GLOB.chrono_potion_stock[key] = left - 1
	return TRUE

/proc/chrono_potion_refund(key)
	if(!key)
		return
	GLOB.chrono_potion_stock[key] = chrono_potion_left(key) + 1

// 限购记在角色上，丢失再获得组件也不会清空记录。
/mob/living/carbon/human/var/list/chrono_purchases

/datum/chrono_supply
	var/label
	var/section
	var/chapter
	var/list/price
	var/list/items
	var/stock_key
	var/description

/datum/chrono_supply/New(title, group, unlock, list/cost, goods, stock_key = null, note = null)
	label = title
	section = group
	chapter = unlock
	price = cost
	items = islist(goods) ? goods : list(goods)
	src.stock_key = stock_key
	description = note

/proc/chrono_supplies()
	var/static/list/catalog
	if(!catalog)
		var/topaz = /obj/item/roguegem/yellow
		var/green = /obj/item/roguegem/green
		var/violet = /obj/item/roguegem/violet
		var/quartz = /obj/item/roguegem/blue
		var/ruby = /obj/item/roguegem/ruby
		var/diamond = /obj/item/roguegem/diamond
		var/list/kits = chrono_uniform_kits()
		catalog = list(
			new /datum/chrono_supply("刺绣征衣 · 罩袍与兜帽", "征召者补给", 0, list(topaz), kits["刺绣款"]),
			new /datum/chrono_supply("行军征衣 · 皮大衣与军帽", "征召者补给", 0, list(topaz), kits["行军款"]),
			new /datum/chrono_supply("圣域行军饼「昨日的麦香」", "征召者补给", 0, list(topaz), /obj/item/reagent_containers/food/snacks/rogue/sanctum_ration, null, "一叠五口、共十点营养的圣域行军饼，永不腐坏；每一口都会带来好点心的满足。一枚托珀石可换一叠，不限次数。"),
			new /datum/chrono_supply("生命药水", "药水", 0, list(topaz), /obj/item/reagent_containers/glass/bottle/rogue/healthpot, null, "一瓶50单位的生命药水，寻常旅人常备的应急之物。"),
			new /datum/chrono_supply("魔力药水", "药水", 0, list(topaz), /obj/item/reagent_containers/glass/bottle/rogue/manapot, null, "一瓶50单位的魔力药水，蓝紫色的液体泛着微光。"),
			new /datum/chrono_supply("强效生命药水", "药水", 0, list(green), /obj/item/reagent_containers/glass/bottle/rogue/healthpotnew, "healthpotnew", "一瓶50单位的强效生命药水，药性浓烈，全服库存共享。"),
			new /datum/chrono_supply("强效魔力药水", "药水", 0, list(violet), /obj/item/reagent_containers/glass/bottle/rogue/strongmanapot, "strongmanapot", "一瓶50单位的强效魔力药水，药力汹涌，全服库存共享。"),
			new /datum/chrono_supply("长剑「并行」", "守卫制式武装", 1, list(quartz, violet, green), /obj/item/rogueweapon/sword/long/parallel),
			new /datum/chrono_supply("大剑「终焉」", "守卫制式武装", 1, list(ruby, quartz, violet), /obj/item/rogueweapon/greatsword/terminus),
			new /datum/chrono_supply("军刀「刹那」", "守卫制式武装", 1, list(quartz, green, green), /obj/item/rogueweapon/sword/sabre/instant),
			new /datum/chrono_supply("反曲弓「未然」", "守卫制式武装", 1, list(violet, violet, quartz), /obj/item/gun/ballistic/revolver/grenadelauncher/bow/recurve/unwritten),
			new /datum/chrono_supply("法杖「恒定」", "法师制式武装", 1, list(quartz, violet, violet), /obj/item/rogueweapon/woodstaff/implement/greater/constant),
			new /datum/chrono_supply("奥术书「纪年」", "法师制式武装", 1, list(ruby, quartz, violet), /obj/item/rogueweapon/spellbook/greater/annals),
			new /datum/chrono_supply("战盔「恒视」", "归零者制服", 3, list(ruby, violet, green), /obj/item/clothing/head/roguetown/helmet/sallet/visored/everwatch),
			new /datum/chrono_supply("战斗外套「千途」", "归零者制服", 3, list(diamond, violet, green), /obj/item/clothing/suit/roguetown/armor/gambeson/sanctum),
			new /datum/chrono_supply("兜帽「观测」", "归零者制服", 3, list(ruby, violet), /obj/item/clothing/head/roguetown/roguehood/observer),
			new /datum/chrono_supply("法衣「恒序」", "归零者制服", 3, list(diamond, violet, green, green), /obj/item/clothing/suit/roguetown/armor/gambeson/sanctum/continuum),
		)
	return catalog

/datum/component/chronomancy/proc/at_counter(mob/living/carbon/human/H, obj/structure/roguemachine/mail/M)
	return H == parent && !QDELETED(H) && !QDELETED(M) && H.stat == CONSCIOUS && !H.incapacitated() && get_turf(M) && H.canUseTopic(M, BE_CLOSE, FALSE, NO_TK)

/obj/item/roguegem/pre_attack(atom/A, mob/living/user, params)
	if(..())
		return TRUE
	if(!istype(A, /obj/structure/roguemachine/mail) || !ishuman(user) || !HAS_TRAIT(user, TRAIT_TIME_WARDEN))
		return FALSE
	var/datum/component/chronomancy/C = user.GetComponent(/datum/component/chronomancy)
	if(!C || C.hunt_disabled || !C.gem_names[type] || chrono_is_ascendant_faith(user))
		return FALSE
	if(!C.requisition_busy && user.is_holding(src) && C.at_counter(user, A) && user.dropItemToGround(src))
		moveToNullspace()
		C.held_gems += src
		C.quartermaster = A
		C.show_supplies()
	return TRUE

/mob/living/carbon/human/proc/chrono_requisition()
	set category = "IC"
	set name = "查阅圣域配给册"
	var/datum/component/chronomancy/C = GetComponent(/datum/component/chronomancy)
	if(!C || C.requisition_busy)
		return
	for(var/obj/structure/roguemachine/mail/M in range(1, src))
		if(C.at_counter(src, M))
			C.quartermaster = M
			C.show_supplies()
			return
	to_chat(src, span_notice("须在赫尔墨斯旁查阅配给册。"))

/datum/component/chronomancy/proc/return_gems(gem_type = null)
	var/turf/T = get_turf(parent) || get_turf(quartermaster)
	if(!T)
		return
	for(var/obj/item/roguegem/G in held_gems.Copy())
		if(gem_type && G.type != gem_type)
			continue
		held_gems -= G
		if(!QDELETED(G) && !G.loc)
			G.forceMove(T)
		if(gem_type)
			break

/datum/component/chronomancy/proc/show_supplies()
	var/mob/living/carbon/human/H = parent
	var/list/counts = list()
	for(var/obj/item/roguegem/G in held_gems.Copy())
		if(QDELETED(G) || G.loc)
			held_gems -= G
			continue
		counts[G.type] = (counts[G.type] || 0) + 1
	var/link = "?src=[REF(src)];rev=[++requisition_revision]"
	var/list/html = list("<h3>零点圣域 · 时序监察院配给册</h3>追缉结案 [hunt_stage]/3　持宝石轻叩赫尔墨斯即可寄存。<br>合上册页后，在机器旁用「查阅圣域配给册」重新打开。<hr>")
	var/i = 0
	for(var/key in gem_names)
		i++
		var/amount = counts[key] || 0
		html += "[gem_names[key]] ×[amount] "
		if(amount)
			html += "<a href='[link];refund=[i]'>退一枚</a> "
	if(length(held_gems))
		html += "<br><a href='[link];refund=all'>全部退回脚边</a>"
	html += "<p>第一章结案开放武器，每种限领一件。石英可向银面购得。第三章结案开放归零者制服。<br>药水无章节限制，单瓶兑换；强效药水每局全服各限3瓶。</p>"
	var/group
	i = 0
	for(var/datum/chrono_supply/S in chrono_supplies())
		i++
		if(group != S.section)
			group = S.section
			html += "<h3>[group]</h3>"
		var/list/cost = list()
		for(var/key in S.price)
			cost[key] = (cost[key] || 0) + 1
		var/list/prices = list()
		var/enough = TRUE
		for(var/key in cost)
			var/have = counts[key] || 0
			if(have < cost[key])
				enough = FALSE
			prices += "[gem_names[key]] [min(have,cost[key])]/[cost[key]]"
		var/stock_left = S.stock_key ? chrono_potion_left(S.stock_key) : -1
		var/stock_text = S.stock_key ? "　库存 [stock_left]/3" : ""
		var/action = "尚缺宝石"
		if(hunt_disabled || !HAS_TRAIT(H, TRAIT_TIME_WARDEN))
			action = "仅可取回"
		else if(S.stock_key && stock_left <= 0)
			action = "已售罄"
		else if(hunt_stage < S.chapter)
			action = "待第[S.chapter]章结案"
		else if(S.chapter == 1 && (S.items[1] in H.chrono_purchases))
			action = "已领取"
		else if(enough)
			action = "<a href='[link];buy=[i]'>兑换</a>"
		var/obj/item/stock = S.items[1]
		var/description = S.description ? S.description : (S.chapter ? initial(stock.desc) : "含两件征衣，可重复领取。")
		html += "<p><b>[S.label]</b>　[jointext(prices, " · ")]　[action][stock_text]<br><small>[description]</small></p>"
	var/datum/browser/book = new(H, "chrono_supplies", "圣域配给册", 660, 640)
	book.set_content(jointext(html, ""))
	book.open()

/datum/component/chronomancy/Topic(href, list/href_list)
	if(!href_list["rev"])
		return ..()
	var/mob/living/carbon/human/H = parent
	if(usr != H || requisition_busy || href_list["rev"] != "[requisition_revision]" || !at_counter(H, quartermaster))
		return
	requisition_busy = TRUE
	requisition_revision++
	var/refund = href_list["refund"]
	if(refund == "all")
		return_gems()
	else if(refund)
		var/index = text2num(refund)
		if(index >= 1 && index <= length(gem_names) && index == round(index))
			return_gems(gem_names[index])
	else if(!hunt_disabled && HAS_TRAIT(H, TRAIT_TIME_WARDEN) && !chrono_is_ascendant_faith(H))
		var/list/catalog = chrono_supplies()
		var/index = text2num(href_list["buy"])
		if(index >= 1 && index <= length(catalog) && index == round(index))
			deliver_supply(H, catalog[index])
	requisition_busy = FALSE
	if(at_counter(H, quartermaster))
		show_supplies()

/datum/component/chronomancy/proc/deliver_supply(mob/living/carbon/human/H, datum/chrono_supply/S)
	if(hunt_stage < S.chapter || (S.chapter == 1 && (S.items[1] in H.chrono_purchases)))
		return
	var/list/payment = list()
	for(var/key in S.price)
		var/obj/item/roguegem/chosen = null
		for(var/obj/item/roguegem/G in held_gems)
			if(!QDELETED(G) && !G.loc && G.type == key && !(G in payment))
				chosen = G
				break
		if(!chosen)
			return
		payment += chosen
	var/turf/T = get_turf(quartermaster)
	if(!T)
		return
	if(S.stock_key && !chrono_potion_reserve(S.stock_key))
		return
	var/list/delivery = list()
	for(var/path in S.items)
		var/obj/item/product = new path(T)
		if(QDELETED(product) || product.loc != T)
			if(!QDELETED(product))
				qdel(product)
			QDEL_LIST(delivery)
			if(S.stock_key)
				chrono_potion_refund(S.stock_key)
			to_chat(H, span_warning("赫尔墨斯未能交付货物，宝石仍在暗格中。"))
			return
		delivery += product
	for(var/obj/item/roguegem/G in payment)
		held_gems -= G
		qdel(G)
	if(S.chapter == 1)
		LAZYADD(H.chrono_purchases, S.items[1])
	playsound(T, 'sound/misc/disposalflush.ogg', 40, TRUE)
	to_chat(H, span_notice("赫尔墨斯的暗格滑开，送出了[S.label]。"))
	for(var/obj/item/I in delivery)
		if(!H.put_in_hands(I))
			I.forceMove(get_turf(H))
