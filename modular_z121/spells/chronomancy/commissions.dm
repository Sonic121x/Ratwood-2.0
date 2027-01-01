#include "commission_enemies.dm"
#include "commission_combat.dm"
#include "commission_daily.dm"
#include "commission_zizo.dm"

#define CHRONO_COMMISSION_INTERVAL (12 MINUTES)

// 账号级封存与日常报价都按 ckey 保存，换身体或重登不会重新抽取。
GLOBAL_LIST_EMPTY(chrono_commission_records)

/proc/chrono_wait(deadline)
	var/seconds = CEILING(max(0, deadline - world.time) / 10, 1)
	return "[round(seconds / 60)]分[seconds % 60]秒"

/datum/chrono_commission_record
	var/ckey
	var/list/offers = list()
	var/revision = 0
	var/refresh_at = 0
	var/wait_until = 0
	var/active_id
	var/active_complete = FALSE
	var/list/archives = list()

/datum/chrono_contract
	var/id
	var/title
	var/rank
	var/enemy
	var/list/extra_enemies = list()
	var/repeatable = FALSE
	var/knight_contract = FALSE
	var/brief
	var/ending
	var/list/gems

/datum/chrono_contract/proc/enemy_types()
	var/list/types = list()
	if(enemy)
		types += enemy
	for(var/extra in extra_enemies)
		types += extra
	return types

/datum/chrono_contract/proc/accepts_enemy(mob/M)
	if(!M)
		return FALSE
	var/list/types = enemy_types()
	return M.type in types

/datum/chrono_contract/bridge
	id = "bridge"
	title = "不曾死去之人"
	rank = "困难"
	enemy = /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/bridge
	brief = "桥头那位老兵，昨日又来领饷了。军需官认得他的脸，埋他的时候，正是军需官替他合的眼。每逢暮钟响起，他就要把桥上的人再杀一遍。征召者，请替他换岗。留心他身后那些不肯消失的脚印。"
	ending = "你从他的掌心取出一枚木哨。桥那头终于传来两声短哨。他把断矛靠在桥栏上，慢慢坐了下来。"
	gems = list(/obj/item/roguegem/blue, /obj/item/roguegem/violet)

/datum/chrono_contract/stag
	id = "stag"
	title = "遗失的明日"
	rank = "困难"
	enemy = /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/stag
	brief = "一户人家捎来七封一模一样的信，问明日是不是女儿出嫁的日子。婚宴已经摆过七回了。每到清晨，那头白鹿就从窗下走过，角上又多了一条红绸。它吞下了人们对明日的记忆，连影子也只会重演昨日。"
	ending = "红绸一条条落在泥里。信纸背后多出一行陌生的字迹。「娘，明日不必等我回家吃饭了。」"
	gems = list(/obj/item/roguegem/violet, /obj/item/roguegem/violet, /obj/item/roguegem/green)

/datum/chrono_contract/scribe
	id = "scribe"
	title = "未经许可的旅人"
	rank = "困难"
	enemy = /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/scribe
	brief = "这位抄经士想见一见写下第一卷经书的人。他已经走过三座修院，每座都少了一个抄经士。那三个人的名字、笔迹和他一模一样。别让他再倒着念完下一页了。"
	ending = "在最古老的那页羊皮纸上，你看见他自己的笔迹。「后来者，若你也想知道我是谁，请把这一页传下去。」"
	gems = list(/obj/item/roguegem/blue, /obj/item/roguegem/violet, /obj/item/roguegem/green)

/datum/chrono_contract/captain
	id = "captain"
	title = "时间走私者"
	rank = "困难"
	enemy = /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/captain
	brief = "港口查获一批印着明年税印的粮袋。仓库里少掉的粮食一粒不少，全装在那些袋子里。船长收了两次钱，打算等明年再把粮食运回来。避开绷紧的铜链，趁他收缆时砸烂货箱。"
	ending = "账簿上最后一笔买卖是船长自己的棺材。已付讫。交货日期正是今日。"
	gems = list(/obj/item/roguegem/ruby, /obj/item/roguegem/violet, /obj/item/roguegem/green)

/datum/chrono_contract/mirror
	id = "mirror"
	title = "另一个你"
	rank = "极难"
	enemy = /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/mirror
	brief = "卷轴多了一份回执。上面有你的签名，下面却写着「我拒绝」。监察院只附了一句批注。「我们寄出的两封信，本该只有一封能收到回音。」如今对方学着你的动作，正沿两封信之间的裂缝挤进你的世界。"
	ending = "两封回执渐渐重合。墨水里还留着被火燎过的痕迹。监察院没有寄来嘉奖，只有一句潦草的问候。「你还记得，自己为什么签字吗？」"
	gems = list(/obj/item/roguegem/diamond, /obj/item/roguegem/violet, /obj/item/roguegem/green, /obj/item/roguegem/green)

/datum/chrono_contract/lost_guard
	id = "lost_guard"
	title = "未尽之役"
	rank = "普通"
	repeatable = TRUE
	enemy = /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/lost_guard
	brief = "城防簿上，这名守卫的换岗记录永远停在了昨夜。每逢更鼓，他仍从旧哨位走来，把每一个过路人当作迟到的接防者。那一刀落下之后，还会沿着原路再斩一次——先避开第一线，再离开原地。"
	ending = "你把他的名字补在换岗簿的最后一页。游魂看了很久，终于把刀收回鞘中，朝空无一人的哨位行了一礼。"
	gems = list(/obj/item/roguegem/blue)

/datum/chrono_contract/rift_hound
	id = "rift_hound"
	title = "追逐昨日"
	rank = "普通"
	repeatable = TRUE
	enemy = /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/rift_hound
	brief = "裂隙猎犬循着昨日的余味在荒野上奔走。它总先盯住你刚才站过的地方，再朝那里扑咬；别让旧脚步替你挨下这一口。"
	ending = "猎犬在旧脚印前停下，低头嗅了嗅，像是终于追上了什么。晨风吹散裂隙，地上只剩一串不再延伸的爪印。"
	gems = list(/obj/item/roguegem/violet)

/datum/chrono_contract/crystal_golem
	id = "crystal_golem"
	title = "不应存在的矿脉"
	rank = "普通"
	repeatable = TRUE
	enemy = /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/crystal_golem
	brief = "矿图上从未有过这条矿脉，可附近的岩层正一圈圈隆起。结晶傀儡走得很慢，却会把整片地面震成晶屑；听见它抬臂的声响，就赶紧离开身前那片龟裂。"
	ending = "傀儡跪倒在矿脉中央，胸口的晶体一点点暗下去。你俯身拾起一枚脱离母脉的翠晶，身后的岩层重新合拢，仿佛这条矿脉从未被人写进地图。"
	gems = list(/obj/item/roguegem/green)

/datum/chrono_contract/loop_mage
	id = "loop_mage"
	title = "同一句咒语"
	rank = "普通"
	repeatable = TRUE
	enemy = /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/loop_mage
	brief = "循环术士站在废墟里，一遍遍念着同一句咒语。他会先锁住你此刻的落脚处，再让那片区域接连落下两次回响；听过第一声，就别再回到旧地点。"
	ending = "最后一声回响散尽，术士张了张嘴，却第一次没有念出下一句。他低头看着自己的手，像是不明白这句咒语为何终于走到了尽头。"
	gems = list(/obj/item/roguegem/violet, /obj/item/roguegem/yellow)

/datum/chrono_contract/watch_saber
	id = "watch_saber"
	title = "过期的命令"
	rank = "普通"
	repeatable = TRUE
	enemy = /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/watch_saber
	extra_enemies = list(/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/watch_bow)
	brief = "监察院的车队早已撤走，两名失序的监察兵却仍守着一纸过期的命令。失序监察兵会横剑扫开近身之人，失序弓手则在远处放箭。两人必须一并伏诛，先后不拘；留意剑扫的弧线与箭路。"
	ending = "命令文书在火光中蜷成灰。监察兵与弓手并肩站立了片刻，随后一同卸下早已不该佩戴的徽记。风把灰烬吹向圣域的方向。"
	gems = list(/obj/item/roguegem/blue, /obj/item/roguegem/yellow)

/datum/chrono_contract/time_eater
	id = "time_eater"
	title = "被吞去的时辰"
	rank = "普通"
	repeatable = TRUE
	enemy = /mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/time_eater
	brief = "那里的钟点、潮汐与脚步声都被吞进了同一圈涟漪。时流吞噬者会展开一道环形攻击：外圈尽是翻涌的时流，内里三尺方圆却安然无恙。看清光纹，留在内圈或退出外环。"
	ending = "涟漪停止旋转，被吞去的钟声、潮声与脚步重新落回原处。你听见远处更夫敲响了迟来的那一下梆子，仿佛这几个时辰终于归还给了世界。"
	gems = list(/obj/item/roguegem/green, /obj/item/roguegem/yellow)

/datum/chrono_contract/proc/payment()
	var/list/names = list()
	for(var/obj/item/roguegem/G as anything in gems)
		names += initial(G.name)
	return jointext(names, "、")

/datum/component/chronomancy
	var/datum/chrono_contract/assignment
	var/side_complete = FALSE
	var/static/list/story_ids = list("bridge", "stag", "scribe", "captain", "mirror")
	var/static/list/daily_ids = list("lost_guard", "rift_hound", "crystal_golem", "loop_mage", "watch_saber", "time_eater")
	var/static/list/contracts = list(
		"bridge" = new /datum/chrono_contract/bridge,
		"stag" = new /datum/chrono_contract/stag,
		"scribe" = new /datum/chrono_contract/scribe,
		"captain" = new /datum/chrono_contract/captain,
		"mirror" = new /datum/chrono_contract/mirror,
		"lost_guard" = new /datum/chrono_contract/lost_guard,
		"rift_hound" = new /datum/chrono_contract/rift_hound,
		"crystal_golem" = new /datum/chrono_contract/crystal_golem,
		"loop_mage" = new /datum/chrono_contract/loop_mage,
		"watch_saber" = new /datum/chrono_contract/watch_saber,
		"time_eater" = new /datum/chrono_contract/time_eater,
		"zizo" = new /datum/chrono_contract/zizo
	)

/datum/component/chronomancy/proc/commission_available()
	return !hunt_disabled && hunt_stage >= 1

/datum/component/chronomancy/proc/zizo_commission_available()
	return !hunt_disabled && hunt_stage >= 2

/datum/component/chronomancy/proc/side_status()
	return "监察 · [assignment.title] · [side_complete ? "请展开卷轴结案" : side_case.hunt_bearing()]"

/datum/component/chronomancy/proc/archive_unlocked(id)
	if(hunt_disabled || !hunt_stage)
		return FALSE
	if(id == "mirror")
		return hunt_stage >= 3
	if(id == "captain")
		return hunt_stage >= 2
	return TRUE

/datum/component/chronomancy/proc/commission_record(mob/living/H)
	if(!H || !H.ckey)
		return null
	var/datum/chrono_commission_record/R = GLOB.chrono_commission_records[H.ckey]
	if(!R)
		R = new()
		R.ckey = H.ckey
		GLOB.chrono_commission_records[H.ckey] = R
	return R

/datum/component/chronomancy/proc/roll_commission_offers(datum/chrono_commission_record/R)
	if(!R)
		return
	var/list/offers = list()
	var/list/daily_pool = daily_ids.Copy()
	var/list/story_pool = list()
	for(var/id in story_ids)
		if(archive_unlocked(id) && !R.archives?[id])
			story_pool += id
	if(length(story_pool))
		offers += pick(story_pool)
	// 三选一保持不变：有剧情留一位，其余从普通池补足；第二章结案后每批25%由齐佐委托替换一份普通委托。
	var/regular_slots = 3 - length(offers)
	if(zizo_commission_available() && prob(25))
		offers += "zizo"
		regular_slots--
	while(regular_slots > 0 && length(daily_pool))
		offers += pick_n_take(daily_pool)
		regular_slots--
	if(length(offers) < 3 && length(daily_pool))
		offers += pick_n_take(daily_pool)
	R.offers = shuffle(offers)
	R.revision++
	R.refresh_at = max(world.time, R.wait_until) + CHRONO_COMMISSION_INTERVAL

/datum/component/chronomancy/proc/restore_commission_assignment(datum/chrono_commission_record/R)
	var/mob/living/H = parent
	if(!R || !H || !H.ckey || !commission_available())
		return
	if(R.active_id)
		var/datum/chrono_contract/job = contracts[R.active_id]
		if(!job || (job.knight_contract && !zizo_commission_available()) || (!job.repeatable && (!archive_unlocked(R.active_id) || R.archives?[R.active_id])))
			R.active_id = null
			R.active_complete = FALSE
			R.revision++
			if(assignment)
				side_case?.release_hunt()
				assignment = null
				side_complete = FALSE
			return
		if(assignment != job)
			if(assignment)
				side_case?.release_hunt()
			assignment = job
		side_complete = R.active_complete
		return
	if(assignment)
		side_case?.release_hunt()
		assignment = null
		side_complete = FALSE

/datum/component/chronomancy/proc/ensure_commission_record(mob/living/H)
	var/datum/chrono_commission_record/R = commission_record(H)
	if(!R || !commission_available())
		return R
	restore_commission_assignment(R)
	if(R.active_id)
		return R
	if(!length(R.offers) || !isnum(R.refresh_at) || world.time >= R.refresh_at)
		roll_commission_offers(R)
	return R

/datum/component/chronomancy/proc/contract_target(datum/chrono_contract/job, id)
	var/list/names = list()
	for(var/mobtype in job.enemy_types())
		if(ispath(mobtype, /mob/living/simple_animal/hostile/rogue/chrono_interferer))
			var/mob/living/simple_animal/hostile/rogue/chrono_interferer/M = mobtype
			names += initial(M.name)
		else if(ispath(mobtype, /mob/living/carbon/human/species/human/northern/deranged_knight/zizo))
			var/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/K = mobtype
			names += initial(K.name)
		else
			var/mob/living/M = mobtype
			names += initial(M.name)
	var/target = jointext(names, " + ")
	if(id == "mirror")
		target += " · [!mage ? "弓剑" : (material_path ? "物质" : "引力")]"
	return target

/datum/component/chronomancy/proc/contract_entry(datum/chrono_contract/job, id, closed = FALSE, active = FALSE, show_ending = FALSE)
	return list(
		"closed" = closed,
		"id" = id,
		"title" = job.title,
		"target" = contract_target(job, id),
		"rank" = job.rank,
		"brief" = job.brief,
		"reward" = job.payment(),
		"ending" = (closed || show_ending) ? job.ending : "",
		"repeatable" = job.repeatable,
		"kind" = job.repeatable ? "daily" : "story",
		"active" = active
	)

/datum/component/chronomancy/proc/contract_data()
	var/mob/living/H = parent
	var/datum/chrono_commission_record/R = ensure_commission_record(H)
	var/list/entries = list()
	var/list/archive = list()
	var/active_flag = FALSE
	var/wait_text = ""
	var/refresh_text = ""
	if(R && commission_available())
		if(R.active_id && assignment && assignment.id == R.active_id)
			entries += list(contract_entry(assignment, R.active_id, R.archives?[R.active_id], TRUE, side_complete))
			active_flag = TRUE
		else if(!R.active_id)
			for(var/id in R.offers)
				var/datum/chrono_contract/job = contracts[id]
				if(!job)
					continue
				entries += list(contract_entry(job, id, R.archives?[id]))
		for(var/id in story_ids)
			if(!R.archives?[id])
				continue
			var/datum/chrono_contract/story = contracts[id]
			if(story)
				archive += list(contract_entry(story, id, TRUE, FALSE, TRUE))
		if(world.time < R.wait_until)
			wait_text = chrono_wait(R.wait_until)
		if(!active_flag && R.refresh_at > world.time)
			refresh_text = chrono_wait(R.refresh_at)
	var/mob/living/side_foe = side_case.hunt_target()
	return list(
		"entries" = entries,
		"archive" = archive,
		"revision" = R ? R.revision : 0,
		"active" = active_flag,
		"wait" = wait_text,
		"refresh" = refresh_text,
		"open" = commission_available(),
		"bearing" = side_case.hunt_center ? side_case.hunt_bearing() : "",
		"near" = !!side_case.hunt_can_summon(parent),
		"fighting" = !!side_foe,
		"revealing" = istype(side_foe?.loc, /obj/effect/quest_spawn)
	)

/datum/component/chronomancy/proc/contract_action(action, list/params)
	var/mob/living/carbon/human/H = parent
	if(!params || !commission_available() || !H.ckey)
		return FALSE
	if(isnull(params["revision"]))
		return FALSE
	var/requested_revision = text2num("[params["revision"]]")
	if(isnull(requested_revision))
		return FALSE
	// 过期委托会在这里先换批并递增 revision，旧界面的请求随即被拒绝。
	var/datum/chrono_commission_record/R = ensure_commission_record(H)
	if(!R || requested_revision != R.revision)
		return FALSE
	var/id = params["id"]
	if(!istext(id) || !(id in contracts))
		return FALSE
	var/datum/chrono_contract/job = contracts[id]
	if(action == "accept")
		if(assignment || R.active_id)
			return FALSE
		if(!(id in R.offers))
			return FALSE
		if(R.wait_until > world.time)
			return FALSE
		if(job.repeatable)
			if(!commission_available())
				return FALSE
			if(job.knight_contract && !zizo_commission_available())
				return FALSE
		else if(!archive_unlocked(id) || R.archives?[id])
			return FALSE
		assignment = job
		side_complete = FALSE
		R.active_id = id
		R.active_complete = FALSE
		R.revision++
		side_case.hunt_select()
		return TRUE
	if(!assignment || R.active_id != id || contracts[id] != assignment)
		return FALSE
	if(action == "settle")
		if(!side_complete || !R.active_complete)
			return FALSE
		var/already_paid = !!R.archives?[id]
		if(!assignment.repeatable)
			if(!R.archives)
				R.archives = list()
			R.archives[id] = TRUE
		var/datum/chrono_contract/paid = assignment
		assignment = null
		side_complete = FALSE
		R.active_id = null
		R.active_complete = FALSE
		R.wait_until = world.time + CHRONO_COMMISSION_INTERVAL
		roll_commission_offers(R)
		if(already_paid)
			return TRUE
		for(var/path in paid.gems)
			var/obj/item/roguegem/G = new path(get_turf(H))
			H.put_in_hands(G)
		to_chat(H, span_notice("「[paid.title]」的封蜡碎开，露出[paid.payment()]。拿不下的宝石落在了脚边。下一批监察委托已送达，[chrono_wait(R.wait_until)]后可再次接取。"))
		H.playsound_local(H, 'sound/magic/chime.ogg', 45, TRUE)
		return TRUE
	if(side_complete || side_case.hunt_target())
		return FALSE
	switch(action)
		if("abandon")
			side_case.release_hunt()
			assignment = null
			side_complete = FALSE
			R.active_id = null
			R.active_complete = FALSE
			// 放弃不换批，只把同一批的刷新时间重新留给玩家，堵住放弃刷单。
			R.refresh_at = max(world.time, R.wait_until) + CHRONO_COMMISSION_INTERVAL
			R.revision++
			return TRUE
		if("side_locate")
			return side_case.hunt_select()
	return FALSE

/datum/component/chronomancy/proc/finish_assignment(mob/living/M)
	if(!assignment || side_complete || hunt_disabled || !M || QDELETED(M))
		return
	if(!assignment.accepts_enemy(M))
		return
	if(istype(M, /mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission))
		if(M != side_case.knight)
			return
		finish_knight_assignment(M)
		return
	var/mob/living/simple_animal/hostile/rogue/chrono_interferer/T = M
	if(!(T == side_case.hunt_foe || (T in side_case.hunt_group)))
		return
	side_case.hunt_killed++
	var/mob/living/simple_animal/hostile/rogue/chrono_interferer/next_foe
	var/missing = FALSE
	var/dead_pending = 0
	for(var/mob/living/simple_animal/hostile/rogue/chrono_interferer/F in side_case.hunt_group)
		if(F == T)
			continue
		if(QDELETED(F))
			missing = TRUE
			continue
		if(F.stat == DEAD)
			dead_pending++
			continue
		if(!next_foe)
			next_foe = F
	side_case.hunt_group -= T
	if(missing || (side_case.hunt_expected && !next_foe && side_case.hunt_killed + dead_pending < side_case.hunt_expected))
		T.hunt_owner = null
		side_case.reset_hunt_encounter()
		to_chat(parent, span_warning("一名目标失去踪迹，「[assignment.title]」整组遭遇已重置。回到地标可再次引它现身。"))
		return
	if(next_foe)
		if(side_case.hunt_foe == T)
			side_case.hunt_foe = next_foe
		T.hunt_owner = null
		to_chat(parent, span_notice("目标倒下一人，但「[assignment.title]」尚未结案。剩余的敌人仍在迎战。"))
		return
	side_case.hunt_foe = null
	T.hunt_owner = null
	var/mob/living/H = parent
	var/list/participants = side_case.hunt_participants
	var/contributed = (H in T.contributors) || (participants && (H in participants))
	if(!contributed || H.stat == DEAD || !H.client || !side_case.hunt_inside(H))
		to_chat(H, span_warning("监察院未能见证你的战斗。请亲自参战，存活至目标伏诛，并留在地标同层[CHRONO_HUNT_RADIUS]格内。可在原地重试。"))
		side_case.reset_hunt_encounter()
		return
	side_complete = TRUE
	var/datum/chrono_commission_record/R = commission_record(H)
	if(R)
		R.active_id = assignment.id
		R.active_complete = TRUE
	side_case.release_hunt()
	to_chat(H, span_notice("「[assignment.title]」的回执已至，请展开卷轴，查阅监察院的结语与酬劳。"))

/datum/component/chronomancy/proc/finish_knight_assignment(mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/K)
	if(!assignment || side_complete || hunt_disabled || !K || QDELETED(K))
		return
	if(side_case.knight != K)
		return
	side_case.knight = null
	K.hunt_owner = null
	side_case.hunt_group -= K
	var/mob/living/H = parent
	var/list/participants = side_case.hunt_participants
	var/contributed = (H in K.contributors) || (participants && (H in participants))
	if(!contributed || H.stat == DEAD || !H.client || !side_case.hunt_inside(H))
		to_chat(H, span_warning("监察院未能见证你的战斗。请亲自或由残影猎犬参战，存活至目标伏诛，并留在地标同层[CHRONO_HUNT_RADIUS]格内。可在原地重试。"))
		side_case.reset_hunt_encounter()
		return
	side_complete = TRUE
	var/datum/chrono_commission_record/R = commission_record(H)
	if(R)
		R.active_id = assignment.id
		R.active_complete = TRUE
	side_case.release_hunt()
	to_chat(H, span_notice("「[assignment.title]」的回执已至，请展开卷轴，查阅监察院的结语与酬劳。"))
