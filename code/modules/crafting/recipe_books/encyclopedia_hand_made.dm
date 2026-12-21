// Hand-made steps: foods made by working one thing into another by hand, such as an egg into butterdough to make a cake base.
//
// The game codes these as item interactions (attackby() and attack_hand() procs in Neu_Food), not as recipe datums,
// so the Encyclopedia cannot read them. This table declares them for the Culinary Codex only; gameplay never reads it.
// When you add, change or remove such an interaction, update its step here. The culinary_codex_contents unit test fails
// when a food a Codex recipe needs is made by nothing in the Codex, which is how a missing step usually shows.

/// One food made by hand, as the game's item interactions make it.
/datum/hand_made_step
	var/key
	var/name
	/// What the work starts from: an item, or a liquid in a container.
	var/source
	/// How many of the source item, or drams of a liquid source.
	var/source_amount = 1
	/// What is worked into it and used up: paths, any one of which will do.
	var/list/added
	/// How many of the added item, or drams of an added liquid.
	var/added_amount = 1
	/// Anything added after it, in order and used up: path -> count.
	var/list/then_added
	/// A tool used on it and kept.
	var/tool
	/// What it makes: path -> count.
	var/list/results
	/// Where the work is done, or null for anywhere.
	var/station = /obj/structure/table
	/// Sentences on how it is done, beyond what the sections say.
	var/list/notes

/// Returns what is worked in first, or the tool when nothing is: what tells this step apart from others on the same source.
/datum/hand_made_step/proc/worked_with()
	return length(added) ? added[1] : tool

/// Every hand-made step, keyed by its Encyclopedia key.
GLOBAL_LIST_INIT(hand_made_steps, init_hand_made_steps())

/proc/init_hand_made_steps()
	var/list/steps = list()
	var/snacks = /obj/item/reagent_containers/food/snacks
	var/rogue = /obj/item/reagent_containers/food/snacks/rogue
	var/water = /datum/reagent/water
	var/rollingpin = /obj/item/kitchen/rollingpin
	var/spoon = /obj/item/kitchen/spoon
	var/cloth = /obj/item/natural/cloth
	var/knife = /obj/item/rogueweapon/huntingknife
	var/any_sharp = "任何锋利的刀刃都可以。"

	// ---- Wetting and kneading: NeuFood.dm, expansion/interactions.dm, bakers_trough.dm ----
	add_hand_made_step(steps, /obj/item/reagent_containers/powder/flour, "[rogue]/dough_base", added = water, added_amount = 10, notes = "倒入清水，用手揉面。")
	add_hand_made_step(steps, "[snacks]/grown/rice", "[rogue]/ricewet", added = water, added_amount = 10, notes = "倒入清水，用手淘洗。")
	add_hand_made_step(steps, /obj/item/reagent_containers/powder/cornmeal, "[rogue]/corndough_base", added = water, added_amount = 10, notes = "倒入清水，用手揉面。")
	add_hand_made_step(steps, "[rogue]/bulgur_raw", "[rogue]/bulgur_wet", added = water, added_amount = 10, notes = "倒入清水，用手淘洗。")
	add_hand_made_step(steps, /obj/item/reagent_containers/powder/mineral, /obj/item/reagent_containers/powder/coarse_salt, added = water, added_amount = 10, tool = cloth, notes = "倒入清水，再用布过滤。")
	var/obj/structure/bakers_trough/trough = /obj/structure/bakers_trough
	add_hand_made_step(steps, /obj/item/reagent_containers/powder/flour, "[rogue]/dough", source_amount = initial(trough.flour_per_dough), added = water, added_amount = initial(trough.water_per_dough), station = trough, notes = "将面粉和水倒入和面槽，用手揉好，再把面团倒出来。")

	// ---- Dough: raw_dough.dm ----
	add_hand_made_step(steps, "[rogue]/dough_base", "[rogue]/dough", added = /obj/item/reagent_containers/powder/flour)
	add_hand_made_step(steps, "[rogue]/dough", "[rogue]/butterdough", added = "[snacks]/butterslice")
	add_hand_made_step(steps, "[rogue]/dough", "[rogue]/rbread_half", added = "[rogue]/raisins")
	add_hand_made_step(steps, "[rogue]/dough", "[rogue]/abread_half", added = "[rogue]/fruit/apple_sliced")
	add_hand_made_step(steps, "[rogue]/dough", "[rogue]/strudeldough", added = "[rogue]/butterdough")
	add_hand_made_step(steps, "[rogue]/dough", "[rogue]/flatdough", tool = rollingpin)
	add_hand_made_step(steps, "[rogue]/flatdough", list("[rogue]/foodbase/hardtack_raw" = 2), tool = knife, notes = any_sharp)
	add_hand_made_step(steps, "[rogue]/flatdough", "[rogue]/foodbase/tomatoplate_raw", added = list("[snacks]/grown/fruit/tomato", "[snacks]/grown/fruit/tomato_sliced"))
	add_hand_made_step(steps, "[rogue]/foodbase/tomatoplate_raw", "[rogue]/foodbase/tomatoplate_raw_cheese", added = "[rogue]/cheese")
	add_hand_made_step(steps, "[rogue]/foodbase/tomatoplate_raw_cheese", "[rogue]/foodbase/tomatoplate_raw_sausage", added = "[rogue]/meat/sausage")
	add_hand_made_step(steps, "[rogue]/foodbase/tomatoplate_raw_cheese", "[rogue]/foodbase/tomatoplate_raw_fish", added = "[rogue]/meat/fish")
	add_hand_made_step(steps, "[rogue]/foodbase/tomatoplate_raw_cheese", "[rogue]/foodbase/tomatoplate_raw_truffles", added = "[rogue]/truffles")
	add_hand_made_step(steps, "[rogue]/foodbase/tomatoplate_raw_cheese", "[rogue]/foodbase/tomatoplate_raw_poisontruffles", added = "[rogue]/toxicshrooms")
	add_hand_made_step(steps, "[rogue]/foodbase/tomatoplate_raw_cheese", "[rogue]/foodbase/tomatoplate_raw_onion", added = list("[snacks]/grown/onion/rogue", "[rogue]/veg/onion_sliced"))
	add_hand_made_step(steps, "[rogue]/foodbase/tomatoplate_raw_cheese", "[rogue]/foodbase/tomatoplate_raw_pear", added = "[snacks]/grown/fruit/pear")
	add_hand_made_step(steps, "[rogue]/doughslice", "[rogue]/foodbase/cheesebun_raw", added = "[rogue]/cheese")
	add_hand_made_step(steps, "[rogue]/doughslice", "[rogue]/dough", added = "[rogue]/doughslice")
	add_hand_made_step(steps, "[rogue]/doughslice", "[rogue]/strudeldough", added = "[rogue]/dough")
	add_hand_made_step(steps, "[rogue]/doughslice", "[rogue]/foodbase/crossbun_raw", tool = /obj/item/clothing/neck/roguetown/psicross/astrata, notes = "用阿斯特拉塔的圣十字在面团上压出印记。")
	add_hand_made_step(steps, "[rogue]/doughslice", "[rogue]/foodbase/psycrossbun_raw", tool = /obj/item/clothing/neck/roguetown/psicross, notes = "用阿斯特拉塔圣十字以外的任意普赛圣十字在面团上压出印记。")
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/cake_base", added = "[snacks]/egg")
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/muffindough", tool = spoon)
	var/list/pumpkin = list("[rogue]/fruit/pumpkin_sliced", "[rogue]/preserved/pumpkin_mashed", "[snacks]/pumpkinspice")
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/foodbase/pumpkinloaf_raw", added = pumpkin)
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/pearbread_uncooked", added = "[snacks]/grown/fruit/pear")
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/plumbread_uncooked", added = "[snacks]/grown/fruit/plum")
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/lemonbread_uncooked", added = "[snacks]/grown/fruit/lemon")
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/tangerinebread_uncooked", added = "[snacks]/grown/fruit/tangerine")
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/blackberrybread_uncooked", added = "[snacks]/grown/fruit/blackberry")
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/raspberrybread_uncooked", added = "[snacks]/grown/fruit/raspberry")
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/jackberrybread_uncooked", added = "[snacks]/grown/berries/rogue", notes = "若用有毒的杰克莓，做出的面包也会带毒。")
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/poisonberrybread_uncooked", added = "[snacks]/grown/berries/rogue/poison")
	add_hand_made_step(steps, "[rogue]/butterdough", "[rogue]/chocolatebread_uncooked", added = "[snacks]/chocolate")
	add_hand_made_step(steps, "[rogue]/butterdoughslice", "[rogue]/piedough", tool = rollingpin)
	var/handpie = "[rogue]/foodbase/handpieraw"
	add_hand_made_step(steps, "[rogue]/piedough", "[handpie]/mushroom", added = "[rogue]/truffles", station = null)
	add_hand_made_step(steps, "[rogue]/piedough", "[handpie]/fish", added = "[rogue]/meat/mince/fish", station = null)
	add_hand_made_step(steps, "[rogue]/piedough", "[handpie]/meat", added = "[rogue]/meat/mince", station = null, notes = "若用鱼肉馅，做出的就是鱼肉手馅饼。")
	add_hand_made_step(steps, "[rogue]/piedough", "[handpie]/crab", added = "[rogue]/meat/crab", station = null)
	add_hand_made_step(steps, "[rogue]/piedough", "[handpie]/berry", added = "[snacks]/grown/berries/rogue", station = null, notes = "若用有毒的杰克莓，做出的手馅饼也会带毒。")
	add_hand_made_step(steps, "[rogue]/piedough", "[handpie]/poison", added = "[snacks]/grown/berries/rogue/poison", station = null)
	add_hand_made_step(steps, "[rogue]/piedough", "[handpie]/apple", added = "[snacks]/grown/apple", station = null)
	add_hand_made_step(steps, "[rogue]/piedough", "[handpie]/potato", added = "[rogue]/veg/potato_sliced", station = null)
	add_hand_made_step(steps, "[rogue]/piedough", "[handpie]/cabbage", added = "[snacks]/grown/cabbage/rogue", station = null)
	add_hand_made_step(steps, "[rogue]/butterdoughslice", "[rogue]/tartdough", tool = spoon)
	add_hand_made_step(steps, "[rogue]/butterdoughslice", "[rogue]/foodbase/pumpkinball_raw", added = pumpkin)
	add_hand_made_step(steps, "[rogue]/butterdoughslice", list("[rogue]/foodbase/biscuit_raw" = 2), added = "[rogue]/raisins")
	add_hand_made_step(steps, "[rogue]/butterdoughslice", "[rogue]/foodbase/prezzel_raw", tool = knife, notes = list(any_sharp, "只有矮人或精通矮人糕点的厨师才能制作。"))
	add_hand_made_step(steps, "[rogue]/tartdough", "[rogue]/foodbase/tartdough_tangerine", added = "[snacks]/grown/fruit/tangerine")
	add_hand_made_step(steps, "[rogue]/tartdough", "[rogue]/foodbase/tartdough_plum", added = "[snacks]/grown/fruit/plum")
	add_hand_made_step(steps, "[rogue]/tartdough", "[rogue]/foodbase/tartdough_blackberry", added = "[snacks]/grown/fruit/blackberry")
	add_hand_made_step(steps, "[rogue]/tartdough", "[rogue]/foodbase/tartdough_raspberry", added = "[snacks]/grown/fruit/raspberry")
	add_hand_made_step(steps, "[rogue]/tartdough", "[rogue]/foodbase/tartdough_strawberry", added = "[snacks]/grown/fruit/strawberry")
	add_hand_made_step(steps, "[rogue]/tartdough", "[rogue]/foodbase/tartdough_pear", added = "[snacks]/grown/fruit/pear")
	add_hand_made_step(steps, "[rogue]/tartdough", "[rogue]/foodbase/tartdough_apple", added = "[rogue]/fruit/apple_sliced", notes = "若用金苹果片，做出的就是金苹果挞。")
	add_hand_made_step(steps, "[rogue]/tartdough", "[rogue]/foodbase/tartdough_goldapple", added = "[rogue]/fruit/apple_sliced/gold")

	// ---- Meat: raw_meat.dm, raw_shellfish.dm, fat.dm, cooked_meat.dm ----
	add_hand_made_step(steps, "[rogue]/meat", "[rogue]/foodbase/nitzel", tool = rollingpin)
	add_hand_made_step(steps, "[rogue]/meat/spider", "[rogue]/foodbase/schnitzel", tool = rollingpin)
	add_hand_made_step(steps, "[rogue]/meat/poultry/cutlet", "[rogue]/foodbase/chickentender", tool = rollingpin)
	add_hand_made_step(steps, "[rogue]/meat/sausage", "[rogue]/foodbase/wienernitzel", tool = rollingpin)
	add_hand_made_step(steps, "[rogue]/meat/crab", "[rogue]/foodbase/crabcakeraw", added = "[rogue]/butterdoughslice")
	add_hand_made_step(steps, "[rogue]/meat/mince", "[rogue]/meat/sausage", added = "[rogue]/meat/mince")
	add_hand_made_step(steps, "[rogue]/meat/mince", "[rogue]/meat/sausage", added = "[snacks]/fat")
	add_hand_made_step(steps, "[snacks]/fat", "[rogue]/meat/sausage", added = "[rogue]/meat/mince")
	add_hand_made_step(steps, "[rogue]/meat/mince", "[rogue]/tartar", added = "[snacks]/egg")
	var/underdark_note = "只有黑暗精灵或精通幽暗地域佳肴的厨师才能制作。"
	add_hand_made_step(steps, "[rogue]/meat/mince/spider", "[rogue]/meat/spider/meatball", added = "[rogue]/meat/mince/spider", notes = underdark_note)
	add_hand_made_step(steps, "[rogue]/meat/mince/spider", "[rogue]/meat/spider/surprise", added = /obj/item/reagent_containers/powder/flour, notes = underdark_note)
	add_hand_made_step(steps, "[rogue]/meat/steak/wolf/fried", "[rogue]/meat/steak/wolf/fried/garlick", added = "[rogue]/veg/garlick_clove")

	// ---- Eggs: Neu_Farming eggs.dm ----
	add_hand_made_step(steps, "[snacks]/egg", "[rogue]/stuffedegg", added = "[rogue]/cheddarwedge")
	add_hand_made_step(steps, "[snacks]/egg", "[rogue]/omelette_raw", added = "[snacks]/egg", notes = "将两枚蛋对敲打破。")

	// ---- Pies, filled in place: raw_pies.dm. Each pie bottom takes three servings of filling, then a pie dough lid. ----
	var/piebottom = "[rogue]/foodbase/piebottom"
	var/pie = "[rogue]/pie/cooked"
	var/list/lid = list("[rogue]/piedough" = 1)
	var/pie_note = "往派底逐份填入馅料，盖上派皮，再放入烤炉烘烤。"
	add_hand_made_step(steps, piebottom, "[pie]/meat/fish", added = "[rogue]/meat/mince/fish", added_amount = 3, then_added = lid, station = null, notes = pie_note)
	add_hand_made_step(steps, piebottom, "[pie]/meat", added = "[rogue]/meat/mince/beef", added_amount = 3, then_added = lid, station = null, notes = pie_note)
	add_hand_made_step(steps, piebottom, "[pie]/meat/spider", added = "[rogue]/meat/mince/spider", added_amount = 3, then_added = lid, station = null, notes = list(pie_note, underdark_note))
	add_hand_made_step(steps, piebottom, "[pie]/pot", added = list("[rogue]/cheese", "[rogue]/cheddarwedge", "[rogue]/veg/potato_sliced", "[snacks]/egg", "[rogue]/meat/bacon", "[rogue]/meat/mince/poultry", "[snacks]/fat"), added_amount = 3, then_added = lid, station = null, notes = list(pie_note, "这些馅料可任意搭配，凑足三份即可。"))
	add_hand_made_step(steps, piebottom, "[pie]/apple", added = "[snacks]/grown/apple", added_amount = 3, then_added = lid, station = null, notes = pie_note)
	add_hand_made_step(steps, piebottom, "[pie]/berry", added = "[snacks]/grown/berries/rogue", added_amount = 3, then_added = lid, station = null, notes = list(pie_note, "只要混入一颗有毒的杰克莓，整个浆果派就会带毒。"))
	add_hand_made_step(steps, piebottom, "[pie]/poison", added = "[snacks]/grown/berries/rogue/poison", then_added = list("[snacks]/grown/berries/rogue" = 2, "[rogue]/piedough" = 1), station = null, notes = list(pie_note, "三份馅料中的任意一份都可以用有毒的杰克莓。"))
	add_hand_made_step(steps, piebottom, "[pie]/crab", added = "[rogue]/meat/crab", added_amount = 3, then_added = lid, station = null, notes = pie_note)
	add_hand_made_step(steps, piebottom, "[pie]/crab", added = "[rogue]/meat/crab", then_added = list("[rogue]/veg/cabbage_sliced" = 1, "[rogue]/meat/crab" = 1, "[rogue]/piedough" = 1), station = null, notes = list(pie_note, "卷心菜丝可以第二份或第三份放入，但只能放一份。"), name = "蟹肉派（加卷心菜）")
	add_hand_made_step(steps, piebottom, "[pie]/pumpkin", added = list("[rogue]/fruit/pumpkin_sliced", "[rogue]/preserved/pumpkin_mashed"), then_added = list("[rogue]/cheese" = 1, "[snacks]/egg" = 1, "[snacks]/sugar" = 1), station = null, notes = "依次加入各份馅料，放入烤炉烘烤，无须盖派皮。")

	// ---- Filled in place, then cooked: raw_dough.dm, raw_deep_fried.dm ----
	add_hand_made_step(steps, "[rogue]/strudeldough", "[rogue]/strudel", added = "[snacks]/grown/apple", then_added = list("[snacks]/grown/nut" = 1), station = null, notes = "先填入苹果，再填入石果，最后放入烤炉烘烤。")
	add_hand_made_step(steps, "[rogue]/foodbase/squires_delight", "[snacks]/squiresdelight", added = "[rogue]/toastcrumbs", station = null, notes = "裹上面包屑，放入烧热的板油中炸熟。")
	var/list/crumbs = list("[rogue]/toastcrumbs" = 1)
	var/breaded_note = "蘸上蛋液，裹上面包屑，再放入烧热的板油中炸熟。"
	add_hand_made_step(steps, "[rogue]/foodbase/nitzel", "[rogue]/meat/nitzel", added = "[snacks]/egg", then_added = crumbs, station = null, notes = breaded_note)
	add_hand_made_step(steps, "[rogue]/foodbase/schnitzel", "[rogue]/meat/nitzel/schnitzel", added = "[snacks]/egg", then_added = crumbs, station = null, notes = breaded_note)
	add_hand_made_step(steps, "[rogue]/foodbase/chickentender", "[rogue]/meat/chickentender", added = "[snacks]/egg", then_added = crumbs, station = null, notes = breaded_note)
	add_hand_made_step(steps, "[rogue]/foodbase/wienernitzel", "[rogue]/meat/nitzel/wiener", added = "[snacks]/egg", then_added = crumbs, station = null, notes = breaded_note)

	// ---- Sweetglass: others/dried_fruits.dm. Each kind of raisin makes its own sweetglass. ----
	for(var/fruit in list("", "/raspberry", "/strawberry", "/blackberry", "/plum", "/pear", "/tangerine", "/lemon", "/lime"))
		add_hand_made_step(steps, "[rogue]/raisins[fruit]", "[rogue]/raisins/sweetglass[fruit]", added = "[rogue]/honey", station = null, notes = "裹上蜂蜜，放入烧热的板油中炸制。")

	// ---- Juice and lemonade, in a pot: cookware/pot.dm ----
	var/pot = /obj/item/reagent_containers/glass/bucket/pot
	var/list/juices = list(
		"[snacks]/grown/apple" = list(/datum/reagent/consumable/juice/apple = POT_JUICE_VOLUME),
		"[snacks]/grown/fruit/pear" = list(/datum/reagent/consumable/juice/pear = POT_JUICE_VOLUME),
		"[snacks]/grown/fruit/lemon" = list(/datum/reagent/consumable/juice/lemon = POT_JUICE_VOLUME),
		"[snacks]/grown/fruit/lime" = list(/datum/reagent/consumable/juice/lime = POT_JUICE_VOLUME),
		"[snacks]/grown/fruit/tangerine" = list(/datum/reagent/consumable/juice/orange = POT_JUICE_VOLUME),
		"[snacks]/grown/fruit/plum" = list(/datum/reagent/consumable/juice/plum = POT_JUICE_VOLUME),
		"[snacks]/grown/fruit/strawberry" = list(/datum/reagent/consumable/juice/strawberry = POT_JUICE_VOLUME),
		"[snacks]/grown/fruit/blackberry" = list(/datum/reagent/consumable/juice/blackberry = POT_JUICE_VOLUME),
		"[snacks]/grown/fruit/raspberry" = list(/datum/reagent/consumable/juice/raspberry = POT_JUICE_VOLUME),
		"[snacks]/grown/fruit/tomato" = list(/datum/reagent/consumable/juice/tomato = POT_JUICE_VOLUME),
		"[snacks]/grown/berries/rogue" = list(/datum/reagent/consumable/juice/jackberry = POT_JUICE_VOLUME),
	)
	var/juice_note = "将水果捣碎，挤入锅中的清水里。"
	for(var/fruit in juices)
		add_hand_made_step(steps, water, juices[fruit], added = fruit, source_amount = POT_JUICE_VOLUME, station = pot, notes = juice_note)
	// Poison jackberries pass for jackberries by name, so this step is named for what it really is.
	add_hand_made_step(steps, water, list(/datum/reagent/consumable/juice/jackberry = 25, /datum/reagent/berrypoison = 5), added = "[snacks]/grown/berries/rogue/poison", source_amount = POT_JUICE_VOLUME, station = pot, notes = list(juice_note, "有毒的杰克莓与普通杰克莓外观相同，榨出的果汁却有毒。"), name = "鲜榨杰克莓汁（有毒）")
	add_hand_made_step(steps, /datum/reagent/consumable/juice/lemon, list(/datum/reagent/consumable/virgin_drink/lemonade = POT_JUICE_VOLUME * 2), added = water, added_amount = POT_JUICE_VOLUME, source_amount = POT_JUICE_VOLUME, then_added = list("[snacks]/sugar" = 1), station = pot, notes = "把柠檬汁和清水倒进锅里，再加糖搅匀。")

	// ---- Pumpkins: farming/shellplant.dm ----
	var/obj/item/natural/shellplant/pumpkin_plant = /obj/item/natural/shellplant/pumpkin
	add_hand_made_step(steps, pumpkin_plant, list("[rogue]/fruit/pumpkin_sliced" = initial(pumpkin_plant.foodamt)), tool = /obj/item/rogueweapon/huntingknife/cleaver, station = null, notes = list("将刀切换至「劈砍」意图，再砍开南瓜。", "若想保留瓜壳，也可先切开南瓜，再用勺子挖出瓜片。"))

	// ---- Dairy: dairy.dm ----
	add_hand_made_step(steps, /datum/reagent/consumable/milk, list(/datum/reagent/consumable/milk/salted = 15), source_amount = 15, added = /obj/item/reagent_containers/powder/salt, station = null, notes = "用任意容器盛奶，往里加盐。")
	add_hand_made_step(steps, /datum/reagent/consumable/milk/salted, "[snacks]/butter", source_amount = 15, tool = spoon, station = /obj/item/reagent_containers/glass/bucket, notes = "在桶或锅中反复搅打。")
	add_hand_made_step(steps, /datum/reagent/consumable/milk/salted, "[rogue]/cheese", source_amount = 5, tool = cloth, station = /obj/item/reagent_containers/glass/bucket, notes = "在桶或锅中用布过滤。")
	add_hand_made_step(steps, "[snacks]/butter", "[rogue]/foodbase/squires_delight", added = "[snacks]/egg", station = null)
	add_hand_made_step(steps, "[snacks]/butterslice", "[rogue]/frosting", added = "[snacks]/sugar")
	add_hand_made_step(steps, cloth, "[rogue]/foodbase/cheesewheel", added = "[rogue]/cheese")
	add_hand_made_step(steps, "[rogue]/foodbase/cheesewheel", "[rogue]/cheddar", added = "[rogue]/cheese", added_amount = 3, notes = list("逐份加入鲜奶酪，然后让奶酪轮静置熟成 5 分钟。", "熟成后可收回布料。"))
	add_hand_made_step(steps, "[rogue]/cheddar", "[rogue]/cheddar/aged", station = null, notes = "继续静置。等到其他食物都该腐烂时，它会变成熟成奶酪轮。")

	// ---- Cocaudo: expansion/interactions.dm ----
	add_hand_made_step(steps, /obj/item/natural/cocaudo, list("[rogue]/veg/cocaudo_half" = 2), station = null, notes = "用力敲几下，把它砸开。")
	add_hand_made_step(steps, "[rogue]/veg/cocaudo_half", list("[rogue]/cocaumole" = 1, /obj/item/reagent_containers/glass/cup/cocaudo_husk = 1, /obj/item/seeds/cocaudo = 2), tool = spoon, station = null, notes = "用勺子挖出果肉。")

	name_hand_made_steps(steps)
	return steps

/// Declares one hand-made step. Paths may be given as text, to keep the table short; results may be one path or path -> count.
/// A step whose name is given keeps it; the rest are named after their first result.
/proc/add_hand_made_step(list/steps, source, results, added, added_amount = 1, tool, source_amount = 1, station = /obj/structure/table, notes, list/then_added, name)
	var/datum/hand_made_step/step = new
	step.name = name
	step.source = hand_made_path(source)
	step.source_amount = source_amount
	step.added = list()
	for(var/option in (islist(added) ? added : list(added)))
		if(option)
			step.added += hand_made_path(option)
	step.added_amount = added_amount
	step.then_added = list()
	for(var/path in then_added)
		step.then_added[hand_made_path(path)] = then_added[path]
	step.tool = hand_made_path(tool)
	step.station = station
	step.notes = islist(notes) ? notes : (notes ? list(notes) : list())
	step.results = list()
	if(islist(results))
		for(var/result in results)
			step.results[hand_made_path(result)] = results[result]
	else
		step.results[hand_made_path(results)] = 1
	step.key = "hand|[step.source]|[step.worked_with()]|[jointext(step.then_added, ",")]|[step.results[1]]"
	if(steps[step.key])
		CRASH("Two hand-made steps share the key [step.key].")
	steps[step.key] = step

/// Returns a path given as a path or as text, failing loudly on a typo.
/proc/hand_made_path(path)
	if(!path || ispath(path))
		return path
	var/real_path = text2path(path)
	if(!real_path)
		CRASH("Hand-made step names a type that does not exist: [path]")
	return real_path

/// Names each unnamed step after its first result, adding what it is made from where two would otherwise share a name.
/proc/name_hand_made_steps(list/steps)
	var/list/unnamed = list()
	var/list/name_counts = list()
	for(var/key in steps)
		var/datum/hand_made_step/step = steps[key]
		if(!step.name)
			unnamed += step
			step.name = capitalize(path_display_name(step.results[1]))
		name_counts[step.name]++
	for(var/datum/hand_made_step/step as anything in unnamed)
		if(name_counts[step.name] < 2)
			continue
		var/made_from = path_display_name(step.source)
		if(length(step.added))
			made_from += "和[path_display_name(step.added[1])]"
		step.name = "[step.name]（用[made_from]制作）"

/datum/encyclopedia_kind/hand_made
	label = "手工制作"
	structured = TRUE
	generated = TRUE

/datum/encyclopedia_kind/hand_made/generated_entries()
	return GLOB.hand_made_steps

/datum/encyclopedia_kind/hand_made/generated_name(datum/hand_made_step/step)
	return step.name

/datum/encyclopedia_kind/hand_made/generated_categories(datum/hand_made_step/step)
	return list(FOOD_CAT_HAND_MADE)

/datum/encyclopedia_kind/hand_made/read_io(datum/hand_made_step/step)
	var/datum/encyclopedia_io/io = new
	// The interactions check with istype(), so any subtype will do; liquids are matched exactly.
	io.add_inputs(list(step.source), !ispath(step.source, /datum/reagent))
	for(var/option in step.added)
		io.add_inputs(list(option), !ispath(option, /datum/reagent))
	for(var/path in step.then_added)
		io.add_inputs(list(path), !ispath(path, /datum/reagent))
	io.add_inputs(list(step.tool), TRUE)
	io.add_outputs(step.results)
	return io

/datum/encyclopedia_kind/hand_made/build_page(datum/hand_made_step/step, datum/encyclopedia_page_builder/page)
	var/list/sections = list()
	sections += page.section("取用材料", page.row(list(hand_made_item(page, step.source, step.source_amount))))
	if(length(step.added))
		var/list/add_rows = list()
		var/list/options = list()
		for(var/option in step.added)
			options += list(hand_made_item(page, option, step.added_amount))
		add_rows += page.row(options)
		for(var/path in step.then_added)
			add_rows += page.row(list(hand_made_item(page, path, step.then_added[path])))
		sections += page.section(length(add_rows) > 1 ? "依次加入" : "加入", add_rows, length(add_rows) > 1)
	if(step.tool)
		sections += page.section("所需工具", page.row(list(page.item(step.tool, null, TRUE)), null, "不会消耗"))
	if(step.station)
		sections += page.section("制作场所", page.row(list(page.item(step.station, link = FALSE))))

	var/list/results = list()
	for(var/result in step.results)
		results += list(page.result(result, step.results[result]))

	return list(
		"sections" = sections,
		"notes" = step.notes.Copy(),
		"results" = results,
		"food_info" = food_info_lines(step.results[1]),
		"used_in" = page.used_in(step.results),
	)

/// Returns an item or liquid with its amount, linking to whatever makes any subtype of an item.
/datum/encyclopedia_kind/hand_made/proc/hand_made_item(datum/encyclopedia_page_builder/page, path, amount)
	return page.item(path, page.amount(path, amount), !ispath(path, /datum/reagent))
