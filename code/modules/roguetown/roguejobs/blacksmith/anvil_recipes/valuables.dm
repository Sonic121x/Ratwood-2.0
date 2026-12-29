/datum/anvil_recipe/valuables
	abstract_type = /datum/anvil_recipe/valuables
	appro_skill = /datum/skill/craft/blacksmithing
	craftdiff = SKILL_LEVEL_JOURNEYMAN // These are VALUABLES
	i_type = "Valuables"

/datum/anvil_recipe/valuables/gold
	name = "黄金雕像"
	req_bar = /obj/item/ingot/gold
	created_item = /obj/item/roguestatue/gold
	display_category = ITEM_CAT_DECORATION
	craftdiff = SKILL_LEVEL_EXPERT

/datum/anvil_recipe/valuables/silver
	name = "白银雕像"
	req_bar = /obj/item/ingot/silver
	created_item = /obj/item/roguestatue/silver
	display_category = ITEM_CAT_DECORATION
	craftdiff = SKILL_LEVEL_EXPERT

/datum/anvil_recipe/valuables/iron
	name = "铁制雕像"
	req_bar = /obj/item/ingot/iron
	created_item = /obj/item/roguestatue/iron
	display_category = ITEM_CAT_DECORATION

/datum/anvil_recipe/valuables/decrepit
	name = "衰朽雕像" // decrepit
	req_bar = /obj/item/ingot/decrepit
	created_item = /obj/item/roguestatue/decrepit
	display_category = ITEM_CAT_DECORATION

/datum/anvil_recipe/valuables/steel
	name = "钢制雕像"
	req_bar = /obj/item/ingot/steel
	created_item = /obj/item/roguestatue/steel
	display_category = ITEM_CAT_DECORATION

/datum/anvil_recipe/valuables/blacksteel
	name = "黑钢雕像"
	req_bar = /obj/item/ingot/blacksteel
	created_item = /obj/item/roguestatue/blacksteel
	display_category = ITEM_CAT_DECORATION
/*
/datum/anvil_recipe/valuables/eargol
	name = "黄金耳环"
	req_bar = /obj/item/ingot/gold
	created_item = list(/obj/item/rogueacc/eargold,
						/obj/item/rogueacc/eargold,
						/obj/item/rogueacc/eargold)
	type = "Valuables"

/datum/anvil_recipe/valuables/earsil
	name = "白银耳环"
	req_bar = /obj/item/ingot/silver
	created_item = list(/obj/item/rogueacc/earsilver,
						/obj/item/rogueacc/earsilver,
						/obj/item/rogueacc/earsilver)*/
//	i_type = "Valuables"

/datum/anvil_recipe/valuables/ringg
	name = "金戒指 ×3"
	req_bar = /obj/item/ingot/gold
	created_item = /obj/item/clothing/ring/gold
	display_category = ITEM_CAT_VALUABLES_RINGS
	craftdiff = SKILL_LEVEL_EXPERT
	createditem_num = 3

/datum/anvil_recipe/valuables/ringa
	name = "破旧戒指 ×3"
	req_bar = /obj/item/ingot/decrepit
	created_item = /obj/item/clothing/ring/decrepit
	display_category = ITEM_CAT_VALUABLES_RINGS
	createditem_num = 3

/datum/anvil_recipe/valuables/rings
	name = "银戒指 ×3"
	req_bar = /obj/item/ingot/silver
	created_item = /obj/item/clothing/ring/silver
	display_category = ITEM_CAT_VALUABLES_RINGS
	craftdiff = SKILL_LEVEL_EXPERT
	createditem_num = 3

/datum/anvil_recipe/valuables/ringbs
	name = "黑钢戒指 ×3"
	req_bar = /obj/item/ingot/blacksteel
	created_item = /obj/item/clothing/ring/blacksteel
	display_category = ITEM_CAT_VALUABLES_RINGS
	createditem_num = 3

/datum/anvil_recipe/valuables/ornateamulet
	name = "华美护符"
	req_bar = /obj/item/ingot/gold
	created_item = /obj/item/clothing/neck/roguetown/ornateamulet
	display_category = ITEM_CAT_VALUABLES_HOLY
	craftdiff = SKILL_LEVEL_EXPERT

/datum/anvil_recipe/valuables/skullamulet
	name = "骷髅护符"
	req_bar = /obj/item/ingot/gold
	created_item = /obj/item/clothing/neck/roguetown/skullamulet
	display_category = ITEM_CAT_VALUABLES_HOLY
	craftdiff = SKILL_LEVEL_EXPERT

//Gold Rings
/datum/anvil_recipe/valuables/emeringg
	name = "金绿宝石戒指，另需1颗翠晶"
	req_bar = /obj/item/ingot/gold
	additional_items = list(/obj/item/roguegem/green)
	craftdiff = SKILL_LEVEL_EXPERT
	created_item = /obj/item/clothing/ring/emerald
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/rubyg
	name = "金红宝石戒指，另需1颗隆兹石"
	req_bar = /obj/item/ingot/gold
	craftdiff = SKILL_LEVEL_EXPERT
	additional_items = list(/obj/item/roguegem/ruby)
	created_item = /obj/item/clothing/ring/ruby
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/topazg
	name = "金黄宝石戒指，另需1颗托珀石"
	req_bar = /obj/item/ingot/gold
	craftdiff = SKILL_LEVEL_EXPERT
	additional_items = list(/obj/item/roguegem/yellow)
	created_item = /obj/item/clothing/ring/topaz
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/quartzg
	name = "金布洛兹戒指，另需1颗石英"
	req_bar = /obj/item/ingot/gold
	craftdiff = SKILL_LEVEL_EXPERT
	additional_items = list(/obj/item/roguegem/blue)
	created_item = /obj/item/clothing/ring/quartz
	i_type = "Valuables"
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/sapphireg
	name = "金紫宝石戒指，另需1颗蓝晶"
	req_bar = /obj/item/ingot/gold
	craftdiff = SKILL_LEVEL_EXPERT
	additional_items = list(/obj/item/roguegem/violet)
	created_item = /obj/item/clothing/ring/sapphire
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/diamondg
	name = "金多佩尔戒指，另需1颗多佩尔石"
	req_bar = /obj/item/ingot/gold
	craftdiff = SKILL_LEVEL_EXPERT
	additional_items = list(/obj/item/roguegem/diamond)
	created_item = /obj/item/clothing/ring/diamond
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/signet
	name = "金印戒"
	req_bar = /obj/item/ingot/gold
	craftdiff = SKILL_LEVEL_EXPERT
	created_item = /obj/item/clothing/ring/signet
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/signet/silver
	name = "银印戒"
	craftdiff = SKILL_LEVEL_MASTER
	req_bar = /obj/item/ingot/silverblessed
	created_item = /obj/item/clothing/ring/signet/silver
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/signet/silver/inq
	name = "银印戒"
	craftdiff = SKILL_LEVEL_MASTER
	req_bar = /obj/item/ingot/silverblessed/bullion
	created_item = /obj/item/clothing/ring/signet/silver
	display_category = ITEM_CAT_VALUABLES_RINGS

// Silver ingots are now in play, and as such, the steel rings have been converted to silver with their value adjusted accordingly. -Kyogon

/datum/anvil_recipe/valuables/emerings
	name = "银绿宝石戒指，另需1颗翠晶"
	req_bar = /obj/item/ingot/silver
	craftdiff = SKILL_LEVEL_MASTER
	additional_items = list(/obj/item/roguegem/green)
	created_item = /obj/item/clothing/ring/emeralds
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/rubys
	name = "银红宝石戒指，另需1颗隆兹石"
	req_bar = /obj/item/ingot/silver
	craftdiff = SKILL_LEVEL_MASTER
	additional_items = list(/obj/item/roguegem/ruby)
	created_item = /obj/item/clothing/ring/rubys
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/topazs
	name = "银黄宝石戒指，另需1颗托珀石"
	req_bar = /obj/item/ingot/silver
	craftdiff = SKILL_LEVEL_MASTER
	additional_items = list(/obj/item/roguegem/yellow)
	created_item = /obj/item/clothing/ring/topazs
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/quartzs
	name = "银布洛兹戒指，另需1颗石英"
	req_bar = /obj/item/ingot/silver
	craftdiff = SKILL_LEVEL_MASTER
	additional_items = list(/obj/item/roguegem/blue)
	created_item = /obj/item/clothing/ring/quartzs
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/sapphires
	name = "银紫宝石戒指，另需1颗蓝晶"
	req_bar = /obj/item/ingot/silver
	craftdiff = SKILL_LEVEL_MASTER
	additional_items = list(/obj/item/roguegem/violet)
	created_item = /obj/item/clothing/ring/sapphires
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/diamonds
	name = "银多佩尔戒指，另需1颗多佩尔石"
	req_bar = /obj/item/ingot/silver
	craftdiff = SKILL_LEVEL_MASTER
	additional_items = list(/obj/item/roguegem/diamond)
	created_item = /obj/item/clothing/ring/diamonds
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/terminus
	name = "“终焉已至”，另需1块金锭、1块钢锭、1颗隆兹石"
	req_bar = /obj/item/ingot/gold
	additional_items = list(/obj/item/ingot/gold, /obj/item/ingot/steel, /obj/item/roguegem/ruby)
	created_item = /obj/item/rogueweapon/sword/long/exe/cloth
	craftdiff = SKILL_LEVEL_MASTER
	appro_skill = /datum/skill/craft/weaponsmithing
	i_type = "Weapons"
	display_category = ITEM_CAT_WEAPONS_SWORDS

/datum/anvil_recipe/valuables/dragon
	name = "龙石戒指 — 秘密配方"
	req_bar = /obj/item/ingot/blacksteel
	hides_from_books = TRUE
	additional_items = list(/obj/item/ingot/gold, /obj/item/roguegem/blue, /obj/item/roguegem/violet, /obj/item/clothing/neck/roguetown/psicross/silver)
	created_item = /obj/item/clothing/ring/dragon_ring
	craftdiff = SKILL_LEVEL_LEGENDARY
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/zcross_iron
	name = "倒置普赛圣十字"
	req_bar = /obj/item/ingot/iron
	created_item = /obj/item/clothing/neck/roguetown/psicross/inhumen
	display_category = ITEM_CAT_VALUABLES_HOLY
	craftdiff = 1

//Ornaments, teapots and jewellery

/datum/anvil_recipe/valuables/goldwork
	abstract_type = /datum/anvil_recipe/valuables/goldwork
	req_bar = /obj/item/ingot/gold
	display_category = ITEM_CAT_DECORATION
	craftdiff = SKILL_LEVEL_EXPERT

/datum/anvil_recipe/valuables/goldwork/volf
	name = "黄金沃尔夫头像，另需1块金锭"
	additional_items = list(/obj/item/ingot/gold)
	created_item = /obj/item/roguestatue/ornament/gold/volf

/datum/anvil_recipe/valuables/goldwork/urn
	name = "黄金瓮，另需1块金锭"
	additional_items = list(/obj/item/ingot/gold)
	created_item = /obj/item/roguestatue/ornament/gold/urn

/datum/anvil_recipe/valuables/goldwork/vasefancy
	name = "华美金花瓶，另需1块金锭"
	additional_items = list(/obj/item/ingot/gold)
	created_item = /obj/item/roguestatue/ornament/gold/vasefancy

/datum/anvil_recipe/valuables/goldwork/vase
	name = "金花瓶"
	created_item = /obj/item/roguestatue/ornament/gold/vase

/datum/anvil_recipe/valuables/goldwork/bust
	name = "黄金半身像"
	created_item = /obj/item/roguestatue/ornament/gold/bust

/datum/anvil_recipe/valuables/goldwork/obelisk
	name = "黄金方尖碑"
	created_item = /obj/item/roguestatue/ornament/gold/obelisk

/datum/anvil_recipe/valuables/goldwork/totem
	name = "黄金图腾"
	created_item = /obj/item/roguestatue/ornament/gold/totem

/datum/anvil_recipe/valuables/goldwork/tablet
	name = "黄金铭板"
	created_item = /obj/item/roguestatue/ornament/gold/tablet

/datum/anvil_recipe/valuables/goldwork/finger
	name = "竖中指的黄金手雕像，另需2块金锭"
	additional_items = list(/obj/item/ingot/gold, /obj/item/ingot/gold)
	created_item = /obj/item/roguestatue/ornament/gold/finger

/datum/anvil_recipe/valuables/goldwork/comb
	name = "金梳 ×2"
	created_item = /obj/item/roguestatue/ornament/gold/comb
	createditem_num = 2

/datum/anvil_recipe/valuables/goldwork/figurine
	name = "黄金人偶 ×2"
	created_item = /obj/item/roguestatue/ornament/gold/figurine
	createditem_num = 2

/datum/anvil_recipe/valuables/goldwork/cameo
	name = "黄金浮雕像 ×2"
	created_item = /obj/item/roguestatue/ornament/gold/cameo
	createditem_num = 2

/datum/anvil_recipe/valuables/goldwork/fish
	name = "黄金鱼形摆件 ×2"
	created_item = /obj/item/roguestatue/ornament/gold/fish
	createditem_num = 2

/datum/anvil_recipe/valuables/goldwork/teapot
	name = "金茶壶"
	created_item = /obj/item/reagent_containers/glass/bucket/pot/teapot/gold

/datum/anvil_recipe/valuables/goldwork/diadem
	name = "金冠冕"
	created_item = /obj/item/clothing/head/roguetown/circlet/diadem_gold
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/goldwork/headdress
	name = "泽纳金币头饰"
	created_item = /obj/item/clothing/head/roguetown/circlet/headdress_gold
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/goldwork/tiara
	name = "华丽金冠"
	created_item = /obj/item/clothing/head/roguetown/circlet/tiara
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/goldwork/tears_amulet
	name = "爱之泪护符，另需1颗多佩尔石"
	additional_items = list(/obj/item/roguegem/diamond)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/gold/tears
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/goldwork/nosechain
	name = "金鼻链 ×2"
	created_item = /obj/item/clothing/mask/rogue/nosechain/gold
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/goldwork/chainveil
	name = "金链面纱"
	created_item = /obj/item/clothing/mask/rogue/chainveil/gold
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/goldwork/bracelets
	name = "金手镯 ×2"
	created_item = /obj/item/clothing/wrists/roguetown/metalbracelet/gold
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/goldwork/amulet
	name = "金护符 ×2"
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/gold
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_HOLY

/datum/anvil_recipe/valuables/goldwork/gem_amulet
	abstract_type = /datum/anvil_recipe/valuables/goldwork/gem_amulet
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/goldwork/gem_amulet/amber
	name = "金琥珀护符，另需1颗琥珀"
	additional_items = list(/obj/item/roguegem/amber)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/gold/gem/amber

/datum/anvil_recipe/valuables/goldwork/gem_amulet/onyxa
	name = "金缟玛瑙护符，另需1颗奥尼克萨"
	additional_items = list(/obj/item/roguegem/onyxa)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/gold/gem/onyxa

/datum/anvil_recipe/valuables/goldwork/gem_amulet/jade
	name = "金玉护符，另需1块玉"
	additional_items = list(/obj/item/roguegem/jade)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/gold/gem/jade

/datum/anvil_recipe/valuables/goldwork/gem_amulet/rose
	name = "金玫瑰石护符，另需1颗玫瑰石"
	additional_items = list(/obj/item/carvedgem/rose/rawrose)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/gold/gem/rose

/datum/anvil_recipe/valuables/goldwork/gem_amulet/shell
	name = "金贝壳护符，另需1片蛤壳"
	additional_items = list(/obj/item/carvedgem/shell/rawshell)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/gold/gem/shell

/datum/anvil_recipe/valuables/goldwork/gem_amulet/coral
	name = "金心石护符，另需1颗心石"
	additional_items = list(/obj/item/roguegem/coral)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/gold/gem/coral

/datum/anvil_recipe/valuables/goldwork/gem_amulet/opal
	name = "金欧泊护符，另需1颗欧泊"
	additional_items = list(/obj/item/roguegem/opal)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/gold/gem/opal

/datum/anvil_recipe/valuables/goldwork/gem_amulet/turq
	name = "金天青石护符，另需1颗蔚青石"
	additional_items = list(/obj/item/roguegem/turq)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/gold/gem/turq

/datum/anvil_recipe/valuables/goldwork/weddingband
	name = "金婚戒 ×2"
	created_item = /obj/item/clothing/ring/band/gold
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/goldwork/circlet
	name = "金色头环"
	created_item = /obj/item/clothing/head/roguetown/circlet
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/goldwork/halfmask
	name = "金色半面具"
	created_item = /obj/item/clothing/mask/rogue/lordmask
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/goldwork/halfmask_left
	name = "金色左半面具"
	created_item = /obj/item/clothing/mask/rogue/lordmask/l
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/silverwork
	abstract_type = /datum/anvil_recipe/valuables/silverwork
	req_bar = /obj/item/ingot/silver
	display_category = ITEM_CAT_DECORATION
	craftdiff = SKILL_LEVEL_EXPERT

/datum/anvil_recipe/valuables/silverwork/volf
	name = "白银沃尔夫头像，另需1块银锭"
	additional_items = list(/obj/item/ingot/silver)
	created_item = /obj/item/roguestatue/ornament/silver/volf

/datum/anvil_recipe/valuables/silverwork/urn
	name = "白银瓮，另需1块银锭"
	additional_items = list(/obj/item/ingot/silver)
	created_item = /obj/item/roguestatue/ornament/silver/urn

/datum/anvil_recipe/valuables/silverwork/vasefancy
	name = "华美银花瓶，另需1块银锭"
	additional_items = list(/obj/item/ingot/silver)
	created_item = /obj/item/roguestatue/ornament/silver/vasefancy

/datum/anvil_recipe/valuables/silverwork/vase
	name = "银花瓶"
	created_item = /obj/item/roguestatue/ornament/silver/vase

/datum/anvil_recipe/valuables/silverwork/bust
	name = "白银半身像"
	created_item = /obj/item/roguestatue/ornament/silver/bust

/datum/anvil_recipe/valuables/silverwork/obelisk
	name = "白银方尖碑"
	created_item = /obj/item/roguestatue/ornament/silver/obelisk

/datum/anvil_recipe/valuables/silverwork/totem
	name = "白银图腾"
	created_item = /obj/item/roguestatue/ornament/silver/totem

/datum/anvil_recipe/valuables/silverwork/tablet
	name = "白银铭板"
	created_item = /obj/item/roguestatue/ornament/silver/tablet

/datum/anvil_recipe/valuables/silverwork/finger
	name = "竖中指的白银手雕像，另需2块银锭"
	additional_items = list(/obj/item/ingot/silver, /obj/item/ingot/silver)
	created_item = /obj/item/roguestatue/ornament/silver/finger

/datum/anvil_recipe/valuables/silverwork/comb
	name = "银梳 ×2"
	created_item = /obj/item/roguestatue/ornament/silver/comb
	createditem_num = 2

/datum/anvil_recipe/valuables/silverwork/figurine
	name = "白银人偶 ×2"
	created_item = /obj/item/roguestatue/ornament/silver/figurine
	createditem_num = 2

/datum/anvil_recipe/valuables/silverwork/cameo
	name = "白银浮雕像 ×2"
	created_item = /obj/item/roguestatue/ornament/silver/cameo
	createditem_num = 2

/datum/anvil_recipe/valuables/silverwork/fish
	name = "白银鱼形摆件 ×2"
	created_item = /obj/item/roguestatue/ornament/silver/fish
	createditem_num = 2

/datum/anvil_recipe/valuables/silverwork/teapot
	name = "银茶壶"
	created_item = /obj/item/reagent_containers/glass/bucket/pot/teapot/silver

/datum/anvil_recipe/valuables/silverwork/diadem
	name = "银冠冕"
	created_item = /obj/item/clothing/head/roguetown/circlet/diadem_silver
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/silverwork/headdress
	name = "兹利夸银币头饰"
	created_item = /obj/item/clothing/head/roguetown/circlet/headdress_silver
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/silverwork/nosechain
	name = "银鼻链 ×2"
	created_item = /obj/item/clothing/mask/rogue/nosechain/silver
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/silverwork/chainveil
	name = "银链面纱"
	created_item = /obj/item/clothing/mask/rogue/chainveil/silver
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/silverwork/monocle
	name = "银单片眼镜 ×2"
	created_item = /obj/item/clothing/mask/rogue/spectacles/monocle
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/silverwork/bracelets
	name = "银手镯 ×2"
	created_item = /obj/item/clothing/wrists/roguetown/metalbracelet/silver
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/silverwork/amulet
	name = "银护符 ×2"
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/silver
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_HOLY

/datum/anvil_recipe/valuables/silverwork/gem_amulet
	abstract_type = /datum/anvil_recipe/valuables/silverwork/gem_amulet
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/silverwork/gem_amulet/amber
	name = "银琥珀护符，另需1颗琥珀"
	additional_items = list(/obj/item/roguegem/amber)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/silver/gem/amber

/datum/anvil_recipe/valuables/silverwork/gem_amulet/onyxa
	name = "银缟玛瑙护符，另需1颗奥尼克萨"
	additional_items = list(/obj/item/roguegem/onyxa)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/silver/gem/onyxa

/datum/anvil_recipe/valuables/silverwork/gem_amulet/jade
	name = "银玉护符，另需1块玉"
	additional_items = list(/obj/item/roguegem/jade)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/silver/gem/jade

/datum/anvil_recipe/valuables/silverwork/gem_amulet/rose
	name = "银玫瑰石护符，另需1颗玫瑰石"
	additional_items = list(/obj/item/carvedgem/rose/rawrose)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/silver/gem/rose

/datum/anvil_recipe/valuables/silverwork/gem_amulet/shell
	name = "银贝壳护符，另需1片蛤壳"
	additional_items = list(/obj/item/carvedgem/shell/rawshell)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/silver/gem/shell

/datum/anvil_recipe/valuables/silverwork/gem_amulet/coral
	name = "银心石护符，另需1颗心石"
	additional_items = list(/obj/item/roguegem/coral)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/silver/gem/coral

/datum/anvil_recipe/valuables/silverwork/gem_amulet/opal
	name = "银欧泊护符，另需1颗欧泊"
	additional_items = list(/obj/item/roguegem/opal)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/silver/gem/opal

/datum/anvil_recipe/valuables/silverwork/gem_amulet/turq
	name = "银天青石护符，另需1颗蔚青石"
	additional_items = list(/obj/item/roguegem/turq)
	created_item = /obj/item/clothing/neck/roguetown/metalamulet/silver/gem/turq

/datum/anvil_recipe/valuables/silverwork/weddingband
	name = "银婚戒 ×2"
	created_item = /obj/item/clothing/ring/band
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/bronzework
	abstract_type = /datum/anvil_recipe/valuables/bronzework
	req_bar = /obj/item/ingot/bronze
	display_category = ITEM_CAT_DECORATION

/datum/anvil_recipe/valuables/bronzework/statue
	name = "青铜雕像"
	created_item = /obj/item/roguestatue/bronze

/datum/anvil_recipe/valuables/bronzework/volf
	name = "青铜沃尔夫头像，另需1块青铜锭"
	additional_items = list(/obj/item/ingot/bronze)
	created_item = /obj/item/roguestatue/ornament/bronze/volf

/datum/anvil_recipe/valuables/bronzework/urn
	name = "青铜瓮，另需1块青铜锭"
	additional_items = list(/obj/item/ingot/bronze)
	created_item = /obj/item/roguestatue/ornament/bronze/urn

/datum/anvil_recipe/valuables/bronzework/vasefancy
	name = "华美青铜花瓶，另需1块青铜锭"
	additional_items = list(/obj/item/ingot/bronze)
	created_item = /obj/item/roguestatue/ornament/bronze/vasefancy

/datum/anvil_recipe/valuables/bronzework/vase
	name = "青铜花瓶"
	created_item = /obj/item/roguestatue/ornament/bronze/vase

/datum/anvil_recipe/valuables/bronzework/bust
	name = "青铜半身像"
	created_item = /obj/item/roguestatue/ornament/bronze/bust

/datum/anvil_recipe/valuables/bronzework/obelisk
	name = "青铜方尖碑"
	created_item = /obj/item/roguestatue/ornament/bronze/obelisk

/datum/anvil_recipe/valuables/bronzework/totem
	name = "青铜图腾"
	created_item = /obj/item/roguestatue/ornament/bronze/totem

/datum/anvil_recipe/valuables/bronzework/tablet
	name = "青铜铭板"
	created_item = /obj/item/roguestatue/ornament/bronze/tablet

/datum/anvil_recipe/valuables/bronzework/comb
	name = "青铜梳 ×2"
	created_item = /obj/item/roguestatue/ornament/bronze/comb
	createditem_num = 2

/datum/anvil_recipe/valuables/bronzework/figurine
	name = "青铜人偶 ×2"
	created_item = /obj/item/roguestatue/ornament/bronze/figurine
	createditem_num = 2

/datum/anvil_recipe/valuables/bronzework/cameo
	name = "青铜浮雕像 ×2"
	created_item = /obj/item/roguestatue/ornament/bronze/cameo
	createditem_num = 2

/datum/anvil_recipe/valuables/bronzework/fish
	name = "青铜鱼形摆件 ×2"
	created_item = /obj/item/roguestatue/ornament/bronze/fish
	createditem_num = 2

/datum/anvil_recipe/valuables/bronzework/teapot
	name = "青铜茶壶"
	created_item = /obj/item/reagent_containers/glass/bucket/pot/teapot/bronze

/datum/anvil_recipe/valuables/bronzework/weddingband
	name = "青铜婚戒 ×2"
	created_item = /obj/item/clothing/ring/band/bronze
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/bronzework/ring
	name = "青铜戒指 ×2"
	created_item = /obj/item/clothing/ring/bronze
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/tin_mask
	name = "装饰用锡面具"
	req_bar = /obj/item/ingot/tin
	created_item = /obj/item/clothing/mask/rogue/facemask/silver/decorative
	display_category = ITEM_CAT_VALUABLES_JEWELLERY

/datum/anvil_recipe/valuables/weddingband_ancient
	name = "远古婚戒 ×2"
	req_bar = /obj/item/ingot/gilbranze
	created_item = /obj/item/clothing/ring/band/ancient
	createditem_num = 2
	display_category = ITEM_CAT_VALUABLES_RINGS

//blacksteel Rings
/datum/anvil_recipe/valuables/emeringbs
	name = "黑钢绿宝石戒指，另需1颗翠晶"
	req_bar = /obj/item/ingot/blacksteel
	additional_items = list(/obj/item/roguegem/green)
	created_item = /obj/item/clothing/ring/emeraldbs
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/rubybs
	name = "黑钢红宝石戒指，另需1颗隆兹石"
	req_bar = /obj/item/ingot/blacksteel
	additional_items = list(/obj/item/roguegem/ruby)
	created_item = /obj/item/clothing/ring/rubybs
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/topazbs
	name = "黑钢黄宝石戒指，另需1颗托珀石"
	req_bar = /obj/item/ingot/blacksteel
	additional_items = list(/obj/item/roguegem/yellow)
	created_item = /obj/item/clothing/ring/topazbs
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/quartzbs
	name = "黑钢布洛兹戒指，另需1颗石英"
	req_bar = /obj/item/ingot/blacksteel
	additional_items = list(/obj/item/roguegem/blue)
	created_item = /obj/item/clothing/ring/quartzbs
	i_type = "Valuables"
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/sapphirebs
	name = "黑钢紫宝石戒指，另需1颗蓝晶"
	req_bar = /obj/item/ingot/blacksteel
	additional_items = list(/obj/item/roguegem/violet)
	created_item = /obj/item/clothing/ring/sapphirebs
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/diamondbs
	name = "黑钢多佩尔戒指，另需1颗多佩尔石"
	req_bar = /obj/item/ingot/blacksteel
	additional_items = list(/obj/item/roguegem/diamond)
	created_item = /obj/item/clothing/ring/diamondbs
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/hope
	name = "全能之戒 — 秘密配方"
	req_bar = /obj/item/ingot/silver
	hides_from_books = TRUE
	additional_items = list(/obj/item/clothing/ring/statgemerald, /obj/item/clothing/ring/statonyx, /obj/item/clothing/ring/statamythortz, /obj/item/clothing/ring/statrontz)
	created_item = /obj/item/clothing/ring/statdorpel
	craftdiff = SKILL_LEVEL_LEGENDARY
	display_category = ITEM_CAT_VALUABLES_RINGS

/datum/anvil_recipe/valuables/anointedberserksword
	name = "受膏狂战士之剑 — 秘密配方"
	req_bar = /obj/item/ingot/component/glutcrystal
	hides_from_books = TRUE
	additional_items = list(/obj/item/rogueweapon/sword/long/exe/berserk)
	created_item = /obj/item/rogueweapon/sword/long/exe/berserk/gnoll
	craftdiff = SKILL_LEVEL_LEGENDARY
	display_category = ITEM_CAT_WEAPONS_SWORDS

/obj/item/rogueweapon/sword/long/exe/berserk/gnoll
	name = "受膏狂战士之剑"
	desc = "一大块粗铁被凿成令人胆寒的巨型砍刀。大多数人根本无力有效挥动如此沉重的刀刃；少数力气足够的人，却能凭它将最强的对手也逼得踉跄后退。 </br>你的心跳与笼罩刀刃的异界气息产生了共鸣。有人正从高处向你微笑，但那绝不是你以为的那一位。"
	max_blade_int = 666

/obj/item/rogueweapon/sword/long/exe/berserk/gnoll/Initialize(mapload)
	. = ..()
	add_filter("shadow_the_hedgehog", 2, list("type" = "outline", "color" = "#8B0000", "alpha" = 188, "size" = 1))

//

/datum/anvil_recipe/valuables/daemonslayer
	name = "\"屠魔者\" — 秘密配方"
	req_bar = /obj/item/ingot/silver
	hides_from_books = TRUE
	additional_items = list(/obj/item/rogueweapon/sword/long/exe/berserk/gnoll, /obj/item/rogueweapon/sword/long/exe/silver, /obj/item/ingot/draconic, /obj/item/ingot/weeping, /obj/item/riddleofsteel)
	created_item = /obj/item/rogueweapon/sword/long/exe/berserk/dragonslayer
	appro_skill = /datum/skill/craft/weaponsmithing
	craftdiff = SKILL_LEVEL_LEGENDARY
	display_category = ITEM_CAT_WEAPONS_SWORDS
