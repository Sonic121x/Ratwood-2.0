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

/datum/chrono_supply/New(title, group, unlock, list/cost, goods, stock_key = null, note = null, respec_kind = null)
	label = title
	section = group
	chapter = unlock
	price = cost
	items = islist(goods) ? goods : list(goods)
	src.stock_key = stock_key
	description = note
	src.respec_kind = respec_kind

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
			new /datum/chrono_supply("圣域行军饼「昨日的麦香」×2", "征召者补给", 0, list(topaz), list(/obj/item/reagent_containers/food/snacks/rogue/sanctum_ration, /obj/item/reagent_containers/food/snacks/rogue/sanctum_ration), null, "两叠行军饼，每叠五口、十点营养，永不腐坏；一枚托珀石可换两叠，不限次数。"),
			new /datum/chrono_supply("生命药水", "药水", 0, list(topaz), /obj/item/reagent_containers/glass/bottle/rogue/healthpot, null, "一瓶50单位的生命药水，寻常旅人常备的应急之物。"),
			new /datum/chrono_supply("魔力药水", "药水", 0, list(topaz), /obj/item/reagent_containers/glass/bottle/rogue/manapot, null, "一瓶50单位的魔力药水，蓝紫色的液体泛着微光。"),
			new /datum/chrono_supply("强效生命药水", "药水", 0, list(green), /obj/item/reagent_containers/glass/bottle/rogue/healthpotnew, "healthpotnew", "一瓶50单位的强效生命药水，药性浓烈，全服库存共享。"),
			new /datum/chrono_supply("强效魔力药水", "药水", 0, list(violet), /obj/item/reagent_containers/glass/bottle/rogue/strongmanapot, "strongmanapot", "一瓶50单位的强效魔力药水，药力汹涌，全服库存共享。"),
			new /datum/chrono_supply("分歧之页", "时序校订", 1, list(quartz, violet), /obj/item/chrono_respec_page/major, null, "持在手中自用，可重新校订主修路线。第一章结案解锁，每角色每局限购2次。引导10秒，需脱战30秒、清醒且未施法未蓄力；移动或受击打断，取消不消耗。", "major"),
			new /datum/chrono_supply("旁支之页", "时序校订", 0, list(quartz), /obj/item/chrono_respec_page/minor, null, "持在手中自用，可重新校订辅修路线。入职解锁，每角色限购3次。引导6秒，需脱战30秒、清醒且未施法未蓄力；移动或受击打断，取消不消耗。", "minor"),
			new /datum/chrono_supply("长剑「并行」", "守卫制式武装", 1, list(quartz, violet, green), /obj/item/rogueweapon/sword/long/parallel),
			new /datum/chrono_supply("大剑「终焉」", "守卫制式武装", 1, list(ruby, quartz, violet), /obj/item/rogueweapon/greatsword/terminus),
			new /datum/chrono_supply("军刀「刹那」", "守卫制式武装", 1, list(quartz, green, green), /obj/item/rogueweapon/sword/sabre/instant),
			new /datum/chrono_supply("反曲弓「未然」", "守卫制式武装", 1, list(violet, violet, quartz), /obj/item/gun/ballistic/revolver/grenadelauncher/bow/recurve/unwritten),
			new /datum/chrono_supply("长弓「远望」", "守卫制式武装", 1, list(ruby, quartz, green), /obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/farsight, null, "接弦　时空守卫拉满弓进行普通射击时，所有尚在冷却的残影提前 1 秒就绪，无需命中。每 3 秒最多生效一次。"),
			new /datum/chrono_supply("箭袋「归巢」", "守卫制式武装", 1, list(quartz, green), /obj/item/quiver/homing, null, "归矢　可装 25 支箭。时空守卫将箭袋佩在腰间或背上时，「针型聚焦」和「奇点箭」落地的实体箭会自动回到袋里。袋满时箭留在原处。"),
			new /datum/chrono_supply("刺剑「先见」", "守卫制式武装", 1, list(quartz, violet, green), /obj/item/rogueweapon/sword/rapier/foresight, null, "时空守卫用这把刺剑施展近战「针型聚焦」时，残影的攻击穿甲提高 1。"),
			new /datum/chrono_supply("双手刺剑「贯时」", "守卫制式武装", 1, list(ruby, quartz, violet), /obj/item/rogueweapon/estoc/through, null, "时空守卫双手握持这把剑时，「闪烁灵刃」对选中目标造成穿刺伤害，穿甲为 3。"),
			new /datum/chrono_supply("猎刀「余生」", "守卫制式武装", 1, list(quartz, green), /obj/item/rogueweapon/huntingknife/afterlife, null, "时空守卫用猎刀击中敌人后，若有时空猎犬够得着对方，其中一只会尝试追击。每 5 秒最多生效一次。"),
			new /datum/chrono_supply("小盾「间隙」", "守卫制式武装", 1, list(violet, green), /obj/item/rogueweapon/shield/buckler/interval, null, "时空守卫用这面小盾招架近战攻击后，悖论减少 3。每 5 秒最多生效一次。"),
			new /datum/chrono_supply("猎剑「断续」", "守卫制式武装", 1, list(quartz, green, green), /obj/item/rogueweapon/sword/short/messer/sever, null, "时空守卫用这把猎剑近战触发「螺旋斩击」时，伤害倍率为 110%。"),
			new /datum/chrono_supply("焰形剑「暮火」", "守卫制式武装", 1, list(ruby, violet, green), /obj/item/rogueweapon/greatsword/grenz/flamberge/vesper, null, "时空守卫双手握持这把剑时，「编织战线」对残影的伤害加成提高至 35%。"),
			new /datum/chrono_supply("法杖「恒定」", "法师制式武装", 1, list(quartz, violet, violet), /obj/item/rogueweapon/woodstaff/implement/greater/constant),
			new /datum/chrono_supply("奥术书「纪年」", "法师制式武装", 1, list(ruby, quartz, violet), /obj/item/rogueweapon/spellbook/greater/annals),
			new /datum/chrono_supply("四分杖「抢拍」", "法师制式武装", 1, list(quartz, violet, green), /obj/item/rogueweapon/woodstaff/quarterstaff/steel/tempo, null, "时空法师用杖击中敌人后，6 秒内开始吟唱的下一道法术耗时减半。再次命中会刷新时限。吟唱开始便消耗这次机会，即使中途被打断也一样。"),
			new /datum/chrono_supply("魔导书「裁页」", "法师制式武装", 1, list(ruby, quartz, violet), /obj/item/rogueweapon/spellbook/greater/verdict, null, "可重新绑定法相。可用书角劈砍、书脊重劈或用封面击退敌人。余咒　时空法师持书施放增加悖论的时空法术后，6 秒内首次用这本书击中敌人，额外造成 25 凿伤，穿甲为 2。每 6 秒最多触发一次。"),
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
		var/respec_used = 0
		var/respec_limit = 0
		if(S.respec_kind)
			respec_used = chrono_respec_used(H, S.respec_kind)
			respec_limit = chrono_respec_limit(S.respec_kind)
			stock_text = "　剩余 [max(0, respec_limit - respec_used)]/[respec_limit]"
		var/action = "尚缺宝石"
		if(hunt_disabled || !HAS_TRAIT(H, TRAIT_TIME_WARDEN))
			action = "仅可取回"
		else if(S.stock_key && stock_left <= 0)
			action = "已售罄"
		else if(S.respec_kind && respec_used >= respec_limit)
			action = "已售罄"
		else if(hunt_stage < S.chapter)
			action = "待第[S.chapter]章结案"
		else if(!S.respec_kind && S.chapter == 1 && (S.items[1] in H.chrono_purchases))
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
	if(hunt_stage < S.chapter || (!S.respec_kind && S.chapter == 1 && (S.items[1] in H.chrono_purchases)))
		return
	if(S.respec_kind && !chrono_respec_can_buy(H, S.respec_kind))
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
	if(S.chapter == 1 && !S.respec_kind)
		LAZYADD(H.chrono_purchases, S.items[1])
	if(S.respec_kind)
		chrono_respec_record_purchase(H, S.respec_kind)
	playsound(T, 'sound/misc/disposalflush.ogg', 40, TRUE)
	to_chat(H, span_notice("赫尔墨斯的暗格滑开，送出了[S.label]。"))
	for(var/obj/item/I in delivery)
		if(!H.put_in_hands(I))
			I.forceMove(get_turf(H))

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/farsight
	name = "制式长弓「远望」"
	desc = "一张以整段紫杉木削制而成的长弓。弓背保留了富有韧性的浅色边材，弓腹则取自色泽深沉的心材。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/farsight.dmi'
	icon_state = "zero_farsight"
	item_state = "zero_farsight"

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/farsight/examine(mob/user)
	. = ..()
	. += span_notice("接弦　时空守卫拉满弓进行普通射击时，所有尚在冷却的残影提前 1 秒就绪，无需命中。每 3 秒最多生效一次。")

/obj/item/quiver/homing
	name = "制式箭袋「归巢」"
	desc = "一只以熟皮缝制的宽口箭袋。拨开袋口的绒衬，便能看见一圈以银线绣成的召回符文。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/homing.dmi'
	icon_state = "zero_homing0"
	item_state = "zero_homing0"
	experimental_inhand = TRUE
	experimental_onhip = TRUE
	experimental_onback = TRUE
	max_storage = 25
	allowed_ammo_type = /obj/item/ammo_casing/caseless/rogue/arrow

/obj/item/quiver/homing/examine(mob/user)
	. = ..()
	. += span_notice("归矢　可装 25 支箭。时空守卫将箭袋佩在腰间或背上时，「针型聚焦」和「奇点箭」落地的实体箭会自动回到袋里。袋满时箭留在原处。")

/obj/item/quiver/homing/attackby(obj/A, loc, params)
	if(istype(A, /obj/item/ammo_casing/caseless/rogue/arrow))
		if(A in arrows)
			return
		return ..()
	if(istype(A, /obj/item/gun/ballistic/revolver/grenadelauncher/bow))
		var/before = length(arrows)
		. = ..()
		if(length(arrows) != before)
			update_icon()
		return .
	if(istype(A, /obj/item/ammo_casing))
		return FALSE
	return ..()

/obj/item/quiver/homing/eatarrow(obj/A)
	if(!istype(A, /obj/item/ammo_casing/caseless/rogue/arrow) || (A in arrows) || arrows.len >= max_storage)
		return FALSE
	A.forceMove(src)
	arrows += A
	update_icon()
	return TRUE

/obj/item/quiver/homing/update_icon()
	var/new_state = "zero_homing0"
	if(arrows.len > 12)
		new_state = "zero_homing2"
	else if(arrows.len > 0)
		new_state = "zero_homing1"
	icon_state = new_state
	item_state = new_state
	if(!ismob(loc))
		return
	var/mob/M = loc
	if(iscarbon(M))
		var/mob/living/carbon/C = M
		if(C.get_active_held_item() == src || C.get_inactive_held_item() == src)
			C.update_inv_hands()
	if(ishuman(M))
		var/mob/living/carbon/human/H = M
		if(H.beltr == src || H.beltl == src || H.belt == src)
			H.update_inv_belt()
		if(H.backr == src || H.backl == src || H.back == src)
			H.update_inv_back()

/obj/item/quiver/homing/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	var/mask = 'icons/roguetown/helpers/inhand.dmi'
	if(tag == "gen")
		return chrono_sanctum_onmob(icon, icon_state, behind, mirrored, mask)
	if(tag == "onbelt")
		return chrono_sanctum_onmob(icon, "[icon_state]_belt", behind, mirrored, mask)
	if(tag == "onback")
		return chrono_sanctum_onmob(icon, "[icon_state]_back", behind, mirrored, mask, TRUE)
	return ..(tag, prop, behind, mirrored, used_index)

#include "respec.dm"
