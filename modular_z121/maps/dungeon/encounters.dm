// 驻守点从 1 编号。奖箱只从本房的两种奖品中抽取一件，补给按清单固定发放。
/obj/structure/closet/crate/chest/gold/z121_guard/expansion
	var/list/prize_pool
	var/list/supplies

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/PopulateContents()
	..()
	if(length(prize_pool))
		var/prize_type = pick(prize_pool)
		new prize_type(src)
	for(var/supply_type in supplies)
		new supply_type(src)

// 亡者军堡
/obj/effect/z121_tomb_controller/encounter/expansion/a1
	guard_roster = list(/mob/living/simple_animal/hostile/rogue/skeleton/guard)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/a1

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/a1
	name = "折旗哨兵的护具箱"
	prize_pool = list(/obj/item/rogueweapon/shield/wood, /obj/item/clothing/gloves/roguetown/chain)

/obj/effect/z121_tomb_controller/encounter/expansion/a2
	guard_roster = list(
		/mob/living/simple_animal/hostile/rogue/skeleton/axe,
		/mob/living/simple_animal/hostile/rogue/skeleton/axe,
		/mob/living/simple_animal/hostile/rogue/skeleton/axe,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/a2

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/a2
	name = "断炊兵营的武器箱"
	prize_pool = list(/obj/item/rogueweapon/spear, /obj/item/rogueweapon/mace)

/obj/effect/z121_tomb_controller/encounter/expansion/a3
	guard_roster = list(
		/mob/living/simple_animal/hostile/rogue/skeleton/spear,
		/mob/living/simple_animal/hostile/rogue/skeleton/spear,
		/mob/living/simple_animal/hostile/rogue/skeleton/bow,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/a3

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/a3
	name = "箭庭守军的行装箱"
	prize_pool = list(/obj/item/clothing/suit/roguetown/armor/gambeson, /obj/item/rogueweapon/shield/wood)
	supplies = list(/obj/item/natural/cloth/bandage)

/obj/effect/z121_tomb_controller/encounter/expansion/a4
	guard_roster = list(
		/mob/living/simple_animal/hostile/rogue/skeleton/axe,
		/mob/living/simple_animal/hostile/rogue/skeleton/bow,
		/mob/living/simple_animal/hostile/rogue/skeleton/bow,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/a4

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/a4
	name = "军需官的密藏"
	prize_pool = list(/obj/item/clothing/gloves/roguetown/chain, /obj/item/rogueweapon/spear/silver)
	supplies = list(/obj/item/reagent_containers/food/snacks/rogue/crackerscooked)

// 沉没神殿
/obj/effect/z121_tomb_controller/encounter/expansion/b1
	guard_roster = list(
		/mob/living/simple_animal/hostile/rogue/deepone,
		/mob/living/simple_animal/hostile/rogue/deepone,
		/mob/living/simple_animal/hostile/rogue/deepone,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/b1

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/b1
	name = "洗礼池的供匣"
	prize_pool = list(/obj/item/clothing/ring/bronze, /obj/item/roguegem/oyster)

/obj/effect/z121_tomb_controller/encounter/expansion/b2
	guard_roster = list(
		/mob/living/simple_animal/hostile/rogue/deepone,
		/mob/living/simple_animal/hostile/rogue/deepone,
		/mob/living/simple_animal/hostile/rogue/deepone/spit,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/b2

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/b2
	name = "长殿的戒匣"
	prize_pool = list(/obj/item/clothing/ring/silver, /obj/item/clothing/ring/porcelain)
	supplies = list(/obj/item/reagent_containers/food/snacks/rogue/crackerscooked)

/obj/effect/z121_tomb_controller/encounter/expansion/b3
	guard_roster = list(
		/mob/living/simple_animal/hostile/rogue/deepone/arm,
		/mob/living/simple_animal/hostile/rogue/deepone/wiz,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/b3

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/b3
	name = "祷室的圣物箱"
	prize_pool = list(/obj/item/clothing/ring/porcelain, /obj/item/reagent_containers/glass/cup/golden/small)
	supplies = list(/obj/item/natural/cloth/bandage)

/obj/effect/z121_tomb_controller/encounter/expansion/b4
	boss_slot = 1
	guard_roster = list(
		/mob/living/simple_animal/hostile/rogue/deepone/wiz/z121_tide,
		/mob/living/simple_animal/hostile/rogue/deepone,
		/mob/living/simple_animal/hostile/rogue/deepone,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/b4

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/b4
	name = "深潮祭司的珍宝匣"
	prize_pool = list(/obj/item/clothing/ring/emerald, /obj/item/clothing/ring/ruby)
	supplies = list(/obj/item/natural/cloth/bandage, /obj/item/reagent_containers/food/snacks/rogue/cheddarwedge)

// 兽人矿寨
/obj/effect/z121_tomb_controller/encounter/expansion/c1
	guard_roster = list(/mob/living/simple_animal/hostile/retaliate/rogue/orc/orc_marauder/spear)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/c1

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/c1
	name = "绞盘房的工具箱"
	prize_pool = list(/obj/item/ingot/steel, /obj/item/rogueweapon/pick)

/obj/effect/z121_tomb_controller/encounter/expansion/c2
	guard_roster = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/orc,
		/mob/living/simple_animal/hostile/retaliate/rogue/orc,
		/mob/living/simple_animal/hostile/retaliate/rogue/orc,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/c2

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/c2
	name = "熄炉煤场的铁匠箱"
	prize_pool = list(/obj/item/ingot/bronze, /obj/item/rogueweapon/tongs)

/obj/effect/z121_tomb_controller/encounter/expansion/c3
	guard_roster = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/spear,
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/spear,
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/ranged,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/c3

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/c3
	name = "脱轨车站的货箱"
	prize_pool = list(/obj/item/ingot/iron, /obj/item/rogueweapon/tongs)
	supplies = list(/obj/item/natural/cloth/bandage)

/obj/effect/z121_tomb_controller/encounter/expansion/c4
	guard_roster = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/orc_marauder,
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/spear,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/c4

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/c4
	name = "斗棚的彩头箱"
	prize_pool = list(/obj/item/ingot/steel, /obj/item/rogueweapon/pick)
	supplies = list(/obj/item/reagent_containers/food/snacks/rogue/bread)

/obj/effect/z121_tomb_controller/encounter/expansion/c5
	boss_slot = 1
	guard_roster = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/orc_marauder/ravager/z121_foreman,
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/spear,
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/ranged,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/c5

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/c5
	name = "碎岩督军的战利箱"
	prize_pool = list(/obj/item/rogueweapon/greataxe/steel, /obj/item/clothing/suit/roguetown/armor/plate/half)
	supplies = list(/obj/item/natural/cloth/bandage, /obj/item/reagent_containers/food/snacks/rogue/bread)

// 地底兽巢
/obj/effect/z121_tomb_controller/encounter/expansion/d1
	guard_roster = list(/mob/living/simple_animal/hostile/retaliate/rogue/troll/cave)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/d1

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/d1
	name = "裂谷的晶石箱"
	prize_pool = list(/obj/item/roguegem/yellow, /obj/item/roguegem/green)

/obj/effect/z121_tomb_controller/encounter/expansion/d2
	guard_roster = list(/mob/living/simple_animal/hostile/retaliate/rogue/troll/axe)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/d2

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/d2
	name = "石窟的骨饰箱"
	prize_pool = list(/obj/item/alch/horn, /obj/item/roguegem/green)

/obj/effect/z121_tomb_controller/encounter/expansion/d3
	guard_roster = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat,
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat,
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat,
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat,
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/d3

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/d3
	name = "粮窖的皮料箱"
	prize_pool = list(/obj/item/natural/hide/cured, /obj/item/alch/sinew)

/obj/effect/z121_tomb_controller/encounter/expansion/d4
	guard_roster = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/spider/rock,
		/mob/living/simple_animal/hostile/retaliate/rogue/spider/rock,
		/mob/living/simple_animal/hostile/retaliate/rogue/spider/mutated,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/d4

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/d4
	name = "钟乳厅的丝茧箱"
	prize_pool = list(/obj/item/natural/silk, /obj/item/roguegem/yellow)
	supplies = list(/obj/item/natural/cloth/bandage)

/obj/effect/z121_tomb_controller/encounter/expansion/d5
	guard_roster = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/spider,
		/mob/living/simple_animal/hostile/retaliate/rogue/spider,
		/mob/living/simple_animal/hostile/retaliate/rogue/spider,
		/mob/living/simple_animal/hostile/retaliate/rogue/spider/rock,
		/mob/living/simple_animal/hostile/retaliate/rogue/spider/rock,
	)
	reward_type = /obj/structure/closet/crate/chest/gold/z121_guard/expansion/d5

/obj/structure/closet/crate/chest/gold/z121_guard/expansion/d5
	name = "育房的空茧箱"
	prize_pool = list(/obj/item/natural/hide/cured, /obj/item/roguegem/green)
	supplies = list(/obj/item/reagent_containers/food/snacks/rogue/cheddarwedge)
