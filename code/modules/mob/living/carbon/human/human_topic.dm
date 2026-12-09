GLOBAL_VAR_INIT(year, time2text(world.realtime,"YYYY"))
GLOBAL_VAR_INIT(year_integer, text2num(year)) // = 2013???

/mob/living/carbon/human/Topic(href, href_list)
	var/observer_privilege = isobserver(usr)

	if(href_list["task"] == "bloodpoolinfo")
		to_chat(usr, span_notice("能提供血能的可用血液与总血量并不相同。血液需要一段时间，才能成为我们的养分。"))
		return

	if(href_list["task"] == "open_language_menu")
		if(!ismob(usr))
			return
		var/datum/language_holder/H = get_language_holder()
		H.open_language_menu(usr)

	if(href_list["task"] == "view_headshot")
		if(!ismob(usr))
			return
		var/datum/examine_panel/mob_examine_panel = new(src)
		mob_examine_panel.holder = src
		mob_examine_panel.viewing = usr
		mob_examine_panel.ui_interact(usr)
		return

	if(href_list["task"] == "gnoll_view_tracked")
		if(!ismob(usr) || usr != src)
			return
		gnoll_view_tracked_char()

	if(href_list["inspect_limb"] && (observer_privilege || usr.canUseTopic(src, BE_CLOSE, NO_DEXTERITY)))
		var/list/msg = list()
		var/mob/user = usr
		var/checked_zone = check_zone(href_list["inspect_limb"])
		var/obj/item/bodypart/bodypart = get_bodypart(checked_zone)
		if(bodypart)
			var/list/bodypart_status = bodypart.inspect_limb(user)
			if(length(bodypart_status))
				msg += bodypart_status
			else
				msg += "<B>[parse_zone(bodypart.body_zone, bodypart)]：</B>"
				msg += "[parse_zone(bodypart.body_zone, bodypart)]状况良好。"
		else
			msg += "<B>[parse_zone(checked_zone)]：</B>"
			msg += "<span class='dead'>该部位缺失！</span>"
		to_chat(usr, "<span class='info'>[msg.Join("\n")]</span>")

	if(href_list["embedded_object"] && usr.canUseTopic(src, BE_CLOSE, NO_DEXTERITY))
		var/obj/item/bodypart/L = locate(href_list["embedded_limb"]) in bodyparts
		if(!L)
			return
		var/obj/item/I = locate(href_list["embedded_object"]) in L.embedded_objects
		if(!I) //no item, no limb, or item is not in limb or in the person anymore
			return
		var/time_taken = I.embedding.embedded_unsafe_removal_time*I.w_class
		if(usr == src)
			usr.visible_message("<span class='warning'>[usr]试图从自己的[parse_zone(L.body_zone, L)]中取出[I]。</span>","<span class='warning'>我试图从自己的[parse_zone(L.body_zone, L)]中取出[I]……</span>")
		else
			usr.visible_message("<span class='warning'>[usr]试图从[src]的[parse_zone(L.body_zone, L)]中取出[I]。</span>","<span class='warning'>我试图从[src]的[parse_zone(L.body_zone, L)]中取出[I]……</span>")
		if(do_after(usr, time_taken, needhand = TRUE, target = src))
			if(QDELETED(I) || QDELETED(L) || !L.remove_embedded_object(I))
				return
			var/hort = FALSE
			hort = L.receive_damage(I.embedding.embedded_unsafe_removal_pain_multiplier*I.w_class)//It hurts to rip it out, get surgery you dingus.
			usr.put_in_hands(I)
			if (hort && L.is_organic_limb())
				emote("pain", TRUE)
			playsound(loc, L.is_organic_limb() ? 'sound/foley/flesh_rem.ogg' : 'sound/foley/stone_scrape.ogg', 100, TRUE, -2)
			if(usr == src)
				usr.visible_message("<span class='notice'>[usr]从自己的[parse_zone(L.body_zone, L)]中拔出了[I]！</span>", "<span class='notice'>我成功从自己的[parse_zone(L.body_zone, L)]中取出了[I]。</span>")
			else
				usr.visible_message("<span class='notice'>[usr]从[src]的[parse_zone(L.body_zone, L)]中拔出了[I]！</span>", "<span class='notice'>我成功从[src]的[parse_zone(L.body_zone, L)]中取出了[I]。</span>")

	if(href_list["bandage"] && usr.canUseTopic(src, BE_CLOSE, NO_DEXTERITY))
		var/obj/item/bodypart/L = locate(href_list["bandaged_limb"]) in bodyparts
		if(!L)
			return

		if(!usr.Adjacent(src))
			to_chat(usr, span_warning("我得靠近些才能取下它！"))
			return

		var/obj/item/I = L.bandage
		if(!I)
			return
		var/time_to_unbandage = 5 SECONDS
		time_to_unbandage *= (1 - (usr.get_skill_level(/datum/skill/misc/medicine) * 0.15))
		if(usr == src)
			usr.visible_message("<span class='warning'>[usr]开始拆下自己[parse_zone(L.body_zone, L)]上的绷带。</span>","<span class='warning'>我开始拆下自己[parse_zone(L.body_zone, L)]上的绷带……</span>")
		else
			usr.visible_message("<span class='warning'>[usr]开始拆下[src]的[parse_zone(L.body_zone, L)]上的绷带。</span>","<span class='warning'>我开始拆下[src]的[parse_zone(L.body_zone, L)]上的绷带……</span>")
		if(do_after(usr, time_to_unbandage, needhand = TRUE, target = src))
			if(QDELETED(I) || QDELETED(L) || (L.bandage != I))
				return
			L.remove_bandage()
			usr.put_in_hands(I)

	if(href_list["item"]) //canUseTopic check for this is handled by mob/Topic()
		var/slot = text2num(href_list["item"])
		if(slot in check_obscured_slots(TRUE))
			to_chat(usr, span_warning("我够不着那里！有东西遮住了它。"))
			return

	if(href_list["species_lore"])
		if(!dna?.species?.desc)
			return
		var/datum/browser/popup = new(usr, "species_info", "<center>种族背景</center>", 460, 550)
		popup.set_content(dna.species.desc)
		popup.open()
		return

		//Social rank
	if(href_list["social_strata"])
		var/is_clergy = FALSE
		var/is_jester = FALSE
		var/is_druid = FALSE
		var/datum/job/J = SSjob.GetJob(job)
		if(J)
			if(J.department_flag == CHURCHMEN) //There may be a better way to check who is clergy, but this will do for now
				is_clergy = TRUE
			if(J.title == "Jester")
				is_jester = TRUE
			if(J.title == "Druid")
				is_druid = TRUE
		if(social_rank && !HAS_TRAIT(src, TRAIT_OUTLANDER))
			var/examiner_rank = usr.social_rank
			var/rank_name
			if(HAS_TRAIT(src, TRAIT_NOBLE) && social_rank < 4) //anyone with the noble trait that wasn't a noble is now at least a minor noble
				social_rank = SOCIAL_RANK_MINOR_NOBLE
			switch(social_rank)
				if(SOCIAL_RANK_DIRT)
					rank_name = "贱民"
				if(SOCIAL_RANK_PEASANT)
					rank_name = "农民"
				if(SOCIAL_RANK_YEOMAN)
					rank_name = "自由民"
				if(SOCIAL_RANK_MINOR_NOBLE)
					rank_name = is_clergy ? "低阶神职人员" : "低阶贵族"
				if(SOCIAL_RANK_NOBLE)
					rank_name = is_clergy ? "神职人员" : "贵族"
				if(SOCIAL_RANK_ROYAL)
					rank_name = is_clergy ? "教会领袖" : "王室成员"
			if(HAS_TRAIT(src, TRAIT_DISGRACED_NOBLE))
				rank_name = "失势贵族"
				social_rank = 3
			if(is_jester)
				rank_name = "弄臣"
			if(is_druid)
				rank_name = "德鲁伊"
			if(social_rank > examiner_rank)
				to_chat(usr, span_notice("此人的社会地位相当于<EM>[rank_name]</EM>，比我尊贵。"))
			if(social_rank == examiner_rank)
				to_chat(usr, span_notice("此人的社会地位相当于<EM>[rank_name]</EM>，与我平等。"))
			if(social_rank < examiner_rank)
				to_chat(usr, span_notice("此人的社会地位相当于<EM>[rank_name]</EM>，比我卑微。"))
		if(family_datum && !HAS_TRAIT(src, TRAIT_OUTLANDER))
			var/datum/family_member/FM = family_datum.GetMemberForPerson(src)
			to_chat(usr, span_notice("此人是[trim(family_datum.housename)]家族的成员。"))
			if(FM)
				var/list/relation_list = list()
				for(var/datum/family_member/R in family_datum.members)
					var/relation = FM.GetRelationshipTo(R)
					if(R.person && relation && relation != "distant relative")
						var/adopted = R.adoption_status && (relation in list("son", "daughter", "child", "brother", "sister"))
						var/label = get_family_relation_display(relation)
						relation_list += "[R.person.real_name]（[label][adopted ? "，收养" : ""]）"
				if(relation_list.len)
					to_chat(usr, span_notice("亲友：[jointext(relation_list, "、")]。"))



	if(href_list["reveal_cosmetic"])
		if(mind && mind.cosmetic_class_title)
			var/actual_job = job ? (SSjob.GetJob(job)?.display_title || job) : "未知职业"
			to_chat(usr, span_notice("[mind.cosmetic_class_title]的实际职业是[actual_job]。"))
		return

	if(href_list["undiesthing"]) //canUseTopic check for this is handled by mob/Topic()
		if(!get_location_accessible(src, BODY_ZONE_PRECISE_GROIN, grabs = FALSE, skipundies = TRUE))
			to_chat(usr, span_warning("我够不着那里！有东西遮住了它。"))
			return
		if(!underwear)
			return
		usr.visible_message(span_warning("[usr]开始脱下[src]的[underwear.name]。"),span_warning("我开始脱下[src]的[underwear.name]……"))
		if(do_after(usr, 50, needhand = 1, target = src))
			var/obj/item/bodypart/chest = get_bodypart(BODY_ZONE_CHEST)
			chest.remove_bodypart_feature(underwear.undies_feature)
			underwear.forceMove(get_turf(src))
			if(iscarbon(usr))
				var/mob/living/carbon/C = usr
				C.put_in_hands(underwear)
			underwear = null

	if(href_list["legwearsthing"]) //canUseTopic check for this is handled by mob/Topic()
		if(!get_location_accessible(src, BODY_ZONE_PRECISE_GROIN, grabs = FALSE, skipundies = TRUE))
			to_chat(usr, span_warning("我够不着那里！有东西遮住了它。"))
			return
		if(!legwear_socks)
			return
		usr.visible_message(span_warning("[usr]开始脱下[src]的[legwear_socks.name]。"),span_warning("我开始脱下[src]的[legwear_socks.name]……"))
		if(do_after(usr, 50, needhand = 1, target = src))
			var/obj/item/bodypart/chest = get_bodypart(BODY_ZONE_CHEST)
			chest.remove_bodypart_feature(legwear_socks.legwears_feature)
			legwear_socks.forceMove(get_turf(src))
			if(iscarbon(usr))
				var/mob/living/carbon/C = usr
				C.put_in_hands(legwear_socks)
			legwear_socks = null
	if(href_list["chastitything"])
		modular_handle_chastitything(usr)
		return

	if(href_list["pockets"] && usr.canUseTopic(src, BE_CLOSE, NO_DEXTERITY)) //TODO: Make it match (or intergrate it into) strippanel so you get 'item cannot fit here' warnings if mob_can_equip fails
		var/pocket_side = href_list["pockets"]
		var/pocket_id = (pocket_side == "right" ? SLOT_R_STORE : SLOT_L_STORE)
		var/obj/item/pocket_item = (pocket_id == SLOT_R_STORE ? r_store : l_store)
		var/obj/item/place_item = usr.get_active_held_item() // Item to place in the pocket, if it's empty

		var/delay_denominator = 1
		if(pocket_item && !(pocket_item.item_flags & ABSTRACT))
			if(HAS_TRAIT(pocket_item, TRAIT_NODROP))
				to_chat(usr, "<span class='warning'>我试图掏空[src]的[pocket_side == "right" ? "右" : "左"]口袋，里面的东西好像卡住了！</span>")
			to_chat(usr, "<span class='notice'>我试图掏空[src]的[pocket_side == "right" ? "右" : "左"]口袋。</span>")
		else if(place_item && place_item.mob_can_equip(src, usr, pocket_id, 1) && !(place_item.item_flags & ABSTRACT))
			to_chat(usr, "<span class='notice'>我试图把[place_item]放进[src]的[pocket_side == "right" ? "右" : "左"]口袋。</span>")
			delay_denominator = 4
		else
			return

		if(do_mob(usr, src, POCKET_STRIP_DELAY/delay_denominator)) //placing an item into the pocket is 4 times faster
			if(pocket_item)
				if(pocket_item == (pocket_id == SLOT_R_STORE ? r_store : l_store)) //item still in the pocket we search
					dropItemToGround(pocket_item)
			else
				if(place_item)
					if(place_item.mob_can_equip(src, usr, pocket_id, FALSE, TRUE))
						usr.temporarilyRemoveItemFromInventory(place_item, TRUE)
						equip_to_slot(place_item, pocket_id, TRUE)
					//do nothing otherwise
				//updating inv screen after handled by living/Topic()
		else
			// Display a warning if the user mocks up
			to_chat(src, "<span class='warning'>我感觉有人在摸索我的[pocket_side == "right" ? "右" : "左"]口袋！</span>")

	if(href_list["task"] == "assess")
		if(!ishuman(usr))
			return
		if(!ishuman(src))
			return
		var/success = FALSE
		var/obscured_name = FALSE

		var/static/list/unknown_names = list(
		"未知",
		"未知男子",
		"未知女子",
		)

		var/mob/living/carbon/human/H = src
		var/mob/living/carbon/human/user = usr
		var/intellectual = HAS_TRAIT(user, TRAIT_INTELLECTUAL)

		if(H.get_visible_name() in unknown_names)
			obscured_name = TRUE

		if(get_dist(user, H) <= (2 + clamp(floor(((user.STAPER - 10))),-1, 4) + intellectual))
			success = TRUE
		if(!success)
			to_chat(user, span_info("对方已经走得太远了！"))
			return
		user.visible_message("[user]开始打量[src]。")

		if(do_mob(user, src, ((intellectual ? 20 : 40)) - (user.STAINT - 10) - (user.STAPER - 10) - user.get_skill_level(/datum/skill/misc/reading), uninterruptible = intellectual, double_progress = (intellectual ? FALSE : TRUE)))
			var/is_guarded = HAS_TRAIT(src, TRAIT_GUARD_RAISED)	//Will scramble Stats and prevent skills from being shown
			var/is_smart = FALSE	//Maximum info (all skills, gear and stats) either Intellectual virtue or having high enough PER / INT / Reading
			var/is_stupid = FALSE	//Less than 9 INT, Intellectual virtue overrides it.
			var/is_normal = FALSE	//High amount of info -- most gear slots, combat skills. No stats.
			//If you don't get any of these, you'll still get to see 3 gear slots and shown weapon skills in Assess.
			if(intellectual || ((user.STAINT - 10) + (user.STAPER - 10) + user.get_skill_level(/datum/skill/misc/reading)) >= 10)
				is_smart = TRUE
			if(user.STAINT < 10 && !is_smart)
				is_stupid = TRUE
			if(!is_smart && !is_stupid && ((user.STAINT - 10) + (user.STAPER - 10) + user?.get_skill_level(/datum/skill/misc/reading)) >= 5)
				is_normal = TRUE
			var/list/dat = list()
			dat += "<div style='display:flex;width:100%'>"
			dat += "<span style='width:20%;text-align:center;vertical-align: text-top;box-sizing:border-box'>"
			if(intellectual && (!obscured_name || H.client?.prefs.masked_examine))
				dat += "<b>属性：</b><br><br>"
				if(!is_guarded)
					dat +=("[get_stat_display_name(STATKEY_STR)]：\Roman [H.STASTR]<br>")
					dat +=("[get_stat_display_name(STATKEY_PER)]：\Roman [H.STAPER]<br>")
					dat +=("[get_stat_display_name(STATKEY_INT)]：\Roman [H.STAINT]<br>")
					dat +=("[get_stat_display_name(STATKEY_CON)]：\Roman [H.STACON]<br>")
					dat +=("[get_stat_display_name(STATKEY_WIL)]：\Roman [H.STAWIL]<br>")
					dat +=("[get_stat_display_name(STATKEY_SPD)]：\Roman [H.STASPD]<br>")
				else
					dat +=("[get_stat_display_name(STATKEY_STR)]：\Roman [rand(1,20)]<br>")
					dat +=("[get_stat_display_name(STATKEY_PER)]：\Roman [rand(1,20)]<br>")
					dat +=("[get_stat_display_name(STATKEY_INT)]：\Roman [rand(1,20)]<br>")
					dat +=("[get_stat_display_name(STATKEY_CON)]：\Roman [rand(1,20)]<br>")
					dat +=("[get_stat_display_name(STATKEY_WIL)]：\Roman [rand(1,20)]<br>")
					dat +=("[get_stat_display_name(STATKEY_SPD)]：\Roman [rand(1,20)]<br>")
				if(is_guarded || job == "Jester")
					dat += "感觉有些不对劲……"
			dat += "</span><span style='width:50%;text-align:center;vertical-align: text-top;box-sizing:border-box'><table style='width:100%'>"
			var/list/damtypes = list("blunt","slash","stab","piercing")
			var/list/body_parts = list(skin_armor, harpy_foot_skin, head, wear_mask, wear_wrists, gloves, wear_neck, cloak, wear_armor, wear_shirt, shoes, wear_pants, backr, backl, belt, s_store, glasses, ears, wear_ring) // 自定义修改：护甲评估计入独立的足部表皮。
			var/list/coverage_exposed = list(READABLE_ZONE_HEAD, READABLE_ZONE_CHEST, READABLE_ZONE_ARMS, READABLE_ZONE_L_ARM, READABLE_ZONE_R_ARM, READABLE_ZONE_LEGS, READABLE_ZONE_L_LEG, READABLE_ZONE_R_LEG, READABLE_ZONE_NOSE, READABLE_ZONE_MOUTH, READABLE_ZONE_EYES, READABLE_ZONE_NECK, READABLE_ZONE_VITALS, READABLE_ZONE_GROIN, READABLE_ZONE_HANDS, READABLE_ZONE_L_HAND, READABLE_ZONE_R_HAND, READABLE_ZONE_FEET, READABLE_ZONE_L_FOOT, READABLE_ZONE_R_FOOT)
			var/list/coverage = list()	//All of the covered areas
			var/list/blunt_max = list()	//Highest armor prot values
			var/list/slash_max = list()
			var/list/stab_max = list()
			var/list/piercing_max = list()
			for(var/part in body_parts)
				if(!part)
					continue
				if(part && istype(part, /obj/item/clothing))
					var/obj/item/clothing/C = part
					var/list/readable_coverage
					if(C.max_integrity)
						if(C.obj_integrity <= 0)
							continue
						if(C.integrity_failure)
							if(C.obj_broken)
								continue
					if(!C.armor)	//No armor -- no need to care about it
						continue
					if(C.armor)
						if(C.armor.slash == 0 && C.armor.stab == 0 && C.armor.blunt == 0 && C.armor.piercing == 0)	//No armor but there's an armor datum. Useless for Assess, so we skip it.
							continue
					if(C.body_parts_covered_dynamic)
						readable_coverage = body_parts_covered2organ_names(C.body_parts_covered_dynamic, verbose = TRUE)
					for(var/coverageflag in readable_coverage)
						for(var/type in damtypes)
							switch(type)			//We get the max armor  values for this coverage flag
								if("blunt")
									blunt_max[coverageflag] = max(C.armor.getRating(type), blunt_max[coverageflag])
								if("slash")
									slash_max[coverageflag] = max(C.armor.getRating(type), slash_max[coverageflag])
								if("stab")
									stab_max[coverageflag] = max(C.armor.getRating(type), stab_max[coverageflag])
								if("piercing")
									piercing_max[coverageflag] = max(C.armor.getRating(type), piercing_max[coverageflag])
						coverage[coverageflag] += 1
						switch(coverageflag)		//This removes covered zones from the _exposed list. The remainder, if any, will be highlighted in red as an "exposed" zone.
							if(READABLE_ZONE_L_ARM)
								coverage_exposed.Remove(READABLE_ZONE_ARMS, READABLE_ZONE_L_ARM)
							if(READABLE_ZONE_R_ARM)
								coverage_exposed.Remove(READABLE_ZONE_ARMS, READABLE_ZONE_R_ARM)	//Since individual limbs can be exposed, this is needed for the accuracy / granularity of the printout.
							if(READABLE_ZONE_L_LEG)
								coverage_exposed.Remove(READABLE_ZONE_LEGS, READABLE_ZONE_L_LEG)	//However it do be ugly.
							if(READABLE_ZONE_R_LEG)
								coverage_exposed.Remove(READABLE_ZONE_LEGS, READABLE_ZONE_R_LEG)
							if(READABLE_ZONE_L_HAND)
								coverage_exposed.Remove(READABLE_ZONE_HANDS, READABLE_ZONE_L_HAND)
							if(READABLE_ZONE_R_HAND)
								coverage_exposed.Remove(READABLE_ZONE_HANDS, READABLE_ZONE_R_HAND)
							if(READABLE_ZONE_R_FOOT)
								coverage_exposed.Remove(READABLE_ZONE_FEET, READABLE_ZONE_R_FOOT)
							if(READABLE_ZONE_L_FOOT)
								coverage_exposed.Remove(READABLE_ZONE_FEET, READABLE_ZONE_L_FOOT)
							else
								coverage_exposed.Remove(coverageflag)
			for(var/coverageflag in coverage)	//We go through the set up list and filter out redundancies. (ie Left Arm & Right Arm having identical stats to Arms)
				switch(coverageflag)
					if(READABLE_ZONE_ARMS)
						if(coverage[READABLE_ZONE_L_ARM] == coverage[READABLE_ZONE_R_ARM])
							if((blunt_max[READABLE_ZONE_L_ARM] == blunt_max[READABLE_ZONE_R_ARM]) && (slash_max[READABLE_ZONE_L_ARM] == slash_max[READABLE_ZONE_R_ARM]) && (stab_max[READABLE_ZONE_L_ARM] == stab_max[READABLE_ZONE_R_ARM]))
								coverage.Remove(READABLE_ZONE_L_ARM, READABLE_ZONE_R_ARM)
							else
								coverage.Remove(READABLE_ZONE_ARMS)
						else
							coverage.Remove(READABLE_ZONE_ARMS)
					if(READABLE_ZONE_LEGS)
						if(coverage[READABLE_ZONE_L_LEG] == coverage[READABLE_ZONE_R_LEG])
							if((blunt_max[READABLE_ZONE_L_LEG] == blunt_max[READABLE_ZONE_R_LEG]) && (slash_max[READABLE_ZONE_L_LEG] == slash_max[READABLE_ZONE_R_LEG]) && (stab_max[READABLE_ZONE_L_LEG] == stab_max[READABLE_ZONE_R_LEG]))
								coverage.Remove(READABLE_ZONE_L_LEG, READABLE_ZONE_R_LEG)
							else
								coverage.Remove(READABLE_ZONE_LEGS)
						else
							coverage.Remove(READABLE_ZONE_LEGS)
					if(READABLE_ZONE_HANDS)
						if(coverage[READABLE_ZONE_L_HAND] == coverage[READABLE_ZONE_R_HAND])
							if((blunt_max[READABLE_ZONE_L_HAND] == blunt_max[READABLE_ZONE_R_HAND]) && (slash_max[READABLE_ZONE_L_HAND] == slash_max[READABLE_ZONE_R_HAND]) && (stab_max[READABLE_ZONE_L_HAND] == stab_max[READABLE_ZONE_R_HAND]))
								coverage.Remove(READABLE_ZONE_L_HAND, READABLE_ZONE_R_HAND)
							else
								coverage.Remove(READABLE_ZONE_HANDS)
						else
							coverage.Remove(READABLE_ZONE_HANDS)
					if(READABLE_ZONE_FEET)
						if(coverage[READABLE_ZONE_L_FOOT] == coverage[READABLE_ZONE_R_FOOT])
							if((blunt_max[READABLE_ZONE_L_FOOT] == blunt_max[READABLE_ZONE_R_FOOT]) && (slash_max[READABLE_ZONE_L_FOOT] == slash_max[READABLE_ZONE_R_FOOT]) && (stab_max[READABLE_ZONE_L_FOOT] == stab_max[READABLE_ZONE_R_FOOT]))
								coverage.Remove(READABLE_ZONE_L_FOOT, READABLE_ZONE_R_FOOT)
							else
								coverage.Remove(READABLE_ZONE_FEET)
						else
							coverage.Remove(READABLE_ZONE_FEET)
			for(var/exposedzone in coverage_exposed)	//We also filter out redundancies from the exposed remainder. Mostly L / Rs if there's a combined flag that slipped through.
				switch(exposedzone)
					if(READABLE_ZONE_HANDS)
						coverage_exposed.Remove(READABLE_ZONE_L_HAND, READABLE_ZONE_R_HAND)
					if(READABLE_ZONE_ARMS)
						coverage_exposed.Remove(READABLE_ZONE_L_ARM, READABLE_ZONE_R_ARM)
					if(READABLE_ZONE_LEGS)
						coverage_exposed.Remove(READABLE_ZONE_L_LEG, READABLE_ZONE_R_LEG)
					if(READABLE_ZONE_FEET)
						coverage_exposed.Remove(READABLE_ZONE_L_FOOT, READABLE_ZONE_R_FOOT)
					if(READABLE_ZONE_HEAD)
						coverage_exposed.Remove(READABLE_ZONE_MOUTH, READABLE_ZONE_EYES, READABLE_ZONE_NOSE)

			if(!is_stupid)
				dat += "<tr><td colspan='6'><b><center>身体：</center></b></tr><tr><td>部位</td><td>层数</td><td>钝击</td><td>劈砍</td><td>刺击</td><td>穿刺</td></tr>"
			if(length(coverage))
				var/str
				if(!is_smart && !is_normal)	//We get a significantly simplified printout if we don't have the stats / trait
					coverage.Remove(READABLE_ZONE_NECK, READABLE_ZONE_MOUTH, READABLE_ZONE_EYES, READABLE_ZONE_NOSE, READABLE_ZONE_FACE, READABLE_ZONE_VITALS, READABLE_ZONE_GROIN, READABLE_ZONE_HANDS, READABLE_ZONE_FEET, READABLE_ZONE_L_FOOT, READABLE_ZONE_R_FOOT, READABLE_ZONE_L_HAND, READABLE_ZONE_R_HAND, READABLE_ZONE_L_ARM, READABLE_ZONE_R_ARM, READABLE_ZONE_L_LEG, READABLE_ZONE_R_LEG)
				if(!is_smart && is_normal)
					coverage.Remove(READABLE_ZONE_NECK, READABLE_ZONE_MOUTH, READABLE_ZONE_EYES, READABLE_ZONE_NOSE, READABLE_ZONE_FACE, READABLE_ZONE_VITALS, READABLE_ZONE_GROIN, READABLE_ZONE_HANDS, READABLE_ZONE_FEET, READABLE_ZONE_L_FOOT, READABLE_ZONE_R_FOOT, READABLE_ZONE_L_HAND, READABLE_ZONE_R_HAND)
				if(!is_stupid)
					if(is_normal || is_smart)
						if(length(coverage_exposed))
							for(var/exposed in coverage_exposed)
								str += "<tr><td><b>[exposed]</b></td><td colspan='5'> <font color = '#770404'><b>EXPOSED!</B></font><td></tr>"
					for(var/thing in coverage)
						str += "<tr><td><b>[thing]</b></td><td><b>[coverage[thing]]</b></td><td>[colorgrade_rating("", blunt_max[thing], TRUE)]</td><td>[colorgrade_rating("", slash_max[thing], TRUE)]</td><td>[colorgrade_rating("", stab_max[thing], TRUE)]</td><td>[colorgrade_rating("", piercing_max[thing], TRUE)]</td></tr>"
					dat += str
				else
					dat += "<tr><td colspan='6'><b><center>我看不明白！打就是了！</center></b></td></tr>"
			else
				dat += "<tr><td colspan='6'><b><center>此人一丝不挂，赤条条的人自然不怕扒手。</center></b></td></tr>"
			dat += "</table></span>"

			dat += "<span style='width:30%;text-align:center;vertical-align: text-top;box-sizing:border-box'>"
			if(!is_guarded && !is_stupid && (!obscured_name || H.client?.prefs.masked_examine))	//We don't see Guarded people's skills at all.
				dat += "<b>技能：</b><br><br>"
				var/list/wornstuff = list(H.backr, H.backl, H.beltl, H.beltr)
				if(!is_normal && !is_smart)	//At minimum we get to see the skills of the weapons the person is holding, if we have them.
					for(var/stuff in wornstuff)
						if(stuff)
							if(istype(stuff, /obj/item))
								var/obj/item/wornthing = stuff
								if(wornthing.associated_skill)
									var/datum/skill/SK = wornthing.associated_skill
									if(user.get_skill_level(SK) > 0)
										dat += "<font size = 4; font color = '#dddada'><b>[SK.name]</b><br></font>"
										var/skilldiff = user.get_skill_level(SK) - H.get_skill_level(SK)
										dat += "[skilldiff_report(skilldiff)] <br>"
										dat += "-----------------------<br>"
					for(var/obj/item/I in held_items)	//Also what's in their hands!
						if(!(I.item_flags & ABSTRACT))
							if(I.associated_skill)
								var/datum/skill/SK = I.associated_skill
								if(user.get_skill_level(SK) > 0)
									dat += "<font size = 4; font color = '#dddada'><b>[SK.name]</b><br></font>"
									var/skilldiff = user.get_skill_level(SK) - H.get_skill_level(SK)
									dat += "[skilldiff_report(skilldiff)] <br>"
									dat += "-----------------------<br>"
				else	//Otherwise, we get to see all of their combat skills
					for(var/S in subtypesof(/datum/skill/combat))
						var/datum/skill/combat/SK = S
						if(user.get_skill_level(S) > 0)
							dat += "<font size = 4; font color = '#dddada'><b>[SK.name]</b><br></font>"
							var/skilldiff = user.get_skill_level(S) - H.get_skill_level(S)
							dat += "[skilldiff_report(skilldiff)] <br>"
							dat += "-----------------------<br>"
					if(is_smart)	//And if we're smart enough, /all/ skills.
						for(var/S in subtypesof(/datum/skill))
							if(user.get_skill_level(S) > 0)
								if(!ispath(S, /datum/skill/combat))	//We already did these.
									var/datum/skill/SL = S
									dat += "<font size = 4; font color = '#dddada'><b>[SL.name]</b><br></font>"
									var/skilldiff = user.get_skill_level(S) - H.get_skill_level(S)
									dat += "[skilldiff_report(skilldiff)] <br>"
									dat += "-----------------------<br>"
								else
									continue

			dat += "</span>"
			dat += "</div>"
			var/datum/browser/popup = new(user, "assess", ntitle = "评估[src]", nwidth = 1000, nheight = 600)
			popup.set_content(dat.Join())
			popup.open(FALSE)
		else
			user.visible_message("[user]没能完成对[src]的评估！")
		return

	if(href_list["task"] == "view_rumours_gossip")
		if(!ismob(usr))
			return
		var/msg = ""
		if(rumour && length(rumour))
			var/rumour_display = rumour
			rumour_display = html_encode(rumour_display)
			rumour_display = parsemarkdown_basic(rumour_display, hyperlink = TRUE)
			msg += "<b>我想起镇上关于[src]的传闻……</b><br>[rumour_display]"
		if(((HAS_TRAIT(usr, TRAIT_NOBLE)) || (HAS_TRAIT(usr, TRAIT_SLEUTH)) || (HAS_TRAIT(usr, TRAIT_GOSSIPER)) || observer_privilege) && length(noble_gossip))
			if(msg)
				msg += "<br><br>"
			var/gossip_display = noble_gossip
			gossip_display = html_encode(gossip_display)
			gossip_display = parsemarkdown_basic(gossip_display, hyperlink = TRUE)
			msg += "<b>我想起其他贵族私下议论过的、关于[src]的闲话……</b><br>[gossip_display]"
		if(msg)
			to_chat(usr, "<span class='info'>[msg]</span>")
		else //Edge-case of there being ONLY noble gossip, but we aren't a noble.
			to_chat(usr, "<span class='info'>关于此人的秘闻只在贵族之间流传……</span>")
		return

	return ..() //end of this massive fucking chain. TODO: make the hud chain not spooky. - Yeah, great job doing that. - I made it worse sorry guys.

/// Renders an armor tier as colored dots.
/// label: display name (e.g. "SLASH", "BLUNT")
/// tier: the DBLOCK or DR tier value (0-5)
/// max_tier: maximum dots to show (4 for DBLOCK, 5 for DR)
/proc/colorgrade_rating(label, tier, elaborate = FALSE, max_tier = 4)
	if(isnull(tier))
		tier = 0
	var/color
	switch(tier)
		if(0)
			color = "#808080"
		if(1)
			color = "#c0a739"
		if(2)
			color = "#e3e63c"
		if(3)
			color = "#1a9c00"
		if(4)
			color = "#339dff"
		if(5)
			color = "#c757af"
		else
			return "[label]（无效等级 [tier]！请联系开发者。）"
	// Build dot display
	var/dots = ""
	for(var/i in 1 to max_tier)
		if(i <= tier)
			dots += "<font color='[color]'>&#9679;</font>"
		else
			dots += "<font color='#404040'>&#9675;</font>"
	return "<font color='[color]'>[list("BLUNT" = "钝击", "SLASH" = "劈砍", "STAB" = "刺击", "PIERCING" = "穿刺", "FIRE" = "灼烧", "BURN" = "灼烧", "ACID" = "酸蚀")[label] || label]</font> [dots]"

/proc/skilldiff_report(input)
	switch (input)
		if(-6)
			return "<font color = '#ff4ad2'>我一窍不通，对方却无所不知</font>"
		if(-5)
			return "<font color = '#eb0000'><i>我毫无胜算</i></font>"
		if(-4)
			return "<font color = '#c53c3c'><i>我远不如对方</i></font>"
		if(-3)
			return "<font color = '#db8484'><i>我明显逊色</i></font>"
		if(-2)
			return "<font color = '#e4a1a1'><i>我不如对方</i></font>"
		if(-1)
			return "<font color = '#f8d3d3'><i>我略逊一筹</i></font>"
		if(0)
			return "我们旗鼓相当"
		if(1)
			return "<font color = '#3f6343'>我略胜一筹</font>"
		if(2)
			return "<font color = '#49944f'>我更胜一筹</font>"
		if(3)
			return "<font color = '#44db51'>我明显胜过对方</font>"
		if(4)
			return"<font color = '#62b4be'>我远胜对方</font>"
		if(5)
			return "<font color = '#2bdcfc'>对方在这方面毫无胜算</font>"
		if(6)
			return "<font color = '#ff4ad2'>对方一窍不通，不过是个毛头小子</font>"
