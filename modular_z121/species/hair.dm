// 先由原列表确定默认发型，再为普通人形及其子类追加可选款式。
/datum/customizer_choice/bodypart_feature/hair/head/humanoid/New()
	. = ..()
	sprite_accessories |= subtypesof(/datum/sprite_accessory/hair/head/z121)

/datum/sprite_accessory/hair/head/z121
	abstract_type = /datum/sprite_accessory/hair/head/z121
	icon = 'modular_z121/species/icons/hair.dmi'

/datum/sprite_accessory/hair/head/z121/thunder
	name = "雷霆"
	icon_state = "hair_thunder"

/datum/sprite_accessory/hair/head/z121/laevatain
	name = "莱瓦汀"
	icon_state = "hair_laevatain"

/datum/sprite_accessory/hair/head/z121/theresa
	name = "特蕾莎"
	icon_state = "hair_theresa"

/datum/sprite_accessory/hair/head/z121/scarl
	name = "斯卡尔"
	icon_state = "hair_scarl"
