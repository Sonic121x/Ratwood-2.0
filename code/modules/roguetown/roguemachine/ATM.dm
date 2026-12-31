/obj/structure/roguemachine/atm
	name = "神经锁"
	desc = "为谷地大公管理的账户存取货币。"
	icon = 'icons/roguetown/misc/machines.dmi'
	icon_state = "atm"
	density = FALSE
	blade_dulling = DULLING_BASH
	pixel_y = 32
	var/mammonsiphoned = 0
	var/drilling = FALSE
	var/drilled = FALSE
	var/can_be_drilled = TRUE
	var/has_reported = FALSE
	var/location_tag

/obj/structure/roguemachine/atm/attack_hand(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	if(HAS_TRAIT(user, TRAIT_OUTLAW))
		to_chat(H, span_warning("这台机器拒绝了你，它感应到你在这片土地上是法外之徒。"))
		return
//Remove the comment on the below block to re-enable outsiders and such not having access.
//Mind that this makes it impossible for adventurers and the like to engage with quests.
/*
	if(HAS_TRAIT(user, TRAIT_OUTLANDER) && !HAS_TRAIT(user, TRAIT_NOBLE) && !HAS_TRAIT(user, TRAIT_INQUISITION))
		playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
		loc.visible_message(span_warning("神经锁嫌恶地甩开了[user]的手。"))
		to_chat(user, span_danger("这台机器鄙夷你卑微的异乡血脉。"))
		return
*/
	if(drilled)
		if(HAS_TRAIT(H, TRAIT_NOBLE))
			if(!HAS_TRAIT(H, TRAIT_COMMIE))
				var/def_zone = "[(H.active_hand_index == 2) ? "r" : "l" ]_arm"
				playsound(src, 'sound/items/beartrap.ogg', 100, TRUE)
				to_chat(user, "<font color='red'>神经锁渴望我的贵族之血！</font>")
				loc.visible_message(span_warning("神经锁锁住了[H]的手臂！"))
				H.Stun(80)
				H.apply_damage(50, BRUTE, def_zone)
				H.emote("agony")
				// A bodyless spawn(5) sat here. It bound the say below, so the taunt has always
				// landed half a second after the shock rather than on top of it.
				addtimer(CALLBACK(src, TYPE_PROC_REF(/atom/movable, say), "为自由民献上蓝血！"), 5)
				playsound(src, 'sound/vo/mobs/ghost/laugh (5).ogg', 100, TRUE)
				return
		// A fully-drilled nervelock can no longer serve customers.
		to_chat(H, span_warning("神经锁的嘴大张着，已被啃咬过——被钻开后就无法再服务了。"))
		return
	if(!SStreasury.has_account(H))
		to_chat(user, span_warning("这台机器咬了我的手指。"))
		if(!drilled)
			icon_state = "atm-b"
		H.fullscreen_redflash("redflash3")
		playsound(H, 'sound/combat/hits/bladed/genstab (1).ogg', 100, FALSE, -1)
		if(!H.open_nervelock_account()) return // 自定义修改：开户成功并登记称号后才发放收入和播报
		if(H.mind)
			var/datum/job/target_job = SSjob.GetJob(H.mind.assigned_role)
			if(target_job && target_job.noble_income)
				var/already_has_income = (H in SStreasury.noble_incomes)
				SStreasury.noble_incomes[H] = target_job.noble_income
				SStreasury.grant_estate_income(H, target_job.noble_income, !already_has_income)
		addtimer(CALLBACK(src, PROC_REF(announce_new_account)), 5)
		return
	H.register_bank_role_title() // 自定义修改：本人正常使用神经锁时刷新称号
	open_meister_tgui(H)

/obj/structure/roguemachine/atm/proc/announce_new_account()
	say("新账户已创建。")
	playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)

/*
/obj/structure/roguemachine/atm/attack_right(mob/user)
	. = ..()
	if(.)
		return
	user.changeNext_move(CLICK_CD_MELEE)
*/

/obj/structure/roguemachine/atm/attackby(obj/item/P, mob/user, params)
	if(ishuman(user))
		if(istype(P, /obj/item/roguecoin/gilbranze))
			return

		if(istype(P, /obj/item/roguecoin/inqcoin))
			return

		if(istype(P, /obj/item/roguecoin))
			var/mob/living/carbon/human/H = user
			if(SStreasury.has_account(H)) // 自定义修改：使用本地角色账户判定
				var/amount = P.get_real_price()
				if(!SStreasury.generate_money_account(amount, H)) return to_chat(H, span_warning("神经锁未接受这笔存款。")) // 自定义修改：入账失败时保留硬币
				qdel(P)
				playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
				H.register_bank_role_title() // 自定义修改：本人存款成功后刷新称号
				record_round_statistic(STATS_MAMMONS_DEPOSITED, amount)
				// 自定义修改：按本地规则结算未缴人头税，防止只清除欠税记录而没有扣款
				SStreasury.settle_poll_tax_arrears(H)
				return

		if(istype(P, /obj/item/coveter))
			var/mob/living/carbon/human/H = user
			if(!HAS_TRAIT(H, TRAIT_COMMIE))
				to_chat(user, "<font color='red'>我不知道该拿这东西怎么办！</font>")
				return
			var/can_anyone_know = FALSE
			for(var/mob/living/carbon/human/HJ in GLOB.player_list)
				if(HJ.job == "Steward" || HJ.job == "Grand Duke")
					can_anyone_know = TRUE
			if(!can_anyone_know)
				to_chat(user, span_info("没有重要人物来处理这笔交易。"))
				return
			if(SStreasury.discretionary_fund.balance <50)
				to_chat(user, "<font color='red'>这些傻瓜彻底破产了。我们从中捞不到任何好处...</font>")
				return
			if(mammonsiphoned >499)
				to_chat(user, "<font color='red'>这台机器已经被榨干了...</font>")
				return
			if(can_be_drilled == FALSE)
				var/def_zone = "[(H.active_hand_index == 2) ? "r" : "l" ]_arm"
				playsound(src, 'sound/items/beartrap.ogg', 100, TRUE)
				H.Stun(80)
				H.apply_damage(150, BRUTE, def_zone)
				playsound(src, 'sound/vo/male/gen/agony (11).ogg', 100, TRUE)
				playsound(src, 'sound/vo/mobs/ghost/laugh (5).ogg', 100, TRUE)
				to_chat(user, "<font color='red'>我的胳膊，疼死了！该死，这台神经锁加固过，我早该看仔细点！</font>")
				//anti chudling prevention for remote areas
				return
			else
				user.visible_message(span_warning("[user]正在把王冠装到神经锁上！"))
				if(do_after(user, 50))
					if(!drilling)
						user.visible_message(span_warning("[user]把王冠装在了神经锁顶上！"))
						icon_state = "atm_crown"
						has_reported = FALSE
						drilling = TRUE
						drill(src)
						qdel(P)
						message_admins("[usr.key]将贪婪之冠装在了一台神经锁上。")
						return
		else if(istype(P, /obj/item/roguecoin)) // 自定义修改：只有持币存款且未开户时才提示开户
			say("未找到账户。请放入手指进行检查。"); return
	return ..()

/obj/structure/roguemachine/atm/examine(mob/user)
	. += ..()
	. += span_smallnotice("王权征税 - 契约税：[round(SStreasury.get_tax_rate(TAX_CATEGORY_CONTRACT_LEVY) * 100)]%，斩首税：[round(SStreasury.get_tax_rate(TAX_CATEGORY_HEADEATER_LEVY) * 100)]%，进口税：[round(SStreasury.get_tax_rate(TAX_CATEGORY_IMPORT_TARIFF) * 100)]%，出口税：[round(SStreasury.get_tax_rate(TAX_CATEGORY_EXPORT_DUTY) * 100)]%")
	var/datum/decree/concordat = SStreasury.get_decree(DECREE_ZENITSTADT_CONCORDAT)
	if(concordat?.active)
		. += span_smallnotice("天顶城协定：每笔应税交易中，有 [round(CONCORDAT_TITHE_RATE * 100)]% 从王权的份额中抽作什一税，献给十神教会。")
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		var/poll_category = SStreasury.get_poll_tax_category(H)
		if(poll_category)
			var/pretty = SStreasury.get_poll_tax_category_pretty_name(poll_category)
			if(SStreasury.is_poll_tax_charter_exempt(H, poll_category))
				. += span_smallnotice("人头税（[pretty]）：依敕令豁免")
			else
				var/rate = SStreasury.get_poll_tax_rate_for(H, poll_category)
				if(rate > 0)
					. += span_smallnotice("人头税（[pretty]）：[rate]玛门/天")
				else if(rate < 0)
					. += span_smallnotice("人头税（[pretty]）：[-rate]玛门/天 补贴")
				else
					. += span_smallnotice("人头税（[pretty]）：无")

/obj/structure/roguemachine/atm/proc/drill(obj/structure/roguemachine/atm)
	if(!drilling)
		return
	if(SStreasury.discretionary_fund.balance <50)
		new /obj/item/coveter(loc)
		loc.visible_message(span_warning("随着国库的最后一点钱从神经锁中涌出，王冠嘎然而止！"))
		playsoundtoken(src, 'sound/misc/DrillDone.ogg', 70, SOUND_RANGE + 1, vary = TRUE, sample_rate = 48000)
		icon_state = "atm"
		drilling = FALSE
		has_reported = FALSE
		return
	if(mammonsiphoned >199) // The cap variable for siphoning.
		new /obj/item/coveter(loc)
		loc.visible_message(span_warning("达到最大提款限额！神经锁在哭泣。"))
		playsoundtoken(src, 'sound/misc/DrillDone.ogg', 70, SOUND_RANGE + 1, vary = TRUE, sample_rate = 48000)
		icon_state = "atm_broken"
		drilled = TRUE
		drilling = FALSE
		has_reported = FALSE
		return
	else
		loc.visible_message(span_warning("当王冠工作时，发出可怕的刮擦声..."))
		if(!has_reported)
			send_ooc_note("有一名自由民的寄生虫正在榨取一台神经锁！位置：[location_tag ? get_building_display(location_tag) : "未知"]", job = list("Grand Duke", "Steward", "Clerk"))
			has_reported = TRUE
		playsoundtoken(src, 'sound/misc/TheDrill.ogg', 70, SOUND_RANGE + 1, vary = TRUE)
		addtimer(CALLBACK(src, PROC_REF(drill_payout)), 100) // The time it takes to complete an interval. If you adjust this, please adjust the sound too. It's 'about' perfect at 100. Anything less It'll start overlapping.

/obj/structure/roguemachine/atm/proc/drill_payout()
	loc.visible_message(span_warning("神经锁倾泻出它的赏金！"))
	SStreasury.burn(SStreasury.discretionary_fund, 20, "ATM drill - Freefolk")
	record_treasury_expense(TREASURY_FLOW_MISC, "ATM Drill", 20)
	mammonsiphoned += 20
	budget2change(20, null, "银")
	playsound(src, 'sound/misc/coindispense.ogg', 70, TRUE)
	drill(src)

/obj/structure/roguemachine/atm/attack_right(mob/living/carbon/human/user)
	if(drilling)
		to_chat(user,"<font color='yellow'>我开始从神经锁上卸下王冠...</font>" )
		if(do_after(user, 30, src))
			if(!drilling)
				return
			new /obj/item/coveter(loc)
			user.visible_message(span_warning("[user]卸下了王冠！"))
			icon_state = "atm"
			drilling = !drilling
	else
		return

/obj/item/coveter
	name = "贪婪之冠"
	desc = "一顶渴求神经锁眉心与金库颚钳的王冠；紧要关头，也能被安在受制者头上，榨干其神经锁账户。"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "crown_object"
	force = 10
	throwforce = 10
	dropshrink = 0.8
	w_class = WEIGHT_CLASS_NORMAL
	obj_flags = CAN_BE_HIT
	var/is_active
	var/needed_cycles
	var/slow_drain = 10
	var/slow_delay = 10
	var/fast_drain = 50
	var/static/list/fast_effects =	list("agony","crunch","whimper","cry","silence")
	var/static/list/slow_effects =	list("whimper","cry","silence")
	sellprice = 100

/obj/item/coveter/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(!proximity_flag)	//Not adjacent
		return
	if(!ishuman(target)) //We're not robbing goats with this
		return
	if(is_active)		//We're already draining
		to_chat(user,span_info("它已经开始抽取了！"))
		return
	var/mob/living/carbon/human/H = target
	if(!H.client)	//The target's DCed or bugged out or is an NPC
		return
	if(H.stat)	//They're dead
		to_chat(user,span_info("对方的血已经停了。你得找个活人来用这个。"))
		return
	if(!H.restrained())
		to_chat(user,span_info("对方必须先被控制住。"))
		return
	if(H.head)
		to_chat(user,span_info("对方的头被遮住了。"))
		return
	if(SStreasury.has_account(H))
		if(SStreasury.get_balance(H) > 0)
			if(SStreasury.get_balance(H) < 10)
				to_chat(user,span_info("对方血里剩下的太少，不值得费工夫去取。"))
				return
			var/turf/T = get_turf(H)
			var/sum
			var/choice = translation_button_alert(user, "你想怎么取走它？迅猛张扬，还是缓慢安静？", "选择", list("迅猛" = "Fast", "缓慢" = "Slow", "算了" = "Nevermind"))
			switch(choice)
				if("Fast")
					is_active = TRUE
					needed_cycles = round(SStreasury.get_balance(H) / fast_drain)
					if(needed_cycles == 0)	//If you have less than 50 mammon, you'll still get drained at least once.
						needed_cycles = 1
					user.visible_message(span_warn("[user]猛地将[src]刺进了[H]的前额！"))
					playsound(H, 'sound/combat/hits/pick/genpick (1).ogg', 100)
					playsoundtoken(src, 'sound/misc/TheDrill.ogg', 70, SOUND_RANGE + 1, vary = TRUE)
					to_chat(H,span_info("<font color ='red'>锋利的爪钩刺进了你的头骨。有股温热的液体正顺着你的头往下淌。</font>"))
					for(var/i = 1,i<=needed_cycles,i++)
						if(do_after(user, 25))
							var/coins = floor(min(fast_drain, SStreasury.get_balance(H)) / 10)
							if(coins <= 0 || !SStreasury.burn(SStreasury.get_account(H), coins * 10, "Coveter Crown - Freefolk"))
								playsound(src, 'sound/misc/DrillDone.ogg', 70, TRUE)
								is_active = FALSE
								to_chat(H,span_info("<font color ='red'>你感到自己几乎被抽干了。</font>"))
								if(sum)
									send_ooc_note("有一名自由民的寄生虫从神经主 [H.real_name] 的血脉中抽走了 [sum]。", job = list("Grand Duke", "Steward", "Clerk"))
								break
							sum += coins * 10
							new /obj/item/roguecoin/gold(T, coins)
							if(prob(needed_cycles*2))
								drain_effect_fast(H)
							if(i == needed_cycles)	//Last cycle.
								playsoundtoken(src, 'sound/misc/DrillDone.ogg', 70, SOUND_RANGE + 1, vary = TRUE, sample_rate = 48000)
								is_active = FALSE
								to_chat(H,span_info("<font color ='red'>你感到自己被抽空了。</font>"))
								send_ooc_note("有一名自由民的寄生虫从神经主 [H.real_name] 的血脉中抽走了 [sum]。", job = list("Grand Duke", "Steward", "Clerk"))
						else
							is_active = FALSE
							if(sum)
								send_ooc_note("有一名自由民的寄生虫从神经主 [H.real_name] 的血脉中抽走了 [sum]。", job = list("Grand Duke", "Steward", "Clerk"))
							break
				if("Slow")
					is_active = TRUE
					needed_cycles = round(SStreasury.get_balance(H) / slow_drain)
					if(needed_cycles == 0)	//If you have less than 10 mammon, you'll still get drained at least once.
						needed_cycles = 1
					user.visible_message(span_warn("[user]小心而有条不紊地将[src]对准了[H]的额头……"))
					to_chat(H,span_info("细小的爪钩扎进了你的头里。有股温热的液体正顺着你的脸颊流下。"))
					playsound(H, 'sound/gore/flesh_eat_01.ogg', 100)
					var/obj/item/bodypart/head = H.get_bodypart(BODY_ZONE_HEAD)
					head.add_wound(/datum/wound/slash)
					head.update_disabled()
					H.apply_damage(10, BRUTE, head)
					for(var/i = 1,i<=needed_cycles,i++)
						if(do_after(user, 10))
							var/coins = floor(min(slow_drain, SStreasury.get_balance(H)) / 10)
							if(coins <= 0 || !SStreasury.burn(SStreasury.get_account(H), coins * 10, "Coveter Crown - Freefolk"))
								is_active = FALSE
								if(sum)
									send_ooc_note("有一名自由民的寄生虫从神经主 [H.real_name] 的血脉中抽走了 [sum]。", job = list("Grand Duke", "Steward", "Clerk"))
								break
							sum += coins * 10
							new /obj/item/roguecoin/gold(T, coins)
							if(prob(needed_cycles*2))
								drain_effect_fast(H)
							if(i == needed_cycles)	//Last cycle.
								is_active = FALSE
								send_ooc_note("有一名自由民的寄生虫从神经主 [H.real_name] 的血脉中抽走了 [sum]。", job = list("Grand Duke", "Steward", "Clerk"))
						else
							is_active = FALSE
							if(sum)
								send_ooc_note("有一名自由民的寄生虫从神经主 [H.real_name] 的血脉中抽走了 [sum]。", job = list("Grand Duke", "Steward", "Clerk"))
							break
				if("Nevermind")
					return
				else
					return
		else
			to_chat(user,span_info("对方已经没什么可让我们拿走的了。"))
			return

	else
		to_chat(user,span_info("对方的血未受[SSticker.realm_type_short]的神经主污染。没有什么可拿的。"))
		return
/obj/item/coveter/proc/drain_effect_fast(mob/living/carbon/human/H)
	var/consequence = pick(fast_effects)
	var/obj/item/bodypart/head = H.get_bodypart(BODY_ZONE_HEAD)
	switch(consequence)
		if("crunch")
			playsound(src.loc, 'sound/items/beartrap.ogg', 300, TRUE, -1)
			visible_message(span_info("<font color ='red'>它在抽取时直接刺穿了骨头！</font>"))
			head.add_wound(/datum/wound/fracture)
			head.update_disabled()
			H.apply_damage(50, BRUTE, head)
			H.emote("agony")
		if("agony")
			H.apply_damage(10, BRUTE, head)
			H.emote("agony")
		if("whimper")
			H.apply_damage(10, BRUTE, head)
			H.emote("whimper")
		if("cry")
			H.apply_damage(10, BRUTE, head)
			H.emote("cry")
		if("silence")
			return
		else
			return

/obj/item/coveter/proc/drain_effect_slow(mob/living/carbon/human/H)
	var/consequence = pick(slow_effects)
	switch(consequence)
		if("whimper")
			H.emote("whimper")
		if("cry")
			H.emote("cry")
		if("silence")
			return
		else
			return
