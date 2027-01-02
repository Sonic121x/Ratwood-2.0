// 先加载共用娇小特性，供缩小与巨化的互斥检查使用。
#include "virtues/small_size.dm"
#include "spells/_registry.dm"
#include "spells/action_support.dm"
#include "spells/independent_rewards.dm"
#define Z121_GOLDEN_FINGER_SOURCE "z121_golden_finger"
#include "limit_break.dm"
#include "stat_helpers.dm"
#include "pinyin/search.dm"
#include "pinyin/merchant.dm"
#include "fonts/chat_fonts.dm"
#include "mouse_side_keybindings.dm"
#include "species/construct_skill_core.dm"
#include "weapons/projectile_impact.dm"
#include "spells/patron_symbols.dm"
#include "spells/dream_omens.dm"
#include "spells/upstream_type_bridges.dm"

// 庖厨食典：成品饮食配方、肉类来源、基础食材及获得渠道。
#include "books/cookbook_catalog.dm"
#include "books/cookbook_sources.dm"
#include "books/cookbook.dm"
// 风味美食录：知识门槛、实体半成品与中式烹饪。
#include "food/cuisine_knowledge.dm"
#include "food/cuisine_food.dm"
#include "food/cuisine_preparation.dm"
#include "food/cuisine_recipes.dm"
#include "food/cuisine_board.dm"
#include "food/cuisine_ingredients.dm"
#include "food/cuisine_stockpile.dm"
#include "food/cuisine_expansion.dm"
#include "food/cuisine_sichuan.dm"
#include "food/cuisine_classics.dm"
#include "food/cuisine_feast.dm"
#include "food/cuisine_cooking.dm"
#include "food/cuisine_catalog.dm"
// 神奇餐盘与单人份菜单
#include "food/magic_platter.dm"
#include "food/magic_platter_meals.dm"
#include "food/magic_platter_specials.dm"
#include "food/magic_platter_soups.dm"
// 腔内蒸馏装置：配方、人工器官、工匠台制作及专用胸部手术。
#include "food/internal_distiller_recipes.dm"
#include "food/saigamilk_brewing.dm"
#include "items/internal_distiller.dm"
#include "crafting/internal_distiller.dm"
#include "bootstrap/custom_bootstrap.dm"
#include "job_whitelist/job_whitelist.dm"
#include "job_whitelist/storage.dm"
#include "job_whitelist/groups.dm"
#include "job_whitelist/admin_panel.dm"
#include "job_whitelist/player_display.dm"
#include "bootstrap/preferences_vice_conflicts.dm"
#include "ooc/examine_text.dm"
//鼠木修改 LOOC气泡
#include "ooc/looc_typing_indicator.dm"
#include "jobs/arcane_archer.dm"
#include "jobs/garrison/specialists.dm"
#include "jobs/garrison/vanguard_elite.dm"
#include "jobs/garrison/field_priest.dm"
#include "jobs/garrison/sapper.dm"
#include "jobs/garrison/warmage.dm"
#include "jobs/garrison/janissary.dm"
#include "jobs/auto_fartravel.dm"
#include "jobs/battle_maid.dm"
#define COMSIG_Z121_FULU_RANGED_HIT "z121_fulu_ranged_hit"
#include "qingyun/covenant.dm"
#include "qingyun/spell_visuals.dm"
#include "qingyun/spells.dm"
#include "qingyun/inheritance.dm"
#include "qingyun/cultivation.dm"
#include "qingyun/communion.dm"
#include "qingyun/dialogue.dm"
#include "qingyun/chapters.dm"
#include "qingyun/arts.dm"
#include "qingyun/formation.dm"
#include "qingyun/trials.dm"
#include "qingyun/prologue.dm"
#include "qingyun/calamity.dm"
#include "qingyun/recovery.dm"
#include "qingyun/dragon_attacks.dm"
#include "jobs/musketeer.dm"
#include "jobs/otavan_musketeer.dm"
#include "jobs/war_shaman.dm"
#include "spells/admin/admin_spells.dm"
#include "spells/admin/admin_learning.dm"
#include "spells/druid/wildshape_dragon.dm"
#include "spells/druid/goodberry.dm"
#include "rites/behelit.dm"
#include "rites/hawk_band.dm"
#include "rites/hawk_event.dm"
#include "rites/hawk_outfits.dm"
#include "rites/hawk_migrants.dm"
#include "rites/hawk_legacy.dm"
#include "rites/hawk_recruits.dm"
#include "rites/hawk_eclipse.dm"
#include "spells/arcane/anti_spoil.dm"
#include "spells/arcane/aphrodisiac_spell.dm"
#include "spells/arcane/group_buffs.dm"
#include "spells/arcane/shrink.dm"
#include "spells/arcane/group_mindlink.dm"
#include "spells/arcane/group_mindlink_invitation.dm"
#include "spells/arcane/group_mindlink_vision.dm"
#include "spells/arcane/group_mindlink_senses.dm"
#include "spells/arcane/arcane_archery.dm"
#include "spells/arcane/clearwater_spring.dm"
#include "spells/arcane/cleaning.dm"
#include "spells/arcane/dash.dm"
#include "spells/arcane/find_familiar.dm"
#include "spells/arcane/harmless_dismemberment.dm"
#include "spells/arcane/harmless_head.dm"
#include "spells/arcane/harmless_head_equipment.dm"
#include "spells/arcane/harmless_head_appearance.dm"
#include "spells/arcane/heal_pristine.dm"
#include "spells/arcane/illusory_attire.dm"
#include "spells/arcane/illusory_food.dm"
#include "spells/arcane/insight_all_things.dm"
#include "spells/arcane/legilimency.dm"
#include "spells/arcane/locate_person.dm"
#include "spells/arcane/minor_aspects.dm"
#include "spells/arcane/magic_satiety.dm"
#include "spells/arcane/mini_magic_missile.dm"
#include "spells/arcane/moonlight_greatsword_spells.dm"
#include "spells/arcane/pain.dm"
#include "spells/arcane/portal_spell.dm"
#include "spells/arcane/restore_pristine.dm"
#include "spells/arcane/sensory_sharing.dm"
#include "spells/arcane/small_bet.dm"
#include "spells/arcane/spatial_aspect.dm"
#include "spells/arcane/spatial_barrier_wall.dm"
#include "spells/arcane/spatial_barrier_protection.dm"
#include "spells/fulu/inscription.dm"
#include "spells/fulu/paper.dm"
#include "spells/fulu/wards.dm"
#include "spells/fulu/strikes.dm"
#include "spells/fulu/flying_weapon.dm"
#include "spells/arcane/storage_spell.dm"
#include "spells/arcane/projection_spell.dm"
#include "spells/arcane/summon_magic_bedroll.dm"
#include "spells/arcane/thermal_balance.dm"
#include "spells/arcane/thousand_arrows.dm"
// 自定义 T3 法术：掌控天时（晴 / 雨 / 雾 / 雪），仅调用主线 SSParticleWeather 接口
#include "spells/arcane/weather_control.dm"
#include "spells/arcane/xylix_laughter.dm"
#include "spells/arcane/xray_vision.dm"
#include "spells/arcane/yixinghuanying.dm"
#include "crafting/moonlight_greatsword_recipes.dm"
#include "crafting/blood_tonic_recipe.dm"
// 自定义炼金配方：催乳剂（骨头x2+玻璃瓶x1+水50+牛奶10 → 装满50单位催乳剂的玻璃瓶，需炼金2级）
#include "crafting/lactation_enhancer_recipe.dm"
// 把催乳剂成品瓶加入浴场商贩机 BRASSFACE 的售货清单（Drugs 分类）
#include "crafting/lactation_enhancer_merchant.dm"
#include "alchemy/blood_tonic_reagent.dm"
// 催乳剂试剂与成品瓶定义（加速泌乳恢复）
#include "alchemy/lactation_enhancer_reagent.dm"
// 自定义精炼药剂框架：精炼炼药锅 /obj/machinery/light/rogue/cauldron/refining(覆盖 process())。
// 仍用【原版炼金材料的气味积分】选出配方家族，再由【液体底料(单一/复合)】决定产物：清水→回退原版
// 普通药水；特殊底料→精炼出新药。配方用数据 /datum/alch_refining_formula 描述(base_recipe 现成配方
// + required_base 现成液体 + output_reagents 新药)，未来扩展不新增任何材料。含暖心酒剂/温酒/克林卡特/
// 隐身药水/驱兽药水等示例(均按"气味等级"触发)及成品试剂，并提供精炼锅合成配方。
// ★酒基设定★：底料含任意酒类的配方，其成品为"酒基药剂"，喝下会像喝酒一样醉酒；酒劲＝【酒底酒精含量
// (=酒劲×酒在底料中的占比)】+【少量技能加成】并封顶；写入成品试剂 data 随装瓶保留；继承 ethanol/refined_potion。
// Custom medicine-refining framework: a cauldron subtype whose brew reads the LIQUID BASE
// (single/composite) alongside the original materials' scent to produce new potions.
// ★文件组织★：先加载【框架核心】，再逐一加载【每味药水各自的文件】(alchemy/refining_potions/)，最后加载配方书接入。
// 新增药水：在 refining_potions/ 下新建一个文件并在此 #include 即可。
#include "alchemy/refining_framework.dm"
// —— 每味精炼药水各占一个文件(成品试剂 + 配方)——
#include "alchemy/refining_potions/heart_tonic.dm"			// 暖心酒剂 (mood + alcohol)
#include "alchemy/refining_potions/warm_wine.dm"			// 温酒 (cold immunity + alcohol)
#include "alchemy/refining_potions/klinkat.dm"				// 克林卡特 (crit immunity + alcohol)
#include "alchemy/refining_potions/invisibility.dm"			// 隐身药水 (invisibility)
#include "alchemy/refining_potions/monster_repel.dm"		// 驱兽药水 (no ambush spawns)
#include "alchemy/refining_potions/universal_repair.dm"		// 万能修复溶剂 (object repair on splash)
#include "alchemy/refining_potions/gender_swap.dm"			// 变性药水 (gender swap + organ chooser)
#include "alchemy/refining_potions/aphrodisiac.dm"			// 媚药 (forced estrus, ERP-gated)
#include "alchemy/refining_potions/vigor_potion.dm"			// 精力药剂 (limitless energy / endless ejaculation, ERP-gated)
#include "alchemy/refining_potions/abstinence_potion.dm"		// 禁欲药水 (forced chastity: blocked climax, herb-based)
#include "alchemy/refining_potions/enlargement_potion.dm"		// 丰盈药水 (temporarily enlarges sexual organs)
#include "alchemy/refining_potions/anticorruption.dm"		// 防腐药水 (splash: food never rots / corpse preserved)
#include "alchemy/refining_potions/hardened_potion.dm"		// 硬化药剂 (take 20% less brute damage for the duration)
// 抗火药水：气味"火焰"(5级) + 水70/魔力药水30；炼金4级(专家)；产出30单位。
// 药效期间免疫一切火焰/烧伤伤害(TRAIT_NOFIRE：不被点燃、不受任何烧伤)，3秒消化1单位(≈1.5分钟)。
// Fire Resistance potion: "flame" scent (lvl5) + 70 water/30 mana potion; alchemy lvl4 (Expert); 30u output; completes fire immunity (TRAIT_NOFIRE).
#include "alchemy/refining_potions/fire_resistance.dm"		// 抗火药水 (complete fire/burn immunity for the duration)
// 迷药：气味"平静"(5级) + 水70/毒药30；炼金4级(专家)；产出30单位。
// 饮后立即强制昏睡(ignore_canstun 无视盔甲/TRAIT_SLEEPIMMUNE等一切睡眠免疫)，6秒消化1单位(≈3分钟)。
// Knockout Potion: "calm" scent (lvl5) + 70 water/30 berrypoison; alchemy lvl4 (Expert); 30u output; forces sleep ignoring all sleep immunity.
#include "alchemy/refining_potions/knockout_potion.dm"		// 迷药 (forced sleep that bypasses armor/trait sleep immunity)
// 变换药水：气味"力量"(5级) + 水70/魔力药水30；炼金5级(大师)；产出30单位。
// 饮后随机变成一种野生动物(猫/鹿兔/蝙蝠/狼/羚鹿/熊)，复用 wildshape 系统，6秒消化1单位(≈3分钟)；代谢完毕恢复人形。
// Polymorph Potion: "strength" scent (lvl5) + 70 water/30 mana potion; alchemy lvl5 (Master); 30u output; randomly transforms into a wild animal via wildshape.
#include "alchemy/refining_potions/polymorph_potion.dm"		// 变换药水 (random wildshape: cat/cabbit/bat/volf/saiga/bear)
// 防蚂蟥药水：气味"死亡"(5级) + 水70/普通毒药30；炼金3级(熟练)；产出50单位。
// 药效期间主动剥离饮用者身上"正在吸血"的水蛭(脱离肢体即停止吸血)，等效"水蛭咬不动你"；并挂 TRAIT_ANTILEECH 状态钩子。
// Anti-leech potion: "death" scent (lvl5) + 70 water/30 common poison; alchemy lvl3; 50u output.
#include "alchemy/refining_potions/anti_leech.dm"			// 防蚂蟥药水 (leeches won't bite for the duration)
// 身体再生药剂：气味"潮湿的苔藓"(5级,未占用) + 水50/强效生命30/强效耐力30；炼金5级(大师)；产出30单位。
// 饮用并消化满10单位后，一次性再生所有已失去的四肢(手臂/腿)。
// Bodily Regeneration potion: "damp moss" scent (lvl5, unused) + 50 water/30 great-life/30 great-endurance; alchemy lvl5 (Master); 30u output; regrows lost limbs after digesting >=10u.
#include "alchemy/refining_potions/bodily_regeneration.dm"	// 身体再生药剂 (regrows lost limbs)
// 复原药剂：气味"毁灭"(5级) + 水70/强效魔力药水30；炼金5级(大师)；产出30单位。
// 泼洒>=10单位到一件物品上，逆向查出"合成/锻造它的配方"(菜单合成 /datum/crafting_recipe 与铁砧锻造
// /datum/anvil_recipe 两套体系)，按其原料清单在原地还原出全部合成原料后销毁原物；无配方的物品不予分解。
// Restorative potion: "doom" scent (lvl5) + 70 water/30 great-mana-potion; alchemy lvl5 (Master); 30u output.
// Splashing >=10u onto an item reverse-looks-up its recipe across BOTH the menu crafting system
// (/datum/crafting_recipe reqs) AND the anvil forging system (/datum/anvil_recipe req_bar/blade + additional_items),
// spawns those materials on the floor, then deletes the item. Items with no recipe are left untouched.
#include "alchemy/refining_potions/restorative_potion.dm"	// 复原药剂 (splash: item -> raw materials)
// 荧光药水：气味"威仪"(5级,未占用,=抗火药剂fire_potion之smells_like，由太阳尘+地狱尘各3点凑成6点) +
// 水70/魔力药水30；炼金2级(学徒)；产出50单位。饮后自体持续发光，光强(半径+强度)与体内残留药量正相关，
// 每30秒消化1单位；发光经 mob_light(duration=0 永久光源) 实现，每代谢拍按 volume 用 set_light_range_power_color 动态刷新。
// Luminescent potion: "majesty" scent (lvl5, unused, = fire_potion's smells_like; solardust 3 + infernaldust 3 = 6pts)
// + 70 water/30 mana potion; alchemy lvl2 (Apprentice); 50u output; emits a continuous glow whose range+power scale
// with the remaining volume in-body; 30s per unit; glow via mob_light(duration=0) live-updated each metabolize tick.
#include "alchemy/refining_potions/luminescent_potion.dm"	// 荧光药水 (self-glow scaling with remaining volume)
// 愚人药水：气味"水"(5级,未占用,=锐思药剂int_potion之smells_like，由水之精质+原初精质各3点凑成6点) +
// 板油(leaf lard)60；炼金3级(熟练)；产出30单位。饮后一段时间内智力-8、胡言乱语(★仍能说话★：不移除任何语言，
// 只【追加】失语症aphasia并把默认发声语言切到它——话语被旁人听成随机音节的胡言，与中文/英文输入无关)、并因
// 【非酒精】的混乱(confused随机乱走)+间歇眩晕Dizzy/抽搐Jitter而步履失控(★不使用drunkenness，因本药非酒★)。
// 效果由减益状态 /datum/status_effect/debuff/idiot_potion 承载，随药剂代谢生命周期施加/刷新/解除；30秒消化1单位。
// Idiot potion: "water" scent (lvl5, unused, = int_potion's smells_like; waterdust 3 + runedust 3 = 6pts)
// + 60 leaf lard (tallow); alchemy lvl3 (Journeyman); 30u output; for a while: INT -8; garbled speech WITHOUT muting
// (keep all languages, ADD aphasia + force it as spoken language → listeners hear gibberish, works for CJK input);
// uncontrolled staggering via NON-ALCOHOL confused + periodic Dizzy/Jitter (no drunkenness — this is not alcohol); 30s per unit.
#include "alchemy/refining_potions/idiot_potion.dm"		// 愚人药水 (INT -8 + non-muting garbled speech + non-alcohol staggering)
// 虚弱药水：气味"缓慢的微风"(5级,未占用,=耐力毒药stam_poison之smells_like，由蒲公英3点+聚合草2点凑成5点) +
// 板油(leaf lard)60；炼金3级(熟练)；产出30单位。饮后一段时间内力量-8(四肢发软、气力尽失)；30秒消化1单位。
// 效果由减益状态 /datum/status_effect/debuff/weakness_potion 承载，随药剂代谢生命周期施加/刷新/解除。
// Potion of Weakness: "slow breeze" scent (lvl5, unused, = stam_poison's smells_like; taraxacum 3 + symphitum 2 = 5)
// + 60 leaf lard (tallow); alchemy lvl3 (Journeyman); 30u output; for a while: STR -8 (sapped strength); 30s per unit.
#include "alchemy/refining_potions/weakness_potion.dm"		// 虚弱药水 (STR -8 for the duration)
// 气化之躯仅供管理员调用，保留原有雾态效果。
#include "alchemy/refining_potions/gasification_body.dm"
// 停滞药水：五点停滞空气气息，水五十与普通耐力药水五十，专家级炼金，产出三十单位。
#include "alchemy/refining_potions/stasis_potion.dm"
// 麻痹毒药：气味"恐惧"(5级,未占用,=强效魔力灵药big_mana_potion之smells_like，由纯净精质3点+金粉3点凑成6点) +
// 水50/板油20/毒药30；炼金4级(专家)；产出30单位；6秒消化1单位(≈3分钟)。饮后依【体质】分档麻痹：
// 体质18-20仅舌麻失语(TRAIT_MUTE)；14-17加手臂发麻、无法拾取/使用物品(监听COMSIG_MOB_CLICKON取消一切点击)；
// ≤13周身发麻当场瘫倒、不能移动/说话/做任何事(Paralyze瘫痪 + TRAIT_MUTE/TRAIT_EMOTEMUTE/TRAIT_SPELLCOCKBLOCK)。
// Paralytic Poison: "fear" scent (lvl5, unused, = big_mana_potion's smells_like; magicdust 3 + golddust 3 = 6) +
// 50 water/20 tallow/30 berrypoison; alchemy lvl4 (Expert); 30u output; 6s per unit (~3 min). Numbs the drinker by
// CONSTITUTION tier: CON 18-20 = tongue only (TRAIT_MUTE, can't speak); 14-17 = arms also numb (cancels all clicks via
// COMSIG_MOB_CLICKON, can't pick up/use items); <=13 = whole-body collapse (Paralyze + MUTE/EMOTEMUTE/SPELLCOCKBLOCK: can't move/speak/act).
#include "alchemy/refining_potions/paralytic_poison.dm"	// 麻痹毒药 (constitution-tiered paralysis: mute / can't use hands / full collapse)
// 怠惰药水：气味"清新的空气"(5级,未占用,=疾行药水spd_potion之smells_like，由风之精质3点+小米草3点凑成6点) +
// 水50/板油20/毒药30；炼金5级(大师)；产出30单位；9秒消化1单位(≈4.5分钟)。饮后其间：(A)每次主动动作(攻击/拾取/
// 使用/点选施法等一切鼠标点击)有40%几率被"懒掉"——动作整单取消(监听COMSIG_MOB_CLICKON掷骰后返回取消标记)，并嘟囔
// 一句懒话；(B)移动变慢(add_movespeed_modifier常驻);(C)一切读条动作变慢(physiology.do_after_speed*=1.5,人类);
// (D)若一段时间什么都不做(不移动/不点击)则缓慢回复伤势并补充饥渴(heal_overall_damage+adjust_nutrition/hydration,
// 一动即打断)。键盘移动不被拦截(只是变慢)。
// Potion of Sloth: "fresh air" scent (lvl5, unused, = spd_potion's smells_like; airdust 3 + euphrasia 3 = 6) +
// 50 water/20 tallow/30 berrypoison; alchemy lvl5 (Master); 30u output; 9s per unit (~4.5 min). While digesting:
// (A) every active click-action has a 40% chance to be skipped (cancel via COMSIG_MOB_CLICKON roll) + a lazy mutter;
// (B) movement slowed (movespeed modifier); (C) all progress-bar/do_after actions slowed (physiology.do_after_speed);
// (D) staying idle (no move/click) for a while slowly heals injuries & refills food/water (broken by any activity).
#include "alchemy/refining_potions/sloth_potion.dm"		// 怠惰药水 (skip actions + slow move/do_after; idle-rest regen)
// 把精炼配方接入原版炼金指南"炼金秘要"——新增"精炼药剂"分类并渲染各配方详情(覆盖其 New/分类/详情 过程)。
// Surfaces the refining formulas inside the vanilla alchemy guide under a "精炼药剂" (Refined Potions) category.
#include "alchemy/refining_guide.dm"
#include "items/magic_bedroll.dm"
#include "items/dice_game_cleanup.dm"
#include "items/endless_pots.dm"
#include "items/goldface_supply_packs.dm"
#include "items/notorious_bounty_warning.dm"
#include "items/teleport_stone.dm"
// 自定义药水成品瓶：为 modular_z121 各自定义炼金药水（精力/暖心/温酒/克林卡特/驱兽/隐身/飞行/
// 万能修复/变性/媚药）补一个"预装 50 单位该药水的玻璃瓶物品"，使其能作为即用消耗品在商店兑换。
// Pre-filled bottles for the module's custom potions, so they can be sold as ready-to-use consumables.
#include "items/custom_potion_bottles.dm"
// 自定义物品：贤者之石（Philosopher's Stone）——炼金终极造物，一件手持道具驱动三种奇迹：
// ①点石成金（点击石头→金矿石，无冷却）；②净水嬗变（点击含水容器→任选一种主线炼金药水，冷却3分钟）；
// ③凭空造物（对自身使用→按名称搜索并创造价值>1的物品，冷却时间与其价值正相关）。仅调用主线现成
// 类型/接口（rogueore/gold、/datum/reagents、/datum/alch_cauldron_recipe、sellprice），不改动模块外文件。
// Custom item: Philosopher's Stone — three alchemical miracles from one held tool:
// (1) stone->gold ore (no cooldown), (2) water-in-container -> any vanilla alchemy potion (3-min cooldown),
// (3) create an item from nothing, searched by name, value>1 only, cooldown scaling with the item's value.
#include "items/philosophers_stone.dm"
#include "items/void_cube.dm"
#include "items/mahjong/mahjong.dm"
#include "items/board_games/board_games.dm"
#include "items/five_finger_fillet/five_finger_fillet.dm"
#include "items/xinyi_firecrackers/xinyi_firecrackers.dm"
#include "items/xinyi_firecrackers/xinyi_firework.dm"
#include "crafting/void_cube_recipe.dm"
// 飞天扫帚：手持右键起飞/落地，骑乘贴图与物品图标见 modular_z121/icon/。
#include "items/flying_broom.dm"
// 载人束带：每条独占一处，四足角色可另选腹下。
#define SLING_FRONT "front"
#define SLING_BACK "back"
#define SLING_BELLY "belly"
#include "items/carry_sling.dm"
#include "items/carry_sling_compat.dm"
#include "datum/carry_sling.dm"
#include "datum/carry_sling_restrictions.dm"
#include "datum/carry_sling_casts.dm"
#include "datum/carry_sling_verbs.dm"
#include "datum/carry_sling_vision.dm"
#include "spells/ravox_sling.dm"
#include "sex/carry_sling_actions.dm"
#include "crafting/carry_sling.dm"
#undef SLING_FRONT
#undef SLING_BACK
#undef SLING_BELLY
// 记忆之吻：手持点击铭刻他人气息，独处时重温记忆与感受（ERP 饰品）
#include "items/memory_kiss_token.dm"
// 记忆之吻制作配方：炼金台，宝石x1 + 水50 → 记忆之吻，炼金1级
#include "crafting/memory_kiss_token_recipe.dm"
// 玩家切换战斗模式时的附近音效与头顶浮字。
#include "combat/combat_readiness.dm"
#include "combat/defense_bonuses.dm"
#include "weapons/alpha_crystals.dm"
#include "weapons/alpha_rifle.dm"
#include "weapons/alpha_calibration.dm"
#include "jobs/arcane_gunner.dm"
#include "crafting/artificer_permissions.dm"
#include "weapons/magical_archery.dm"
#include "weapons/magic_bow_catalog.dm"
#include "weapons/magic_bow_hunts.dm"
#include "weapons/magic_bow_effects.dm"
#include "weapons/magic_bow_status.dm"
#include "weapons/magic_bow_adjustment.dm"
#include "weapons/moonlight_greatsword.dm"
#include "weapons/diamond_sword.dm"
#include "weapons/blacksteel_weapons.dm"
#include "weapons/blacksteel_scabbards.dm"
#include "crafting/blacksteel_weapons.dm"
#include "admin/adminspell.dm"
#include "admin/bless.dm"
#include "admin/grandcaster.dm"
#include "admin/god.dm"
#include "admin/golden_finger.dm"
#include "admin/golden_finger_organs.dm"
#include "admin/cleanup_world.dm"
#include "admin/integrated_commands.dm"
//鼠木编辑 - 治疗面板模块加载
#include "admin/heal_panel.dm"
//鼠木编辑 - 治疗面板模块加载结束
// 自定义特质：超级受虐狂，保留受虐狂效果，将流血与剧痛转为正面心情。
#include "quirks/super_masochist.dm"
#include "quirks/crimson_invocations.dm"
#include "quirks/crimson_rites.dm"
#include "quirks/crimson_code.dm"
#include "quirks/casting_circle.dm"
#include "quirks/red_eyes.dm"
#include "quirks/speech_habit.dm"
#include "quirks/sleep_talk_history.dm"
#include "quirks/sleep_talk.dm"
// 化身博士：怪癖与征召、体征变化、旁观人格和交接。
#include "quirks/jekyll_hyde.dm"
#include "quirks/jekyll_hyde_appearance.dm"
#include "quirks/jekyll_hyde_form.dm"
#include "quirks/jekyll_hyde_seat.dm"
#include "quirks/jekyll_hyde_session.dm"
#include "quirks/jekyll_hyde_chat.dm"
#include "quirks/jekyll_hyde_shift.dm"
#include "quirks/jekyll_hyde_protection.dm"
// 自定义美德：魅魔血脉（限女性身体、消耗 24 凯旋点；获得 魅魔血脉/美貌/传奇情人 三特性。
// 每当被内射：随机获得 12 分钟"餍足"（对应属性 +1）+ 随餍足数量递增的心情；对方获得 4 分钟
// "魅魔之吻"（心情'与魅魔交合' + 力量-1/耐力-1）；对方处于该状态时再次内射不会餍足。
// 隐藏：被内射满 100 次进化为魅魔女王，意志 +2、耐力 +2）
// Custom virtue: Succubus Bloodline (female-only, 24 TRIUMPH; grants succubus bloodline + Beauty +
// Legendary Lover. On being creampied: random 12-min "Satisfaction" (matching stat +1) + mood scaling
// with satisfaction count; the partner gets a 4-min "Bite of Succubus" (mood + STR/CON -1) which also
// gates re-satisfaction. Hidden: 100 internal shots evolves into the Succubus Queen, WIL +2 / CON +2)
#include "virtues/succubus_bloodline.dm"
// 自定义美德：生命潜能（仅限血肉之躯、消耗 16 凯旋点；濒死时 10% 概率进入 3 分钟"濒死爆发"：
// 立即止血并恢复一半外伤、无痛、无限耐力，力量/速度/感知/意志各 +2；结束后强制沉睡 10 分钟）
// Custom virtue: Life Potential (flesh-and-blood only, costs 16 TRIUMPH; on near-death a 10% chance
// to enter a 3-minute "burst": instant clotting + half-heal, no pain, infinite stamina,
// STR/SPD/PER/WIL +2; forced 10-minute sleep when it ends)
#include "virtues/life_potential.dm"
// 自定义美德：远古造物（仅限金属构装体获取）（消耗 18 凯旋点；授予【亘古长存】特性：
// 智力 +1、意志 +1、识字 +3（上限 6）、工匠系列全部技能 +3（上限 6）并将工匠系列等级上限提升到 6；
// 非金属构装体领取时退还点数并不生效）
// Custom virtue: Ancient Creation (Metal Construct race only; costs 18 TRIUMPH; grants the
// "Ancient existence" trait: INT +1, WIL +1, Literacy +3 (cap 6), the whole Craftsman series +3
// (cap 6) and raises the Craftsman series' level cap to 6; non-construct takers are refunded and get nothing)
#include "virtues/ancient_creation.dm"
#include "vices/appearance_reset.dm"
// 自定义恶习：洁癖（被动）；当身上有污渍（赤手沾血 / 身上附着可清理污物）时，
// 持续触发心情变差（压力事件）并施加意志 -2 减益；把身体清洗干净即可解除
// Custom vice: Neat Freak (passive); while the body is stained (bloody hands /
// cleanable filth on the body) it continuously worsens mood (stress event) and
// applies a Willpower -2 debuff; washing the body clean removes the penalties
#include "vices/neat_freak.dm"
// 自定义恶习：病娇（入场后 24 分钟内指定眼前玩家，超时随机指定）；选定后习得专属【病娇寻人术】并加入熟人名单；
// 分离、珍藏与嫉妒影响执念。久别重逢时可能紧抱心上人，嫉妒失控时优先扑向情敌。
// 专属寻人术只定位最初的爱慕对象，无需同意，且不受其生死或在线状态限制。
#include "vices/yandere.dm"
#include "vices/yandere_events.dm"
#include "vices/yandere_keepsakes.dm"
#include "vices/yandere_effects.dm"
#include "vices/yandere_outbursts.dm"
// 自定义恶习：脸盲症（被动）；授予【面孔失认 TRAIT_PROSOPAGNOSIA】特性，使患者查看任何人时
// 其姓名都被打码为"陌生人"（看谁都是陌生人）；并周期性清空 mind.known_people（面孔记忆库），
// 使其无论见过多少次都记不住别人的脸/认不出人。移除恶习时收回该特性。
// Custom vice: Facial Blindness (passive); grants the TRAIT_PROSOPAGNOSIA trait so every face the
// afflicted examines shows up as an "unknown" stranger, and periodically wipes mind.known_people
// (the face-memory registry) so they can never remember or recognize anyone. Removing the vice
// takes the trait back.
#include "vices/facial_blindness.dm"
// 自定义恶习：涨奶（成瘾类）；持续泌乳每 40 分钟胀满一次，到点未挤奶即胸口胀痛、心情变差
// （意志 -1、速度 -1）；用吸奶器/挤进容器/被人吸出使奶量下降即可满足成瘾、解除惩罚并重新计时。
// 无乳房者不生效。
// Custom vice: Milk Engorgement (addiction); lactation engorges the breasts every 40 minutes.
// If unsated, they ache and mood drops (Willpower -1, Speed -1); milking in any way (milk_stored
// decreasing) calls sate_addiction, clearing the penalties and restarting the timer.
#include "vices/engorged_breasts.dm"
// 自定义美德：天才（任何年龄可选、消耗 11 凯旋点）；授予【天才】特性：
// 所获得的一切技能经验放大到 300%（经验倍率 ×3），任何技能都"一学就会"，学得远比常人迅速。
// Custom virtue: Genius (any age, costs 11 TRIUMPH); grants the "Genius" trait:
// all gained skill experience is multiplied to 300% (×3), learning any skill far faster than normal.
#include "virtues/genius.dm"
// 自定义美德：畸变变种（仅限血肉之躯、消耗 6 凯旋点）；授予【畸变变种】特性：
// 每天夜晚在剧烈疼痛中随机切换成另一个【血肉之躯】的种族（绝不变成构造体/史莱姆/亡魂等非血肉种族），
// 换种族经 set_species 完成，由引擎一并清除上一个种族赋予的特性与能力。
// Custom virtue: Distortion Variant (flesh-and-blood only, costs 6 TRIUMPH); grants the "Distortion
// Variant" trait: every night the body is painfully reshaped into another flesh-and-blood race at random
// (never a construct/ooze/undead); the swap goes through set_species so the engine clears the previous
// race's traits and abilities as part of the change.
#include "virtues/distortion_variant.dm"
// 按账号赠礼：唯一的登录派发器（统一持有 human/Login() 覆写，逐一调用各账号赠礼 proc）
#include "account_perks/account_perks.dm"
// 按账号赠礼：账号 Sonic121 进入游戏即自动获得自定义特性【温暖力场】（向周围玩家持续散发情绪增益）
#include "account_perks/warm_power_field.dm"
#include "account_perks/avaliraim_dragon/_load.dm"
#include "species/wide_tails.dm"
#include "species/hair.dm"
#include "species/accessory_gradients.dm"
// 自定义种族：暗影裔（Shadekin），从 S.P.L.U.R.T-Station-13 移植。栖身阴影的人形兽族，
// 三段变异体色 + 兽尾兽耳兽口鼻，天生【暗视】（发光眼夜视），+1 感知 / +1 速度；
// 并实装其签名能力【暗影穿行】：化作黑烟瞬移到一片处于阴影中的地块。
// Custom species: Shadekin, ported from S.P.L.U.R.T-Station-13. A shadow-dwelling anthro humanoid with
// 3-tone mutant coloring + anthro tail/ears/snout, innate TRAIT_DARKVISION (glowing-eye night vision),
// +1 PER / +1 SPD; plus its signature ability "Shadow Step" (blink into a shadowed tile).
#include "species/harpy_tailmaw.dm"
#include "species/harpy_foot_skin.dm"
#include "species/avali/_load.dm"
#include "species/shadekin.dm"
#include "species/shadekin_shadow_step.dm"
// 暗影裔贴图接入：把移植自 SPLURT 的尾巴/耳朵贴图登记为 Ratwood 原生精灵配件 + 自定义项。
// Shadekin texture wiring: register the SPLURT-ported tail/ears textures as native Ratwood
// sprite accessories + customizer choices.
#include "species/shadekin_sprites.dm"
// 暗影裔职业准入修复：运行时把暗影裔注入所有"允许野民"的职业/进阶职业 allowed_races，
// 修复"该种族无法选择任何职业"的 Bug（由 custom_bootstrap 在子系统初始化后调用）。
// Shadekin job-access fix: at runtime, inject Shadekin into every job/advclass that already allows
// Wild-Kin, fixing the "can't choose any profession" bug (invoked from custom_bootstrap post-init).
#include "jobs/shadekin_job_access.dm"
// 暗影裔装备准入修复：运行时把暗影裔注入所有"允许野民"的衣物 allowed_race 共享列表，
// 修复"该种族无法穿戴许多装备"的 Bug（由 custom_bootstrap 调用，仅依赖编译期类型信息）。
// Shadekin equipment-access fix: at runtime, inject Shadekin into the shared allowed_race list of every
// clothing type that already allows Wild-Kin, fixing the "can't wear many items" bug.
#include "species/shadekin_equipment_access.dm"
#include "datum/loadout.dm"//添加新的开局物品选项
#include "datum/legacy_loadout_paths.dm"
#include "datum/legacy_trait_ids.dm"
#include "datum/decree_year.dm"
#include "datum/color_picker.dm"
#include "vices/grayscale.dm"
// 腹内法术适配须先于蛇腹者的施法拦截加载。
#include "quirks/serpent_belly_spell_adapters.dm"
// 蛇腹者美德及专属吞入、吐出能力。
#include "quirks/serpent_belly.dm"
// 管理员通过 VV 调整角色冷却倍率与物品属性加成。
#include "admin/custom_spell_cooldown.dm"
#include "admin/antagonist/config.dm"
#include "admin/antagonist/devotion.dm"
#include "admin/antagonist/targets.dm"
#include "admin/antagonist/faction.dm"
#include "admin/antagonist/rites.dm"
#include "admin/antagonist/panel.dm"
#include "admin/nests/config.dm"
#include "admin/nests/spawner.dm"
#include "admin/nests/panel.dm"
#include "admin/reagent_spawner/catalog.dm"
#include "admin/reagent_spawner/panel.dm"
#include "items/custom_stat_bonuses.dm"
// 技能排序：同步调整能力栏顺序与数字快捷键对应位置。
#include "ic/skill_sort.dm"
// 七罪七德：日常机制、角色进度与现有事件适配。
#include "ethos/definitions.dm"
#include "ethos/acquisition.dm"
#include "ethos/effects.dm"
#include "ethos/state.dm"
#include "ethos/hooks.dm"
#include "ethos/preferences.dm"
#include "ethos/experience.dm"
#include "Translation/Translation_load.dm"
#include "guide_browser/guide_catalog.dm"
#include "guide_browser/guide_browser.dm"
#include "guide_browser/guide_catalog_admin.dm"
#include "weapons/gunfire_collapse.dm"
// 枪火击溃，未来作为boss掉落物
#include "weapons/rabbit_watch.dm"
// 兔子怀表，用来组合枪火击溃，作为弹匣，boss掉落物
#include "kaiser_wilhelm/fortress.dm"
#include "spells/casting_factors_catalog.dm"
#include "spells/casting_factors.dm"
#include "virtues/metamagic.dm"
#include "spells/arcane/explosion.dm"
// 爆裂魔法
#include "items/clothing/head/hats.dm"
#include "items/clothing/iron_chain_coif.dm"
#include "items/clothing/arcane_capes.dm"
#include "crafting/arcane_capes.dm"
#include "weapons/holy_grenade.dm"
// 乳穴（Milk hole）ERP 动作：角色拥有乳房器官且双方开启 extreme_erp 时，ERP 面板新增
// 插入/双屌/骑乘/手指/自慰/吸吮/强制插入等动作。动作由 typesof(/datum/sex_action) 自动注册。
#include "sex/breast_hole_actions.dm"
// 乳穴 × 玩具/尾口互动：手持或腰带假阳具插入乳穴、尾巴插入乳穴、尾口吸吮乳穴。
#include "sex/breast_hole_toys.dm"
#include "sex/breast_hole_tailmaw.dm"
#include "emote/emote.dm"
#include "spells/timestop.dm"
//时间暂停魔法
#include "stands/stand.dm"
#include "stands/the_world.dm"
#include "stands/awakening.dm"
#include "noc_eye/catalog.dm"
#include "noc_eye/samples.dm"
#include "noc_eye/circle.dm"
#include "noc_eye/learning.dm"
#include "noc_eye/waterskins.dm"
#include "spells/arcane/star_creation/_star.dm"
#include "rts/commander.dm"
#include "rts/input.dm"
#include "rts/units.dm"
#include "rts/structures.dm"
#include "admin/game_panel/catalog.dm"
#include "admin/game_panel/spawn.dm"
#include "admin/game_panel/panel.dm"
#include "admin/game_panel/input.dm"
#include "admin/ai_fight_picker.dm"
#include "admin/ai_fight_controls.dm"
#include "admin/ai_fight_toolbar.dm"
#define COMSIG_Z121_WEAPON_TELEGRAPH "z121_weapon_telegraph"
#include "admin/ai_fight.dm"
#include "admin/ai_fight_vision.dm"
#include "admin/ai_fight_hearing.dm"
#include "admin/ai_fight_vision_records.dm"
#include "admin/ai_fight_warning_memory.dm"
#include "admin/ai_fight_grip.dm"
#include "admin/ai_fight_weapon_switch.dm"
#include "admin/ai_fight_disarm.dm"
#include "admin/ai_fight_openings.dm"
#include "admin/ai_fight_counter_windows.dm"
#include "admin/ai_fight_outcomes.dm"
#include "admin/ai_fight_feedback.dm"
#include "admin/ai_fight_armor_feedback.dm"
#include "admin/ai_fight_recap.dm"
#include "admin/ai_fight_tactics.dm"
#include "admin/ai_fight_specials.dm"
#include "admin/ai_fight_attack_modes.dm"
#include "admin/ai_fight_feint.dm"
#include "admin/ai_fight_offhand.dm"
#include "admin/ai_fight_grapple.dm"
#include "admin/ai_fight_guard.dm"
#include "admin/ai_fight_shield.dm"
#include "admin/ai_fight_chase.dm"
#include "admin/ai_fight_evasion.dm"
#include "admin/ai_fight_warning_recap.dm"
#include "admin/ai_fight_spell_hazards.dm"
#include "admin/ai_fight_spell_recap.dm"
#include "admin/ai_fight_spell_fields.dm"
#include "admin/ai_fight_spell_ink.dm"
#include "admin/ai_fight_spell_effects.dm"
#include "admin/ai_fight_spell_soul.dm"
#include "admin/ai_fight_spell_delays.dm"
#include "admin/ai_fight_spell_patterns.dm"
#include "admin/ai_fight_spell_casts.dm"
#include "admin/ai_fight_spell_defense.dm"
#include "admin/ai_fight_spell_artifacts.dm"
#undef COMSIG_Z121_SPLASH_WARNING
#include "admin/ai_fight_spell_zones.dm"
#include "admin/ai_fight_spell_projectiles.dm"
#include "admin/ai_fight_ranged.dm"
#include "admin/ai_fight_ranged_position.dm"
#include "admin/ai_fight_ranged_receipts.dm"
#include "admin/ai_fight_ranged_recap.dm"
#include "admin/ai_fight_sweep.dm"
#include "admin/ai_practice_input.dm"
#include "admin/ai_enlighten.dm"
#include "admin/ai_practice_config.dm"
#include "admin/ai_practice.dm"
#include "admin/ai_practice_round.dm"
#include "combat/dummy_armor.dm"
#include "combat/dummy_styles.dm"
#include "combat/dummy_config.dm"
#include "combat/dummy_mirror_equipment.dm"
#include "combat/dummy_mirror.dm"
#include "combat/dummy_difficulty.dm"
#include "combat/combat_dummy.dm"
#include "combat/dummy_round.dm"
#include "combat/dummy_score.dm"
#include "combat/dummy_records_config.dm"
#include "combat/dummy_records_metrics.dm"
#include "combat/dummy_records.dm"
#include "admin/dummy_records_panel.dm"
#include "combat/dummy_safety.dm"
#include "combat/dummy_wounds.dm"
#include "combat/dummy_condition.dm"
#undef COMSIG_Z121_WEAPON_TELEGRAPH
// 鼠木修改：自定义职业名称
#include "admin/custom_role_title.dm"
// 鼠木修改：自定义职业名称结束
#include "steward_fiscal.dm"
// 王座大巫妖：原实体接入、战场、受击与仇恨、战斗技能和护卫。
#include "bosses/lich/config.dm"
#include "bosses/lich/lich.dm"
#include "bosses/lich/controller.dm"
#include "bosses/lich/enrage.dm"
#include "bosses/lich/arena.dm"
#include "bosses/lich/participants.dm"
#include "bosses/lich/cleanup.dm"
#include "bosses/lich/targeting.dm"
#include "bosses/lich/damage.dm"
#include "bosses/lich/defense.dm"
#include "bosses/lich/movement.dm"
#include "bosses/lich/patrol.dm"
#include "bosses/lich/spells.dm"
#include "bosses/lich/dark_sun.dm"
#include "bosses/lich/life_theft.dm"
#include "bosses/lich/patterns.dm"
#include "bosses/lich/formations.dm"
#include "bosses/lich/pillars.dm"
#include "bosses/lich/assault.dm"
#include "bosses/lich/hexes.dm"
#include "bosses/lich/afflictions.dm"
#include "bosses/lich/bloodblade.dm"
#include "bosses/lich/domain.dm"
#include "bosses/lich/casting.dm"
#include "bosses/lich/maladies.dm"
#include "bosses/lich/barriers.dm"
#include "bosses/lich/visuals.dm"
#include "bosses/lich/effects.dm"
#include "bosses/lich/summons.dm"
#include "bosses/lich/elite.dm"
#include "bosses/lich/royal_guard.dm"
#include "bosses/lich/reinforcements.dm"
#include "bosses/lich/echoes.dm"
#include "bosses/lich/allies.dm"
#include "weapons/lichstaff.dm"
#include "bosses/lich/staff_spell.dm"
#include "bosses/lich/staff_soul.dm"

#include "maps/jagged_jaw/adjustment.dm"
#include "maps/jagged_jaw/terrain.dm"
#include "maps/jagged_jaw/objects.dm"
#include "maps/jagged_jaw/access.dm"
#include "maps/jagged_jaw/housing.dm"
#include "maps/jagged_jaw/outposts.dm"
#include "maps/jagged_jaw/outpost_access.dm"
#include "maps/dungeon/room.dm"
#include "maps/dungeon/puzzles.dm"
#include "maps/dungeon/guards.dm"
#include "maps/dungeon/bosses.dm"
#include "maps/dungeon/encounters.dm"
#include "maps/dungeon/templates.dm"

#include "wild_ambush/_load.dm"
#include "questing/hell/_load.dm"

#include "inland/surface.dm"
#include "inland/edges.dm"
#include "ocean/ocean.dm"
#include "inland/water.dm"
#include "inland/fixtures.dm"
#include "molten/pools.dm"

// OOC 百科读取已经注册的烹饪、炼金、工艺和角色资料。
#include "encyclopedia/index.dm"
#include "food/cuisine_encyclopedia.dm"
#include "encyclopedia/alchemy.dm"
#include "encyclopedia/artificer.dm"
#include "encyclopedia/characters.dm"
#include "encyclopedia/customization.dm"
#include "encyclopedia/medical.dm"

// 时空冒险者
#include "spells/chronomancy/core.dm"
#include "spells/chronomancy/field.dm"
#include "spells/chronomancy/warden.dm"
#include "spells/chronomancy/mage.dm"
#include "spells/chronomancy/material.dm"
#include "spells/chronomancy/mines.dm"
#include "spells/chronomancy/attunement.dm"
#include "spells/chronomancy/archery.dm"
#include "spells/chronomancy/examine.dm"
#include "spells/chronomancy/hunt.dm"
#include "spells/chronomancy/hunt_ui.dm"
#include "spells/chronomancy/armory.dm"
#include "spells/chronomancy/requisition.dm"
#include "spells/chronomancy/trials.dm"
#include "spells/chronomancy/hunt_encounter.dm"
#include "spells/chronomancy/hunt_story.dm"
#include "spells/chronomancy/hunt_enemies.dm"
#include "spells/chronomancy/hunt_attacks.dm"
#include "jobs/chronomancy.dm"
#include "spells/chronomancy/sanctum_alternate.dm"
