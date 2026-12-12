/datum/qingyun_covenant
	// Bookmarks are per swordmaster and independent of the daily conversation.
	var/open_chapter_rank = 0
	var/list/chapter_pages = list(0, 0, 0, 0, 0, 0)
	var/list/read_chapters = list()
	COOLDOWN_DECLARE(whisper_cooldown)

/datum/qingyun_covenant/proc/get_chapter(rank)
	var/static/list/catalog
	if(!catalog)
		catalog = json_decode(file2text('modular_z121/qingyun/chapters.json'))
	return catalog[rank]

/datum/qingyun_covenant/proc/chapter_title(rank)
	return get_chapter(rank)["title"]

/datum/qingyun_covenant/proc/chapter_action(action, list/params)
	if(action == "close_chapter")
		open_chapter_rank = 0
		return TRUE
	var/rank = params["rank"]
	if(!isnum(rank) || rank != round(rank) || rank < 1 || rank > stage)
		return FALSE
	if(action == "open_chapter")
		open_chapter_rank = rank
		if(!chapter_pages[rank])
			chapter_pages[rank] = 1
		return TRUE
	if(action != "turn_chapter" || open_chapter_rank != rank || chapter_pages[rank] != params["page"])
		return FALSE
	if(chapter_pages[rank] < length(get_chapter(rank)["pages"]))
		chapter_pages[rank]++
	else
		read_chapters |= rank
		chapter_pages[rank] = 0
		open_chapter_rank = 0
	return TRUE

/datum/qingyun_covenant/proc/add_chapter_data(list/data)
	var/list/shelf = list()
	data["chapters"] = shelf
	data["chapter"] = null
	for(var/rank in 1 to stage)
		var/list/chapter = get_chapter(rank)
		var/list/pages = chapter["pages"]
		var/page = chapter_pages[rank]
		var/list/entry = list("rank" = rank, "title" = chapter["title"], "read" = (rank in read_chapters), "page" = page, "total" = length(pages))
		shelf += list(entry)
		if(open_chapter_rank == rank)
			var/list/frame = pages[page]
			var/list/reading = entry.Copy()
			reading["speaker"] = frame[1]
			reading["text"] = frame[2]
			reading["face"] = frame[3]
			data["chapter"] = reading

/datum/qingyun_covenant/proc/breakthrough_whisper(rank)
	var/list/chapter = get_chapter(rank)
	to_chat(master.current, span_notice("<b>青云</b>「[chapter["whisper"]]」"))

/datum/qingyun_covenant/proc/whisper(event, urgent = FALSE)
	if(QDELETED(master?.current) || master.current.mind != master || (!urgent && !COOLDOWN_FINISHED(src, whisper_cooldown)))
		return FALSE
	// In each event, the three pairs correspond to affinity 0–29, 30–69 and 70–100.
	var/static/list/lines = list(
		"wounded" = list(
			list("退后。剑尖都抬不稳了，逞什么强？", "剑主，先顾伤口。宗里只剩你一个了。"),
			list("退两步。听见没有？我可没本事再送你走一回。", "你还想瞒我？血都顺着剑格流下来了。"),
			list("你答应过我什么？……回头再想，先躲开！", "疼就喊疼。别闭眼，听着我说话。"),
		),
		"recovered" = list(
			list("气息稳了。再歇片刻。", "能站住了？先别急着试剑。"),
			list("方才还嫌我吵。怎么，这会儿有力气回嘴了？", "这才像你。方才连应我一声都嫌费劲。"),
			list("手别抖了……算了，抖的是我。", "听见了，听见了。你喊一声，我就应一声，成了吧？"),
		),
		"reunited" = list(
			list("还认得这道剑契。好。", "剑主。下回离手，记得早些唤我。"),
			list("舍得来找我了？我还当你寻了把更称手的。", "再晚些，我就要自己去找你算账了。"),
			list("我数到七百就没数了。……谁说我在等你？", "先让我挨着你一会儿。去哪儿了，待会儿再说。"),
		),
		"worn" = list(
			list("停一停。看看我身上的伤。", "再用下去，怕是要折在你手里。"),
			list("再这么磕下去，我迟早得换个名字叫青云锯。", "你替人包扎倒是勤快。低头，手里还有一个。"),
			list("往日喊疼是逗你的。今天……轻些。", "这回换我有事求你了。得空先替我修一修，好么？"),
		),
		"revive" = list(
			list("剑契又有了动静。剑主，听得见么？", "方才唤你不应。我还以为，青云宗到此为止了。"),
			list("下回睡这么沉，我可要拿剑鞘敲你了。", "怎么回来得这样慢。山门口那条路，走岔了？"),
			list("……再叫我一声。方才那声，我没听清。", "我刚才同你说了好些话。没听见就算了。……回来就好。"),
		),
		"encounter" = list(
			list("剑主。仔细看，它左爪上那道伤，是我留下的。", "它还记得这道剑气。剑主，留心。"),
			list("上回只来得及还它一剑。这笔账，我可一直记着。", "上回吃过的亏，这回可记住了？"),
			list("……我还是有点怕。」停了一会儿，她又开口。「不过，这回我不送你走了。握紧我。", "别攥得这么紧。我在呢。"),
		),
		"retreat" = list(
			list("好生休整。它的行踪，我记得。", "宗里只剩这一条命，犯不着拿去换它一身伤。"),
			list("走就走。留着命，下次再来讨这笔账。", "回去再想哪一招慢了。眼下，先看脚下的路。"),
			list("别回头。你若实在不甘心，就攥紧我些。", "别说对不住。我跟你出来，自然也跟你回去。"),
		),
		"victory" = list(
			list("青云宗历代师长在上。此仇，今日报了。", "剑主，收剑吧。它起不来了。"),
			list("师父，阿禾……你们听见了么？", "让我再响一声。山门离得远，我怕他们听不见。"),
			list("往后你再梦见那一夜，记得把今日也梦进去。", "你还在。我知道它死了……我想先看看你。"),
		),
	)
	var/list/tones = lines[event]
	if(!tones)
		return FALSE
	var/tone = affinity < 30 ? 1 : (affinity < 70 ? 2 : 3)
	COOLDOWN_START(src, whisper_cooldown, 60 SECONDS)
	var/line = event == "encounter" ? tones[tone][met_calamity ? 2 : 1] : pick(tones[tone])
	to_chat(master.current, span_notice("<b>青云</b>「[line]」"))
	return TRUE
