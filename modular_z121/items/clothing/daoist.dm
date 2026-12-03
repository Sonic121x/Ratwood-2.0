// 裤腿、鞋底和腰线按本仓库 trou、simpleshoe、cloth 贴图的体型轮廓绘制。
#define DAOIST_ITEMS 'modular_z121/icon/clothes/daoist_items.dmi'
#define DAOIST_WORN 'modular_z121/icon/clothes/daoist_worn.dmi'

/datum/outfit/job/roguetown/adventurer/z121_daoist
	name = "云游道士行装"
	head = /obj/item/clothing/head/roguetown/z121_daojin
	armor = /obj/item/clothing/suit/roguetown/armor/leather/z121_daopao
	belt = /obj/item/storage/belt/rogue/leather/cloth/z121_daoist
	pants = /obj/item/clothing/under/roguetown/z121_daoist
	shoes = /obj/item/clothing/shoes/roguetown/z121_daoist
	beltl = /obj/item/storage/belt/rogue/pouch/z121_fulu

/obj/item/clothing/head/roguetown/z121_daojin
	name = "玄色道巾"
	desc = "玄布叠起两道软棱，将发髻拢在巾中。巾脚在脑后一结，余下两条窄带垂在领上。"
	icon = DAOIST_ITEMS
	mob_overlay_icon = DAOIST_WORN
	icon_state = "daojin"
	item_state = "daojin"
	slot_flags = ITEM_SLOT_HEAD
	flags_inv = HIDEHAIR
	sewrepair = TRUE
	experimental_inhand = TRUE

/obj/item/clothing/suit/roguetown/armor/leather/z121_daopao
	name = "青灰云游道袍"
	desc = "一领青灰布袍，灰白的左襟掩向右腋，系在肋下。肩背和前襟的夹层缝了薄皮，袍摆两侧留衩，便于跨溪登山。"
	icon = DAOIST_ITEMS
	mob_overlay_icon = DAOIST_WORN
	icon_state = "daopao"
	item_state = "daopao"
	sleeved = DAOIST_WORN
	nodismemsleeves = FALSE
	boobed = FALSE
	body_parts_covered = COVERAGE_ALL_BUT_HANDFEET
	armor = ARMOR_LEATHER
	resistance_flags = FLAMMABLE
	experimental_inhand = TRUE

/obj/item/storage/belt/rogue/leather/cloth/z121_daoist
	name = "素布束带"
	desc = "一条反复浆洗的靛布带。绕腰两匝，在胯旁打个扁结，短的一端恰好压住衣襟。"
	icon = DAOIST_ITEMS
	mob_overlay_icon = DAOIST_WORN
	icon_state = "dao_sash"
	item_state = "dao_sash"
	resistance_flags = FLAMMABLE
	experimental_inhand = TRUE

/obj/item/clothing/under/roguetown/z121_daoist
	name = "束脚行脚裤"
	desc = "深灰布裤穿得发软，膝间裁得宽，裤脚各有一根细带，扎紧了便不会勾住山道上的荆棘。"
	icon = DAOIST_ITEMS
	mob_overlay_icon = DAOIST_WORN
	icon_state = "dao_trousers"
	item_state = "dao_trousers"
	sleeved = DAOIST_WORN
	experimental_inhand = TRUE

/obj/item/clothing/shoes/roguetown/z121_daoist
	name = "白袜青布履"
	desc = "青布鞋面配黑色千层底，鞋口露出一截本白布袜。鞋底纳线紧密，磨薄了还能再补一层。"
	icon = DAOIST_ITEMS
	mob_overlay_icon = DAOIST_WORN
	icon_state = "dao_shoes"
	item_state = "dao_shoes"
	sleeved = DAOIST_WORN
	sleevetype = "leg"
	resistance_flags = FLAMMABLE
	experimental_inhand = TRUE

/obj/item/storage/belt/rogue/pouch/z121_fulu
	name = "云纹符囊"
	desc = "一只可穿系在腰间的青布小囊，袋盖绣着一朵回云。揭开布盖，里头正好平放符纸和画好的符箓。"
	icon = DAOIST_ITEMS
	mob_overlay_icon = DAOIST_WORN
	icon_state = "fulu_pouch_empty"
	item_state = "fulu_pouch_empty"
	slot_flags = ITEM_SLOT_HIP
	component_type = /datum/component/storage/concrete/roguetown/coin_pouch/z121_fulu
	resistance_flags = FLAMMABLE
	experimental_inhand = TRUE

/obj/item/storage/belt/rogue/pouch/z121_fulu/update_icon_state()
	icon_state = length(contents) ? "fulu_pouch_full" : "fulu_pouch_empty"
	item_state = icon_state

/obj/item/storage/belt/rogue/pouch/z121_fulu/build_worn_icon(default_layer, default_icon_file, isinhands, femaleuniform, override_state, female, customi, sleeveindex, boobed_overlay, icon/clip_mask)
	// 两个腰挂槽共用一层，调用方传入的左右腰贴图标识实际佩戴侧。
	if(!isinhands && default_icon_file == 'icons/roguetown/clothing/onmob/belt_r.dmi')
		override_state = "[icon_state]_right"
	return ..()

/datum/component/storage/concrete/roguetown/coin_pouch/z121_fulu
	screen_max_rows = 2
	screen_max_columns = 2
	max_w_class = WEIGHT_CLASS_TINY

/datum/component/storage/concrete/roguetown/coin_pouch/z121_fulu/New(datum/P, ...)
	. = ..()
	can_hold = typecacheof(list(/obj/item/z121_fulu_paper, /obj/item/z121_fulu))

#undef DAOIST_ITEMS
#undef DAOIST_WORN
