// 日常监察委托的普通强度敌人。沿用 agent 的预警、结算、清理与参与框架。
/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/lost_guard
	name = "遗时游魂"
	desc = "旧哨位上的守卫始终没能等来接防的人。锈蚀的刀锋仍记得最后一班岗，斩过之后还会沿着原地再落一次。"
	death_line = "遗时游魂的锈刀垂落在地，他朝空无一人的哨位最后看了一眼，身影随更鼓一起散去。"
	icon = 'modular_z121/spells/chronomancy/icons/commissions/patrol.dmi'
	icon_state = "lost_guard"
	icon_living = "lost_guard"
	maxHealth = 650
	health = 650
	melee_damage_lower = 14
	melee_damage_upper = 19
	armor_penetration = 0
	d_type = "slash"
	attack_cooldown = 18
	move_cooldown = 5
	cast_gap = 38
	arrival_line = "换岗的人还没来……你怎么敢站在哨位上？"

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/lost_guard/choose_skill(turf/T, distance)
	if(distance <= 0 || distance > 3 || !hunt_cd_ready("未尽之斩"))
		return
	var/list/line = ray(src, T, 3)
	if(!length(line))
		return
	replay = line.Copy()
	begin("未尽之斩", T, line, 12, 9, 26, "slash", 1, "weapon")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/lost_guard/after_strike(title, turf/center, turf/origin, list/impacts)
	if(title != "未尽之斩" || !length(replay) || !hunt_owner || stat == DEAD)
		return
	speak_line("那一刀还没走完……")
	// 第一斩落空也会在原处重演；复演沿用起手时锁定的直线。
	begin("旧时重演", center, replay, 12, 0, 20, "slash", 0, "weapon")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/rift_hound
	name = "裂隙猎犬"
	desc = "在裂隙间追逐昨日气味的猎犬。它会先记住你刚才落脚的位置，再朝那片旧坐标短距扑咬。"
	death_line = "裂隙猎犬在旧脚印前停住，低头嗅了嗅，像是终于追上了什么；晨风吹散了它身后的裂隙。"
	icon = 'modular_z121/spells/chronomancy/icons/commissions/patrol.dmi'
	icon_state = "rift_hound"
	icon_living = "rift_hound"
	maxHealth = 560
	health = 560
	melee_damage_lower = 12
	melee_damage_upper = 17
	armor_penetration = 0
	d_type = "stab"
	base_intents = list(/datum/intent/simple/bite/chrono_hound)
	attack_cooldown = 14
	move_cooldown = 3
	cast_gap = 36
	arrival_line = "嗅到了……你的昨天，还留在这片地上。"

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/rift_hound/choose_skill(turf/T, distance)
	if(distance <= 0 || distance > 4 || !hunt_cd_ready("旧迹短扑") || !time_clear(src, T, 4))
		return
	var/list/zone = area_tiles(T)
	if(!length(zone))
		return
	begin("旧迹短扑", T, zone, 11, 7, 22, "piercing", 0, "ground")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/rift_hound/after_strike(title, turf/center, turf/origin, list/impacts)
	if(title != "旧迹短扑" || !center || QDELETED(src) || stat == DEAD || !hunt_owner || center.z != z || center == loc)
		return
	if(center.is_blocked_turf(exclude_mobs=TRUE) || !hunt_owner.hunt_inside(center))
		return
	for(var/mob/living/L in center)
		if(L.stat != DEAD)
			return
	if(time_clear(src, center, 4))
		forceMove(center)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/crystal_golem
	name = "结晶傀儡"
	desc = "由不应存在的矿脉凝成的庞大傀儡。它步履迟缓，却会用一次近身震地掀开整片地面。"
	death_line = "结晶傀儡缓缓跪倒，胸口的晶体一点点暗下去，身后的矿脉重新合拢，仿佛从未被写进地图。"
	icon = 'modular_z121/spells/chronomancy/icons/commissions/giants.dmi'
	icon_state = "crystal_golem"
	icon_living = "crystal_golem"
	pixel_x = -16
	base_pixel_x = -16
	maxHealth = 900
	health = 900
	melee_damage_lower = 18
	melee_damage_upper = 25
	armor_penetration = 1
	d_type = "blunt"
	base_intents = list(/datum/intent/simple/axe/chrono_staff)
	attack_cooldown = 20
	move_cooldown = 6
	cast_gap = 40
	arrival_note = "矿脉在结晶傀儡胸口缓缓搏动，每一下都像大地在翻身。"

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/crystal_golem/choose_skill(turf/T, distance)
	if(distance > 2 || !hunt_cd_ready("晶脉震地"))
		return
	var/turf/self = get_turf(src)
	if(!self)
		return
	var/list/tiles = area_tiles(self, 2)
	if(!(T in tiles))
		return
	begin("晶脉震地", T, tiles, 13, 9, 26, "blunt", 0, "ground")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/loop_mage
	name = "循环术士"
	desc = "他一遍遍念着同一句咒语，两次都只对着你起手时留下的旧地点落声。"
	death_line = "最后一声回响散尽，循环术士张了张嘴，第一次没有念出下一句，身影随咒文一同淡去。"
	icon = 'modular_z121/spells/chronomancy/icons/commissions/patrol.dmi'
	icon_state = "loop_mage"
	icon_living = "loop_mage"
	maxHealth = 680
	health = 680
	melee_damage_lower = 11
	melee_damage_upper = 16
	armor_penetration = 0
	d_type = "blunt"
	base_intents = list(/datum/intent/simple/axe/chrono_staff)
	attack_cooldown = 18
	move_cooldown = 5
	cast_gap = 40
	arrival_line = "同一句咒语，念第二遍时，连自己都会忘了是谁在开口。"

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/loop_mage/choose_skill(turf/T, distance)
	if(distance <= 0 || distance > 6 || !hunt_cd_ready("同句复诵"))
		return
	var/list/tiles = area_tiles(T)
	if(!length(tiles))
		return
	replay = tiles.Copy()
	begin("同句复诵", T, tiles, 12, 9, 20, "blunt", 0, "ground")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/loop_mage/after_strike(title, turf/center, turf/origin, list/impacts)
	if(title != "同句复诵" || !length(replay) || !hunt_owner || stat == DEAD)
		return
	speak_line("听，又是那一句。")
	begin("旧声重临", center, replay, 12, 0, 20, "blunt", 0, "ground")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/watch_saber
	name = "失序监察兵"
	desc = "仍守着一纸过期命令的监察兵。他的剑扫会先在地面划出扇面，再横斩近身之人。"
	death_line = "失序监察兵横在身前的剑锋缓缓垂下，过期命令的墨迹在火光中蜷成灰，他卸下徽记站定在风里。"
	icon = 'modular_z121/spells/chronomancy/icons/commissions/patrol.dmi'
	icon_state = "watch_saber"
	icon_living = "watch_saber"
	maxHealth = 500
	health = 500
	melee_damage_lower = 13
	melee_damage_upper = 18
	armor_penetration = 1
	d_type = "slash"
	attack_cooldown = 17
	move_cooldown = 4
	cast_gap = 36
	arrival_line = "命令还没撤销。越过这条线的人，一律拿下。"

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/watch_saber/choose_skill(turf/T, distance)
	if(distance > 1 || !hunt_cd_ready("乱序剑扫"))
		return
	var/list/tiles = sweep(T, 1)
	if(!length(tiles))
		return
	begin("乱序剑扫", T, tiles, 12, 8, 24, "slash", 1, "weapon")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/watch_bow
	name = "失序弓手"
	desc = "与监察兵一同留下的弓手。箭路会在放箭前亮起，提醒你离开那条直线。"
	death_line = "失序弓手松开弓弦，那支迟迟未发的箭落回尘土；他与身旁的监察兵一同摘下早已不该佩戴的徽记。"
	icon = 'modular_z121/spells/chronomancy/icons/commissions/patrol.dmi'
	icon_state = "watch_bow"
	icon_living = "watch_bow"
	maxHealth = 400
	health = 400
	melee_damage_lower = 8
	melee_damage_upper = 12
	armor_penetration = 0
	d_type = "piercing"
	base_intents = list(/datum/intent/simple/axe/chrono_thrust)
	attack_cooldown = 18
	move_cooldown = 4
	cast_gap = 36
	arrival_line = "别动。上一道命令说，站在这里的人都要留下。"

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/watch_bow/choose_skill(turf/T, distance)
	if(distance <= 0 || distance > 6 || !hunt_cd_ready("失序箭"))
		return
	var/list/line = ray(src, T, 6)
	if(!length(line))
		return
	begin("失序箭", T, line, 13, 7, 20, "piercing", 0, "arrow")

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/time_eater
	name = "时流吞噬者"
	desc = "把钟点与脚步声都吞进涟漪的怪物。它的环形攻击只席卷外圈，内圈三尺反而安然无恙。"
	death_line = "时流吞噬者脚下的涟漪停止旋转，被吞去的钟点、潮汐与脚步声重新落回原处，它的身影也随之散尽。"
	icon = 'modular_z121/spells/chronomancy/icons/commissions/giants.dmi'
	icon_state = "time_eater"
	icon_living = "time_eater"
	pixel_x = -16
	base_pixel_x = -16
	maxHealth = 950
	health = 950
	melee_damage_lower = 18
	melee_damage_upper = 24
	armor_penetration = 1
	d_type = "blunt"
	base_intents = list(/datum/intent/simple/axe/chrono_staff)
	attack_cooldown = 19
	move_cooldown = 5
	cast_gap = 42
	arrival_note = "钟点、潮汐与脚步声全被卷进时流吞噬者脚下的涟漪里。"

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/time_eater/choose_skill(turf/T, distance)
	if(distance < 2 || distance > 4 || !hunt_cd_ready("吞时之环"))
		return
	var/turf/self = get_turf(src)
	if(!self)
		return
	var/list/ring = list()
	for(var/turf/spot in range(4, self))
		var/d = get_dist(self, spot)
		if(d < 2 || d > 4)
			continue
		if(chrono_path_blocked(spot) || !time_clear(self, spot, 4))
			continue
		ring += spot
	if(!length(ring))
		return
	begin("吞时之环", T, ring, 15, 10, 30, "blunt", 0, "ground")
