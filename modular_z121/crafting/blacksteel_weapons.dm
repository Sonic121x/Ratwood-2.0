// 首锭和大师难度由黑钢武器配方继承。只接受黑钢锭起锻，避免普通钢刃坯抵扣黑钢。
/datum/anvil_recipe/weapons/blacksteel/z121
	abstract_type = /datum/anvil_recipe/weapons/blacksteel/z121

/datum/anvil_recipe/weapons/blacksteel/z121/combat_messer
	name = "黑钢战斗短刀，另需1块黑钢锭、1块丝绸"
	additional_items = list(/obj/item/ingot/blacksteel, /obj/item/natural/silk)
	created_item = /obj/item/rogueweapon/huntingknife/combat/messer/blacksteel
	display_category = ITEM_CAT_WEAPONS_DAGGERS

/datum/anvil_recipe/weapons/blacksteel/z121/katar
	name = "黑钢拳刃，另需1块黑钢锭、1颗多佩尔石、1块丝绸"
	additional_items = list(/obj/item/ingot/blacksteel, /obj/item/roguegem/diamond, /obj/item/natural/silk)
	created_item = /obj/item/rogueweapon/katar/blacksteel
	display_category = ITEM_CAT_WEAPONS_SWORDS

/datum/anvil_recipe/weapons/blacksteel/z121/sabre
	name = "黑钢军刀，另需1块黑钢锭、1颗蓝晶、1块丝绸"
	additional_items = list(/obj/item/ingot/blacksteel, /obj/item/roguegem/violet, /obj/item/natural/silk)
	created_item = /obj/item/rogueweapon/sword/sabre/blacksteel
	display_category = ITEM_CAT_WEAPONS_SWORDS

/datum/anvil_recipe/weapons/blacksteel/z121/falchion
	name = "黑钢法刀，另需1块黑钢锭、1颗隆兹石、1块丝绸"
	additional_items = list(/obj/item/ingot/blacksteel, /obj/item/roguegem/ruby, /obj/item/natural/silk)
	created_item = /obj/item/rogueweapon/sword/short/falchion/blacksteel
	display_category = ITEM_CAT_WEAPONS_SWORDS

/datum/anvil_recipe/weapons/blacksteel/z121/grand_maul
	name = "黑钢巨槌，另需3块黑钢锭、1颗托珀石、1块丝绸"
	additional_items = list(/obj/item/ingot/blacksteel, /obj/item/ingot/blacksteel, /obj/item/ingot/blacksteel, /obj/item/roguegem/yellow, /obj/item/natural/silk)
	created_item = /obj/item/rogueweapon/mace/maul/grand/blacksteel
	display_category = ITEM_CAT_WEAPONS_MACES

/datum/anvil_recipe/weapons/blacksteel/z121/nodachi
	name = "黑钢野太刀，另需3块黑钢锭、1颗隆兹石、1块丝绸"
	req_trait = TRAIT_KAZENGUNITE_SMITH
	hides_from_books = TRUE
	additional_items = list(/obj/item/ingot/blacksteel, /obj/item/ingot/blacksteel, /obj/item/ingot/blacksteel, /obj/item/roguegem/ruby, /obj/item/natural/silk)
	created_item = /obj/item/rogueweapon/greatsword/nodachi/blacksteel
	display_category = ITEM_CAT_WEAPONS_SWORDS

/datum/anvil_recipe/weapons/blacksteel/z121/dwarven_maul
	name = "黑钢矮人大槌，另需3块黑钢锭、1颗托珀石、1块青铜锭、1块丝绸"
	req_trait = TRAIT_DWARF_REPAIR
	additional_items = list(/obj/item/ingot/blacksteel, /obj/item/ingot/blacksteel, /obj/item/ingot/blacksteel, /obj/item/roguegem/yellow, /obj/item/ingot/bronze, /obj/item/natural/silk)
	created_item = /obj/item/rogueweapon/mace/maul/steel/blacksteel
	display_category = ITEM_CAT_WEAPONS_MACES

/datum/anvil_recipe/weapons/blacksteel/z121/elvish
	name = "黑钢精灵曲刃剑，另需2块黑钢锭、1颗翠晶、1块丝绸"
	additional_items = list(/obj/item/ingot/blacksteel, /obj/item/ingot/blacksteel, /obj/item/roguegem/green, /obj/item/natural/silk)
	created_item = /obj/item/rogueweapon/greatsword/elvish/blacksteel
	display_category = ITEM_CAT_WEAPONS_SWORDS

/datum/anvil_recipe/weapons/blacksteel/z121/drow_kriegmesser
	name = "黑钢卓尔战刀，另需2块黑钢锭、1颗隆兹石、1块丝绸"
	additional_items = list(/obj/item/ingot/blacksteel, /obj/item/ingot/blacksteel, /obj/item/roguegem/ruby, /obj/item/natural/silk)
	created_item = /obj/item/rogueweapon/sword/long/kriegmesser/stalker/blacksteel
	display_category = ITEM_CAT_WEAPONS_SWORDS

/datum/anvil_recipe/weapons/blacksteel/z121/glaive
	name = "黑钢偃月刀，另需3块黑钢锭、1颗石英、1根小原木、1块丝绸"
	additional_items = list(/obj/item/ingot/blacksteel, /obj/item/ingot/blacksteel, /obj/item/ingot/blacksteel, /obj/item/roguegem/blue, /obj/item/grown/log/tree/small, /obj/item/natural/silk)
	created_item = /obj/item/rogueweapon/halberd/glaive/blacksteel
	display_category = ITEM_CAT_WEAPONS_POLEARMS

/datum/anvil_recipe/weapons/blacksteel/z121/fencer_longsword
	name = "黑钢格伦泽尔霍夫特长剑，另需2块黑钢锭、1颗蓝晶、1块丝绸"
	additional_items = list(/obj/item/ingot/blacksteel, /obj/item/ingot/blacksteel, /obj/item/roguegem/violet, /obj/item/natural/silk)
	created_item = /obj/item/rogueweapon/sword/long/fencerguy/blacksteel
	display_category = ITEM_CAT_WEAPONS_SWORDS

// 工匠之契按材料价格直接生成成品。仅过滤其恩赐列表，保留铁砧配方和交易定价。
/proc/z121_exclude_forged_weapons_from_covenant()
	var/list/forge_only = list()
	for(var/datum/anvil_recipe/weapons/blacksteel/z121/recipe in GLOB.anvil_recipes)
		forge_only[recipe.created_item] = TRUE

	var/list/offers = GLOB.anvil_recipe_prices
	for(var/i = length(offers), i >= 1, i--)
		var/list/offer = offers[i]
		if(forge_only[offer[1]])
			offers.Cut(i, i + 1)
