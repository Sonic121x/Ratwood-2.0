// 键是可实际装入的物品类型。每颗宝石同时给出枪膛的基础参数和枪口的增量。
/proc/z121_alpha_crystal(obj/item/gem)
	var/static/list/crystals = list(
		/obj/item/roguegem/amethyst = list(
			"sprite" = "amethyst", "color" = "#ca99ff", "beam" = "原型光束", "damage" = 25, "delay" = 2 SECONDS, "cost" = 5,
			"lens" = "节流", "muzzle_light" = "#D6A1D6", "cost_delta" = -1, "delay_delta" = 0.3 SECONDS),
		/obj/item/roguegem/green = list(
			"sprite" = "emerald", "color" = "#70edad", "beam" = "疲乏光束", "damage" = 15, "delay" = 2.2 SECONDS, "cost" = 6, "fatigue" = 12,
			"lens" = "轻载", "muzzle_light" = "#10E02D", "delay_delta" = -0.4 SECONDS, "damage_delta" = -4),
		/obj/item/roguegem/blue = list(
			"sprite" = "quartz", "color" = "#e2f9ff", "beam" = "远射光束", "damage" = 20, "delay" = 2.2 SECONDS, "cost" = 5, "extra_reach" = 4,
			"lens" = "准直", "muzzle_light" = "#4D9FAF", "reach_delta" = 3, "delay_delta" = 0.3 SECONDS),
		/obj/item/roguegem/yellow = list(
			"sprite" = "topaz", "color" = "#ffd460", "beam" = "脉冲光束", "damage" = 14, "delay" = 1.1 SECONDS, "cost" = 4,
			"lens" = "加速", "muzzle_light" = "#E0B910", "flight_factor" = 0.75, "reach_delta" = -2),
		/obj/item/roguegem/violet = list(
			"sprite" = "sapphire", "color" = "#71b3ff", "beam" = "霜缚光束", "damage" = 16, "delay" = 2.8 SECONDS, "cost" = 7, "frost_duration" = 3 SECONDS,
			"lens" = "束流压缩", "muzzle_light" = "#1029E0", "pen_delta" = 1, "damage_delta" = -3),
		/obj/item/roguegem/ruby = list(
			"sprite" = "ruby", "color" = "#ff755e", "beam" = "灼燃光束", "damage" = 25, "delay" = 3 SECONDS, "cost" = 7, "scorch_stacks" = 1,
			"lens" = "增幅", "muzzle_light" = "#FCA18D", "damage_delta" = 5, "cost_delta" = 2),
		/obj/item/roguegem/diamond = list(
			"sprite" = "diamond", "color" = "#acfff4", "beam" = "透甲光束", "damage" = 22, "delay" = 2.8 SECONDS, "cost" = 8, "penetration" = PEN_HEAVY,
			"lens" = "聚焦", "muzzle_light" = "#C7C7A7", "damage_delta" = 4, "reach_delta" = -2),
		/obj/item/riddleofsteel = list(
			"sprite" = "riddle", "color" = "#ed93ab", "beam" = "重压光束", "damage" = 38, "delay" = 3.6 SECONDS, "cost" = 10,
			"lens" = "追踪", "muzzle_light" = "#D6E085", "flight_factor" = 2, "turn_limit" = 35, "muzzle_frames" = 5),
	)
	return gem && !QDELETED(gem) ? crystals[gem.type] : null

// 一次计算既是面板的预览，也是在途光束的快照，不持有任何宝石实物。
/datum/z121_alpha_shot
	var/list/core
	var/damage
	var/interval
	var/cost
	var/reach
	var/penetration
	var/flight_factor
	var/turn_limit
	var/damage_label = "钝击"
	var/wound_class = BCLASS_BLUNT
	var/armor_flag = "blunt"
	var/damage_type = BRUTE
	var/datum/weakref/shooter
	var/experience_awarded = FALSE
	var/datum/z121_alpha_impact/impact

/datum/z121_alpha_shot/New(obj/item/chamber_gem, obj/item/muzzle_gem)
	core = z121_alpha_crystal(chamber_gem)
	if(!core)
		return
	var/list/lens = z121_alpha_crystal(muzzle_gem)
	damage = core["damage"] + lens?["damage_delta"]
	interval = core["delay"] + lens?["delay_delta"]
	cost = core["cost"] + lens?["cost_delta"]
	reach = 12 + core["extra_reach"] + lens?["reach_delta"]
	penetration = (core["penetration"] || PEN_LIGHT) + lens?["pen_delta"]
	flight_factor = lens?["flight_factor"] || 1
	turn_limit = lens?["turn_limit"]
	if(core["scorch_stacks"])
		damage_type = BURN
		damage_label = "火焰"
		wound_class = BCLASS_BURN
		armor_flag = "fire"
	else if(chamber_gem.type == /obj/item/roguegem/diamond)
		damage_label = "穿刺"
		wound_class = BCLASS_PIERCE
		armor_flag = "piercing"

/datum/z121_alpha_shot/proc/effect_text()
	if(core["scorch_stacks"])
		return "增加 [core["scorch_stacks"]] 层灼烧，与火焰术共用。第 4 层焦化，造成 60 点火焰伤害并清层"
	if(core["fatigue"])
		return "消耗 [core["fatigue"]] 点体力"
	if(core["frost_duration"])
		return "霜缚 [core["frost_duration"] / (1 SECONDS)] 秒，与魔弓共用，保留较晚到期时间"
	return "无"

/datum/z121_alpha_shot/proc/mindless_damage()
	return damage * 2

/datum/z121_alpha_shot/proc/readouts()
	if(!core)
		return list("光束" = "枪膛为空，无法开火")
	return list(
		"光束" = core["beam"], "有心智目标" = "[damage] [damage_label]", "无心智目标" = "[mindless_damage()] [damage_label]",
		"射击间隔" = "[interval / 10] 秒", "每发能耗" = "[cost]%",
		"射程" = "[reach] 格", "穿甲等级" = "[penetration]",
		"飞行速度" = "[round(100 / flight_factor, 0.1)]%", "弹道" = turn_limit ? "追踪（[turn_limit]°）" : "直射",
		"命中附效" = effect_text(),
	)
