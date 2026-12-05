// Regional or otherwise exclusive armor. NOT for Merc equipment (unless it is deemed so)
// Pricing Principles is based on vibes, but you don't want reskins worth /less/ than the originals.
// The Hammerhold stuff is all-in-one due to laziness, not as a standard.

/datum/supply_pack/rogue/armor_exotic
	group = "护甲（异域）" // English: Armor (Exotic)
	crate_name = "商会货箱"
	crate_type = /obj/structure/closet/crate/chest/merchant
	no_name_quantity = TRUE

/datum/supply_pack/rogue/armor_exotic/hammerhold_pack_light
	name = "轻型掠袭者皮甲套装"
	cost = 125
	contains = list(
		/obj/item/clothing/head/roguetown/helmet/bascinet/atgervi/hammerhold,
		/obj/item/clothing/suit/roguetown/armor/leather/heavy/hammerhold,
		/obj/item/clothing/under/roguetown/trou/leather/hammerhold,
		/obj/item/clothing/gloves/roguetown/angle/hammerhold
		)

/datum/supply_pack/rogue/armor_exotic/hammerhold_pack_medium
	name = "中型拜林锁子甲套装"
	cost = 225
	contains = list(
		/obj/item/clothing/head/roguetown/helmet/bascinet/atgervi/hammerhold/ownel,
		/obj/item/clothing/suit/roguetown/armor/brigandine/hammerhold,
		/obj/item/clothing/gloves/roguetown/chain/hammerhold,
		/obj/item/clothing/under/roguetown/chainlegs/hammerhold
		)

/datum/supply_pack/rogue/armor_exotic/hammerhold_pack_heavy
	name = "诺尔西板甲套装（重型）"
	cost = 400
	contains = list(
		/obj/item/clothing/head/roguetown/helmet/heavy/bucket/hammerhold,
		/obj/item/clothing/suit/roguetown/armor/plate/iron/hammerhold,
		/obj/item/clothing/gloves/roguetown/plate/iron/hammerhold,
		/obj/item/clothing/under/roguetown/platelegs/iron/hammerhold,
		/obj/item/clothing/shoes/roguetown/boots/armor/iron/hammerhold
		)
