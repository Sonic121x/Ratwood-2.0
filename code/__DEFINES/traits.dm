#define SIGNAL_ADDTRAIT(trait_ref) ("addtrait " + trait_ref)
#define SIGNAL_REMOVETRAIT(trait_ref) ("removetrait " + trait_ref)

// ROGUETRAITS (description when rmb skills button)
#define TRAIT_WEBWALK "网行者"
#define TRAIT_NOSTINK "死鼻"
#define TRAIT_REDOLENT "体味浓重"
#define TRAIT_ZJUMP "高跃"
#define TRAIT_JESTERPHOBIA "弄臣恐惧症"
#define TRAIT_XENOPHOBIC "仇外"
#define TRAIT_TOLERANT "宽容"
#define TRAIT_LEAPER "跃袭者"
#define TRAIT_NUTCRACKER "碎卵者"
#define TRAIT_SEEPRICES "熟练鉴价师"
#define TRAIT_SEEPRICES_SHITTY "鉴价师"
#define TRAIT_VAMPBITE "吸血之咬"
#define TRAIT_STRONGBITE "强力啃咬"
#define TRAIT_STRONGKICK "强力飞踢"
#define TRAIT_NOBLE "贵胄血统"
#define TRAIT_DEFILED_NOBLE "枯竭贵胄血脉"
#define TRAIT_DISGRACED_NOBLE "昔日贵胄血脉"
#define TRAIT_ASSASSIN_TARGET "死亡标记"
#define TRAIT_GNOLL_HUNTED "豺狼人追猎"
#define TRAIT_EMPATH "共情者"
/// Royal Taster councillor and Seneschal. Tasting anything that holds a poison gives a warning.
#define TRAIT_DISCERNING_PALATE "Discerning Palate"
#define TRAIT_EXPLOSIVE_SUPPLY "爆炸物补给"
#define TRAIT_DRUG_SUPPLY "药品补给"
#define TRAIT_BOMBER_EXPERT "爆炸物专家"
#define TRAIT_DUSTRUNNER "沙尘奔行者"
#define TRAIT_BREADY "临战就绪"
#define TRAIT_ARMOUR_LIKED "合身护甲"
#define TRAIT_ARMOUR_DISLIKED "不合身护甲"
#define TRAIT_FENCERDEXTERITY "击剑手敏捷"
#define TRAIT_MAGEDEXTERITY "法师敏捷"
#define TRAIT_MEDIUMARMOR "锁甲训练"
#define TRAIT_HEAVYARMOR "板甲训练"
#define TRAIT_DODGEEXPERT "闪避专家"
#define TRAIT_MAGEARMOR "魔法障壁"
/// 深藏不露：可举起或放下架势。授予此项，切勿直接授予 TRAIT_GUARD_RAISED
#define TRAIT_DECEIVING_MEEKNESS "伪弱藏锋"
/// 当前已举起架势。仅由“深藏不露”的切换添加，参见 TRAIT_DECEIVING_MEEKNESS
#define TRAIT_GUARD_RAISED "架势已举起"
/// 被“深藏不露”的匿名开关隐藏的身份特征
#define TRAIT_ANONYMOUS "匿名"
#define TRAIT_CRITICAL_RESISTANCE "重创抗性"
#define TRAIT_CRIT_THRESHOLD "NPC Respect Crit Threshold"
#define TRAIT_JOURNEYS_END "旅程终点"
/// Source-scoped pressure from an intact rescue cocoon; never changes wound data.
#define TRAIT_SILK_COMPRESSION "silk_compression"

#define TRAIT_BLOOD_RESISTANCE "血稠" //50% less bleeding
#define TRAIT_RAGE "狂怒"
#define TRAIT_IRONMAN "Construct" // basically rotman but not really, used for diff flavor of some things
#define TRAIT_CRITICAL_WEAKNESS "重创弱性"
#define TRAIT_SHATTER_WEAKNESS "脆裂之躯"
#define TRAIT_DNR "生存之祸"
#define TRAIT_MANIAC_AWOKEN "觉醒"
#define TRAIT_NALEDI "纳莱迪情结"
#define TRAIT_SKILLBLESSED "技艺受祝"
#define TRAIT_LONGSWORDSMAN "长剑大师"
#define TRAIT_SABRIST "军刀名家"
#define TRAIT_BARBARICFIGHTER "蛮战士"
#define TRAIT_HONORBOUND "Honorbound Tattoos"
#define TRAIT_INFINITE_STAMINA "不知疲倦" //for ai
#define TRAIT_NUDIST "裸体主义者" //you can't wear most clothes
#define TRAIT_CYCLOPS_LEFT "独眼（左）" //poked left eye
#define TRAIT_CYCLOPS_RIGHT "独眼（右）" //poked right eye
#define TRAIT_INHUMEN_ANATOMY "异民解剖结构" //can't wear hats and shoes
#define TRAIT_NASTY_EATER "异民消化" //can eat rotten food, organs, poison berries, and drink murky water
#define TRAIT_WILD_EATER "兽性消化" //can eat raw and rotten food and drink murky water
/// can eat raw and uncooked food, not rotten, not organs, not murky water, etcetera
#define TRAIT_RAW_EATER "生食"
/// lets you cook spider meat as if you were a drow
#define TRAIT_UNDERDARK_CHEF "幽暗地域厨师"
/// lets you cut pretzels from butterdough as if you were a dwarf
#define TRAIT_DWARVEN_CHEF "矮人厨师"
/// lets you see noble gossip
#define TRAIT_GOSSIPER "八卦者"
#define INSPIRING_MUSICIAN "激昂乐师" // unlocks bardic inspiration stuff
#define TRAIT_NOFALLDAMAGE1 "坠落减伤"
#define TRAIT_NOFALLDAMAGE2 "坠落免疫"
/// Trait given only temporarily to prevent being able to Z fall (at all)
#define TRAIT_PREVENT_Z_FALL "阻止Z轴坠落" // DO NOT GIVE THIS UNDER NORMAL CIRCUMSTANCES
#define TRAIT_MISSING_NOSE "失鼻" //halved stamina regeneration
#define TRAIT_OVERWEIGHT "臃肿"
#define TRAIT_DISFIGURED "毁容"
#define TRAIT_SPELLCOCKBLOCK "咒缚" //prevents spellcasting
#define TRAIT_ANTIMAGIC	"反魔"
#define TRAIT_ANTISCRYING "蔽视"
#define TRAIT_SHOCKIMMUNE "抗电"
#define TRAIT_PACIFISM	"不杀生"
#define TRAIT_LUX_FREAK "灵辉畸变" // absolver and stigmata only. Dont give it to people unless they can freely manipulate lux of others (absolver, stigmata and gods so far)
#define TRAIT_NOSLEEP "致命失眠"
#define TRAIT_FASTSLEEP "速眠者"
#define TRAIT_BLOODBOUND "血缚"
#define TRAIT_MONSTROUS "怪物化"
#define TRAIT_LUX_RIPPED "灵辉撕裂"
#define TRAIT_GOODLOVER "传奇情人"
#define TRAIT_SEEDKNOW "识种者"
#define TRAIT_SQUIRE_REPAIR "侍从技艺"
#define TRAIT_TRAINED_SMITH "受训铁匠"
#define TRAIT_KAZENGUNITE_SMITH "风郡锻艺"
#define TRAIT_CAUTIOUS_FISHER "谨慎渔夫"
#define TRAIT_POLYTHEIST "多神信徒"
#define TRAIT_MONOTHEIST "一神信徒"
#define TRAIT_GUARDSMAN "警觉卫兵"
#define TRAIT_TAVERN_FIGHTER "酒馆斗士"
#define TRAIT_BATHHOUSE_DANCER "浴场舞者"
#define TRAIT_FROZEN_STAMINA "冻结体力"
#define TRAIT_WOODSMAN "老练林人"
#define TRAIT_LAMIAN_TAIL "拉弥亚尾"
#define TRAIT_DUNGEONMASTER "冷酷狱卒"
#define TRAIT_DEATHBARGAIN "死亡契约" // Used by UNDERMAIDEN'S BARGAIN
#define TRAIT_RITUALIST "仪式师"  // Allows use of ritual chalk
#define TRAIT_INQUISITION "奥塔万信徒"
#define TRAIT_CLERGY "Clergy of the Azurian Church"
//Edge case Factionals
#define TRAIT_UNCONVERTIBLE "Unconvertible" //patron-change related, unconvertable.
#define TRAIT_RECENT_CONVERT "Recent Convert"
//Deadites - Handles self healing + Examines + Combat/Mobility Shutdowns
#define TRAIT_DEADITE "Deadite"
#define TRAIT_WEAPONLESS "戒武誓约"//used by disciples to lock pure unarmed combat while allowing tool use.
#define TRAIT_GOODTRAINER "良师"
#define TRAIT_BADTRAINER "拙师"
#define TRAIT_OUTDOORSMAN "野外行家"
#define TRAIT_WILDERNESSGUIDE "荒野向导"
#define TRAIT_SEA_DRINKER "深海之民"
/// Won't be frozen when swimming in water
#define TRAIT_WATERLOVING "亲水"
#define TRAIT_BOGWALKER "沼行者"
#define TRAIT_STUDENT		"学生"
#define TRAIT_INTELLECTUAL "学识者"
#define TRAIT_GRAVEROBBER "老练盗墓贼"
#define TRAIT_PURITAN "奥塔万使徒"
#define TRAIT_PURITAN_ADVENTURER "审讯者"
#define TRAIT_HEARTFELT "赤心"
#define TRAIT_MIRROR_MAGIC "镜像魔法"
#define TRAIT_WITCH "他们惧我，但他们需要我。"
#define TRAIT_INFINITE_ENERGY "无尽精力" //infinite fatigue (blue bar) but not infinite stamina
#define TRAIT_PERMAMUTE "永恒缄默"
#define TRAIT_EXCOMMUNICATED "逐出教门"
#define TRAIT_HERESIARCH "禁忌知识"//Church curse protection. Stronger heretic spires. Heretic conversion handling.
#define TRAIT_DREAMWALKER "梦行者"
#define TRAIT_PONYGIRL_RIDEABLE "坐骑" //riding
#define TRAIT_BLACKLEG	"黑腿" //Rig coin flips and dice. Fluvian exclusive.
#define TRAIT_BEWINGED "有翼" // gives u +1 to jump. I like to add & remove this via organ.
#define TRAIT_OVIPOSITOR "产卵"
#define TRAIT_DEATHBYSNUSNU "床榻摧折者" //What do you think? Pelvis crushing and increased pain.
#define TRAIT_HUMEN_INGENUITY "人类巧思"//25% cheaper sleep levels.
#define TRAIT_JACKOFALLTRADES "万事通"	//Reduces skill up cost
#define TRAIT_HELLSPAWN "地狱后裔"//15% chance to avoid ignition.
#define TRAIT_WING_BOUND "缚翼者"//Welcome back, OldAcrobat. Offbalance (12s) and stun(2s) from falling 1Z, but no damage.
#define TRAIT_DWARF_REPAIR "矮人工艺"//Squire Repair, but very slightly worse. Only for needle / hammer.
#define TRAIT_DRUNK_HEALING "酒疗"//Having anything with booze power of 25 or more in your system slowly heals you.
#define TRAIT_SIMPLESPEECH "简语" // Can only say the 1000 most common English-language words; other words get modified
#define TRAIT_BLOODPOOL_BORN "血池所生"
#define TRAIT_ROYALSERVANT "家臣见闻" // Let's you see the keep inhabitants liked/hated food/drink
#define TRAIT_WAGES_SUSPENDED "停发薪资" //Stops nerve master daily pay for this guy
#define TRAIT_SCALEARMOR "风蚀鳞甲"//Mage armor, refluffed to scales.
#define TRAIT_HEMOPHAGE "噬血者"//You can drink blood for heals, but normal food and water makes you ill. Shitty vampire.
#define TRAIT_THINBLOOD "Thinblood"
#define TRAIT_BAOTHA_FERTILITY_BOON "巴奥莎的塑孕印记" //Able to be impregnated, has permanent womb tattoo and stronger version of nympho vice
// chastity traits are defined in chastity_core.dm since they're pretty specific and it's easier to keep them there, but here are the trait defines for them:
#define TRAIT_CHASTITY_FULL "贞洁带" //Prevents most penetrative sexual activity. Given by chastity belt.
#define TRAIT_CHASTITY_CAGE "贞洁笼" //Prevents most penis action sexual activity. Given by chastity cage.
#define TRAIT_CHASTITY_PENIS_BLOCKED "阴茎封护"
#define TRAIT_CHASTITY_VAGINA_BLOCKED "阴道封护"
#define TRAIT_CHASTITY_ANAL "肛门护板" //Prevents penetrative anal sex. Given by a chastity device with an anal shield.
#define TRAIT_CHASTITY_SPIKED "私处尖刺" // Causes discomfort during arousal.
#define TRAIT_CHASTITY_LOCKED "上锁贞洁装置" // Prevents removal of the chastity device.
#define TRAIT_EXTREME_TEMPERATURE_IMMUNE "极端温度免疫" //immunitty to heatstroke and frostbite without damage reduction
#define TRAIT_COMPLIANT "顺从" //forced to be compliant
#define TRAIT_MARTIAL_PROWESS "武术精通" //allows mastering weapon skills
#define TRAIT_SELF_AWARE "自知" //Absolver/Stigmata trait that allows them to self-diagnose and get full damage numbers.
#define TRAIT_DEADITE_RESISTANCE "死疫抗性"
#define TRAIT_COLD_RESISTANCE "寒冷抗性"
#define TRAIT_HEAT_RESISTANCE "炎热抗性"
#define TRAIT_STEPPE_RIDER "草原骑手"
#define TRAIT_HEARTY_DRINKER "豪饮者"
#define TRAIT_BATTLE_CRY "战吼"
#define TRAIT_METICULOUS "一丝不苟"
#define TRAIT_SLOW_METABOLISM "代谢迟缓"
#define TRAIT_GOLD_AFFINITY "黄金亲和"
#define TRAIT_WATCHFUL "警觉"
#define TRAIT_LOCAL_KNOWLEDGE "本地通"
#define TRAIT_SOFT_FOOTED "轻足"
#define TRAIT_LIGHT_SENSITIVITY "光敏感"
#define TRAIT_ANCESTOR_GUARDIAN "先祖守护"
#define TRAIT_SCOMGNET_AUTHORIZED "SCOMgnet 授权" //If the inquisitor deems someone worthy of their communications.

//travel zone traits
#define TRAIT_BANDITCAMP "banditcamp"
#define TRAIT_DUNGEONMASTER_LABOR_CAMP "dungeonmasterlaborcamp"
#define TRAIT_VAMPMANSION "vampiremansion"
#define TRAIT_ZURCH 	"隐匿居所" //allows entry to Wretch Camp
#define TRAIT_LICHLAIR "lichlair" //Access to the lich's lair on the CentCom Z level.

//Hearthstone port (Tracking)
#define TRAIT_PERFECT_TRACKER "猎踪大师" //Will always find any tracks and analyzes them perfectly.
#define TRAIT_ZIZOSIGHT "齐佐的赐福" // I can see just a bit more clearly in darkness.
#define TRAIT_NOCSIGHT "诺克的赐福" // I can see just a bit more clearly in darkness.
#define TRAIT_DEATHSIGHT "帷幕后低语" // Is notified when a player character dies, but not told exactly where or how.
//Hearthstone/Azure end.

// ROGUEspecialTRAITS (description when rmb skills button)
#define TRAIT_CIVILIZEDBARBARIAN "拳斗专家"
#define TRAIT_COMICSANS "惹人生厌的脸"
#define TRAIT_WATERBREATHING "水下呼吸"
#define TRAIT_INK_AFFINITY "Paint Affinity"
#define TRAIT_BLEED_PAINT "Paint Blood"
#define TRAIT_DREAM_FRAGMENTS "Dream Fragments"
#define TRAIT_INFUSION "Pylon Infusion"
#define TRAIT_POSSESSED "Possessed"
//Undivided
#define TRAIT_UNDIVIDED "The Ten Undivided"

// PATRON GOD TRAITS
#define TRAIT_ROT_EATER "佩斯特拉的赐福" //can eat rotten food
#define TRAIT_ORGAN_EATER "格拉加尔的赐福" //can eat organs
#define TRAIT_KNEESTINGER_IMMUNITY "登多尔的赐福"
/// Gained when you become soulbound to a tree
#define TRAIT_DENDOR_SOULBOUND "登多尔缚魂"
#define TRAIT_SOUL_EXAMINE "内克拉的赐福" //can check bodies to see if they have departed
#define TRAIT_CRACKHEAD "巴奥莎的赐福" //will never overdose
#define TRAIT_CHOSEN "阿斯特拉塔之选"
#define TRAIT_ABYSSOR_SWIM "阿比索尔的赐福" //less base fatigue drain when swimming
#define TRAIT_XYLIX "赛利克斯的赐福" //secret thieves cant language
#define TRAIT_XYLIX_DEVOTEE "赛利克斯命织者" // fate-weaving and luck-based bonuses
#define TRAIT_FORGEBLESSED "玛勒姆的赐福" //Reduces the fatigue cost of smithing a bit.
#define TRAIT_APRICITY	"暖阳恩沐" //Decreased stamina regen time during "day" and less so during night
#define TRAIT_SHARPER_BLADES "利刃常锋" //Weapons lose less blade integrity
#define TRAIT_JUSTICARSIGHT "拉沃克斯之赐" //Allows seeing bounties and crimes when examining outlaws.
#define TRAIT_EXTEROCEPTION	"外感" //See others' hunger and thirst; pairs well with empath.
#define TRAIT_BETTER_SLEEP	"优眠" //Recover more energy (blue bar) when sleeping
#define TRAIT_LEECHIMMUNE "拒蛭" //leeches wont attach in bog squares + dendor boon.
#define TRAIT_LONGSTRIDER "长足者"
#define TRAIT_VOTARY "圣座信徒"
#define TRAIT_HOLYWARRIOR "圣战士"
#define TRAIT_PSYDONIAN_GRIT "普赛顿坚毅" // Pain Tolerance. Through faith, ENDURE.
#define TRAIT_PSYDONITE "普赛顿信徒的虔诚" // Anti-Miracles on a selective basis, anastasis / cure rot still apply.
#define TRAIT_BLACKBAGGER "缉拿技法" // Capable of using Garrotes and Blackbags. Apprehension techniques.
#define TRAIT_RESONANCE "共鸣施法者"//Casting miracles will buff nearby miraclists. Or, would, had I finished it. Instead it applies fortify in an AoE. - Carl
/// Snowflake trait given to Eoran's wearing their bud
#define TRAIT_EORAN_CONTENTED "伊欧拉之安"

// PATRON GOD CURSES

#define TRAIT_CURSE "诅咒" //source
#define TRAIT_CURSE_ASTRATA "阿斯特拉塔的诅咒" //Cannot sleep and burn up in sunlight
#define TRAIT_CURSE_NOC "诺克的诅咒" //Cannot use magic and burn up in moonlight
#define TRAIT_CURSE_DENDOR "登多尔的诅咒"//It will do something once I decide what that will be
#define TRAIT_CURSE_ABYSSOR "阿比索尔的诅咒" //fears the water and cannot open sleep menu
#define TRAIT_CURSE_RAVOX "拉沃克斯的诅咒" // effect same as -2 (-40% parry -40% dodge -40% accuracy) to all weapon skills
#define TRAIT_CURSE_NECRA "内克拉的诅咒" //critical weakness and CON nuke
#define TRAIT_CURSE_XYLIX "赛利克斯的诅咒" //no fortune
#define TRAIT_CURSE_PESTRA "佩斯特拉的诅咒" //less stamina, cannot run and missing nose
#define TRAIT_CURSE_MALUM "玛勒姆的诅咒" //cannot craft or use smith hammer or level skills in sleep menu
#define TRAIT_CURSE_EORA "伊欧拉的诅咒" //world is ugly
#define TRAIT_CURSE_RESIST "诅咒抗性" //Some folk with a tendency to get cursed are resistant

// ASCENDANT CULTIST TRAITS (all of them recognize each other)
#define TRAIT_COMMIE "马西奥斯的赐福" //recognized by bandits as an ally
#define TRAIT_CABAL "密会中人" //Zizo cultists recognize each other too
#define TRAIT_HORDE "受膏者" //Graggarites also recognize each other
#define TRAIT_DEPRAVED "堕落者" //Baothans also recognize each other
#define TRAIT_MATTHIOS_EYES	"马西奥斯之眼" //Examine to see the most expensive item someone has (Replaces shitty-appraisal)
#define TRAIT_GILDED_SIGHT "gilded_sight"
#define TRAIT_SILENT_LOCKPICK "silent_lockpick"
//The Archdevil, Vheslyn, The Leviathan, The Earth Mover
#define TRAIT_UNFORGIVABLE "Unforgivable" //Handles Vheslynite gibbing, miracle backfires, confession/conversion killing, etc.

//ASCENDANT GOD CURSES

#define TRAIT_CURSE_ZIZO "齐佐的诅咒" //int nuke and no magic
#define TRAIT_CURSE_GRAGGAR "格拉加尔的诅咒" //str nuke, inhumen anatomy and disfigurment
#define TRAIT_CURSE_MATTHIOS "马西奥斯的诅咒" //lck nuke and clumsy
#define TRAIT_CURSE_BAOTHA "巴奥莎的诅咒" //nudist

// Generic
#define TRAIT_BASHDOORS "破门者"
#define TRAIT_NOMOOD "无情绪"
#define TRAIT_DETACHED "疏离"
#define TRAIT_BAD_MOOD "坏心情"
#define TRAIT_NIGHT_OWL "夜猫子"
#define TRAIT_BEAUTIFUL "美貌"
/// lesser version of beautiful
#define TRAIT_PRETTY "清秀"
#define TRAIT_UNSETTLING "令人不安"
#define TRAIT_SCARRED "伤痕累累"
#define TRAIT_SIMPLE_WOUNDS "simple_wounds"
#define TRAIT_VAMP_DREAMS "vamp_dreams"
#define TRAIT_LIMPDICK "阳痿"
/// This body has a massive pintle: bought with triumphs at spawn (TRAIT_GENERIC) or free as a gnoll species trait. Re-applied whenever a Large pintle is inserted.
#define TRAIT_MASSIVE_PINTLE "巨根"
#define TRAIT_SEXPASS "sexpass"
#define TRAIT_STEELHEARTED "铁心" //no bad mood from dismembering or seeing this
#define TRAIT_IWASREVIVED "iwasrevived" //prevents PQ gain from reviving the same person twice
#define TRAIT_IWASUNZOMBIFIED "iwasunzombified" //prevents PQ gain from curing a zombie twice
#define TRAIT_IWASHAUNTED "iwashaunted" //prevents spawning a haunt from a decapitated body twice
#define TRAIT_PSYCHOSIS "精神错乱" //replaces all ambience with creepy shit
#define TRAIT_FRESHSPAWN "新刷出" //marker on freshly-spawned ambush/quest mobs; set for 60s after spawn, never read - inert marker matching AP
#define TRAIT_SCREENSHAKE "震颤" //screen will always be shaking, you cannot stop it
#define TRAIT_NORUN "腐朽之躯"
#define TRAIT_PUNISHMENT_CURSE "惩戒诅咒"
#define TRAIT_LEPROSY "麻风病"
#define TRAIT_NUDE_SLEEPER "裸睡者"
#define TRAIT_LOOSE_STRAPS "绑带松脱"
#define TRAIT_WEAK_HEART "Weak Heart"
#define TRAIT_SILVER_BLESSED "银圣眷者"
#define TRAIT_UNLYCKERABLE "莱克免疫"
#define TRAIT_OUTLANDER "外乡人"
#define TRAIT_OUTLAW "法外之徒"
#define TRAIT_ALDERMAN "议会参事"
#define TRAIT_ALDERMAN_CENSURED "议会谴责"
#define TRAIT_ARREARS "拖欠税款" // poll-tax defaulter (POLL_TAX_DEBT_DAYS_TO_DEBTOR+ days owed) — cleared when the debt is paid
#define TRAIT_DEBTOR "债务人" // generic loan defaulter — always applied alongside a faction-specific trait
#define TRAIT_DEBTOR_CROWN "王权债务人"
#define TRAIT_DEBTOR_CHURCH "教会债务人"
#define TRAIT_DEBTOR_MERCHANT "商人行会债务人"
#define TRAIT_DEBTOR_BATHHOUSE "浴场债务人"
#define TRAIT_AGENT_MERCHANT "商人行会代理人"
#define TRAIT_AGENT_BATHHOUSE "浴场代理人"
#define TRAIT_AGENT_CHURCH "教会恩主"
#define TRAIT_OWNED_SLAVE "所属奴隶"
#define TRAIT_KNOWNCRIMINAL "著名罪犯"
#define TRAIT_BIGGUY "大块头"
#define TRAIT_RESIDENT "居民"
#define TRAIT_COUNTERCOUNTERSPELL "反反制咒"
#define TRAIT_UNSEEMLY "丑陋"
#define TRAIT_HERETIC_SEER "异端识者"
#define TRAIT_DUALWIELDER "双持者"
#define TRAIT_SENTINELOFWITS "智卫"
#define TRAIT_KEENEARS "灵敏耳朵"
#define TRAIT_CICERONE "酒饮行家"
#define TRAIT_EASYDISMEMBER	"易肢解"
#define TRAIT_HARDDISMEMBER	"难肢解"
#define TRAIT_EASYDECAPITATION "易斩首"
#define TRAIT_NOPAIN	"无痛"
#define TRAIT_NOPAINSTUN	"坚忍"
// Bypass failure chances for the delimb paincrit roll
#define TRAIT_NUMBED_LIMBS	"肢体麻木"
#define TRAIT_NOBREATH	"无息"
#define TRAIT_TOXIMMUNE	"毒素免疫"
#define TRAIT_GRABIMMUNE "势不可挡"
//Magic Related
#define TRAIT_ARCYNE "Arcyne Training" //enables full-mage interactions
#define TRAIT_LEYLINE_ATTUNEMENT "Leyline Attunement" //enables echanting
#define TRAIT_LEYLINE_EXPERTISE "Leyline Expertise" // gives more leyline charges
#define TRAIT_ROTMAN "腐人"
#define TRAIT_ZOMBIE_IMMUNE "尸鬼疫免疫" //immune to deadite infection
//Dusting/Respawn related
#define TRAIT_DUSTABLE "Dustable"
#define TRAIT_DUST_DELETE_GEAR "Dust Delete Gear"
#define TRAIT_NOHUNGER	"无饥"
#define TRAIT_DARKVISION "暗视"
#define TRAIT_NITEVISION "Nitevision"
#define TRAIT_NOCSHADES "诺克之影"
#define TRAIT_SANDSTORMED "沙暴缠身"
#define TRAIT_LIGHT_STEP	"轻步"
#define TRAIT_AZURENATIVE "谷地本地人"
#define TRAIT_SLEUTH	"追缉者"
#define TRAIT_HARDSHELL "硬壳"
#define TRAIT_WOODWALKER "林行者"
#define TRAIT_BITERHELM "噬盔者" // just use this to get helmets which are bitey.
#define TRAIT_THROWINGARM "投掷臂"
#define TRAIT_STRENGTH_UNCAPPED "力量无拘"	//ignores the STR softcap.
/// Allows you to move faster than the speed softcap
#define TRAIT_UNCAPPED_SPEED "速度无拘"
#define TRAIT_EORAN_CALM "伊欧拉之宁"
#define TRAIT_EORAN_SERENE "伊欧拉之静"
#define TRAIT_WARLOCK "Warlock" // Cancels out weapon w/ casting penalities, exclusive to rituos
#define TRAIT_NOWW "Werevolf Immunity"
#define TRAIT_EORAN_PITY "伊欧拉之诺" //prevents using the eora seed pity mechanic
#define TRAIT_NECRAS_VOW "内克拉之誓"
#define TRAIT_PESTRAS_BLESSING "佩斯特拉的赐福"
#define TRAIT_ADRENALINE_RUSH "肾上腺激涌"
#define TRAIT_HALLOWED "Hallowed" //No need of psicross req for miracles.
#define TRAIT_DYES "染艺师"
#define TRAIT_GOODWRITER "妙笔文豪"
#define TRAIT_NODEF "鲁莽"
#define TRAIT_LEYLINE_HASTE "地脉澄明"
#define TRAIT_ARCYNE_SAGE "奥术贤者"
#define TRAIT_SWIFTCAST "Spell Acceleration"
#define TRAIT_COMBAT_AWARE	"战场警觉"
#define TRAIT_SILVER_WEAK "惧银"
#define TRAIT_BITENORECOIL "坚齿"
/// Held while wearing a silver psycross in a valid slot. Wards off a vampire trying to drink from you.
#define TRAIT_WORN_SILVER_PSICROSS "佩戴银质普赛圣十字"
#define TRAIT_ASSASSIN	"刺客"
#define TRAIT_EQUESTRIAN "骑术精湛"
#define TRAIT_SPIDERBORN "蛛裔"// drow merc snowflake version of saddleborn that only works with drider mounts
#define TRAIT_REGROW_LIMBS "肢体再生" //OV ADD, regrows lost limbs at cost of nutrition
#define TRAIT_GANG_A "帮派：隆兹鼠帮"
#define TRAIT_GANG_B "帮派：布洛兹狼帮"
#define TRAIT_NATURALARMOR "坚韧皮肤"
#define TRAIT_CLERGYRADICAL "激进教士"
#define TRAIT_ON_BOAT "船上"
#define TRAIT_OAR "桨"
#define TRAIT_OAR_PROPELLED "划桨推进"
#define TRAIT_ALLOWS_BUCKLED_FACING "允许被束缚者面朝"
#define CONTRACT_SPAWN_TRAIT "contract-spawn"
#define TRAIT_FORBIDDEN_RESEARCH "禁忌研究"

// ARMOR / CLOTHING GIVEN TRAITS (GIVEN BY WEARING CLOTHES/ARMOR PIECES)
#define TRAIT_MONK_ROBE	"Holy Vestatures"
#define TRAIT_BLACKOAK "血脉视野"
#define TRAIT_VENOMOUS "毒腺"
#define TRAIT_OVERTHERETIC "显露异端"//Applied on someone who has rites buffs. Armour, rituos, etc.
#define TRAIT_SPELL_DISPERSION "屏障离散"
#define TRAIT_CONVICTION "坚定信念" //Can hear Tennite prayers. Praying heals and provides nutrition.
#define TRAIT_STANDARD_BEARER "执旗官"//Can use the keep's standard to provide buffs and rally the retinue.
#define TRAIT_WHITE_STAG "白鹿庇佑"
#define TRAIT_EDIT_DESCRIPTORS "Edit Descriptors"

// Economic Roles Traits
// Most of these should NOT be given to any true combat roles (I.E. anything with Dexpert or Miracle / Good Magic) with very few exceptions
// Pilgrims and non-combat roles can have these as a treat
// Most crafting skills are now gated to Apprentice, unless there's a corresponding trait that unlocks them. These are gained for free by economic roles, and towner jobs
// Carpentry and Masonry are niche skills used for building and repairing structures, therefore they're not gated.
#define TRAIT_MEDICINE_EXPERT "医道专家" // Medicine
#define TRAIT_ALCHEMY_EXPERT "炼金专家" // Alchemy. This is gated to Jman by default.
#define TRAIT_SMITHING_EXPERT "锻冶专家" // X-Smithing, Smelting, Engineering, Mining, Pottery.
#define TRAIT_SEWING_EXPERT "纺缝专家" // Sewing, Skincrafting, Leathercraft and Butchering.
#define TRAIT_SURVIVAL_EXPERT "生存专家" // Butchering, Cooking, Fishing & Skincraft, Sewing = Jman.
#define TRAIT_HOMESTEAD_EXPERT "拓荒专家" // Farming, Mining, Cooking, Fishing, Butchering, Lumberjacking (All Labor), Pottery. Skincraft + Sewing = Jman.
#define TRAIT_SELF_SUSTENANCE "自给自足" // Unlocks all gated crafting skills to Jman. Wretches & Antags only.

// To limit the legendary picaxes to specyfic classes. Everything else uncaps to expert max
#define TRAIT_LEGENDARY_MINER "受训矿工"

// Additional trait given to the Tailor job, allowing it to weave cloth on a loom from 1 fibers instead of 2.
#define TRAIT_EFFICIENT_WEAVER "高效织工"

// Hunting Traits
#define TRAIT_MASTERFUL_HUNTER "狩猎大师"
#define TRAIT_EXPERT_HUNTER "狩猎专家"
#define TRAIT_DEATHLESS "不死者"

// Weaponry Traits
// Intended for very powerful, very specific or gimmicky weapon skills.
// Firearms, as an example, is one of them. We do not let someone get above JMAN without it.
#define TRAIT_FUSILIER "火枪手"//Firearm above JMAN, since mass training is possible. On top of removing dangerous interactions.
#define TRAIT_ENGINEER "工程师知识"// this should never be given to anyone besides the guild engineer.

//item and enchantment traits should go under here as new ones get added
#define TRAIT_ENGINEERING_GOGGLES "工程护目镜"

//role related traits
#define TRAIT_MASTER_CARPENTER "木作大师"
#define TRAIT_MASTER_MASON "石作大师"
#define TRAIT_ROYAL_SUBSIDY "王权补贴"

#define TRAIT_TRIBAL "岛民部族"

// If you want description to show up you gotta have the trait name defined BEFORE this lol

GLOBAL_LIST_INIT(roguetraits, list(
	TRAIT_STEELHEARTED = span_info("我的神经早已淬得坚硬，战斗中的血腥暴行也无法令我动摇。"),
	TRAIT_OUTLANDER = span_info("谷地之人视我为外来者，不属于这片土地。"),
	TRAIT_OUTLAW = span_info("此地的神经锁与惩戒机不认我的触碰。"),
	TRAIT_ALDERMAN = span_info("身为议会参事，我是腐木谷体面市民的代言人。凭我的特许状，我可以在平民院为我划定的范围内动用王权的钱袋，并委任谷地的防务。"),
	TRAIT_ALDERMAN_CENSURED = span_warning("议会已谴责我的名声。在当周结束之前，我既无席位，也无权柄。"),
	TRAIT_DEBTOR = span_warning("我是一笔债务的违约者。我的名字已为我所欠之人所知。"),
	TRAIT_DEBTOR_CROWN = span_warning("我欠王权金库的债。"),
	TRAIT_DEBTOR_CHURCH = span_warning("我欠教会的债。"),
	TRAIT_DEBTOR_MERCHANT = span_warning("我欠商人行会的债。"),
	TRAIT_DEBTOR_BATHHOUSE = span_warning("我欠浴场的债。"),
	TRAIT_AGENT_MERCHANT = span_info("我是商人行会的特许代理人。我掌管其账册与簿记。"),
	TRAIT_AGENT_BATHHOUSE = span_info("我是浴场的代理人。我掌管其账册与簿记。"),
	TRAIT_AGENT_CHURCH = span_info("我是教会恩主。信徒皆知我的名字。"),
	TRAIT_OWNED_SLAVE = span_info("我是一名被烙印的奴隶，曾遭击垮，如今归主人所有。"),
	TRAIT_LEPROSY = span_necrosis("我是个惹人厌憎的麻风病人……"),
	TRAIT_VOTARY = span_info("我侍奉圣座本身。唯有站在圣地之上，我才最感安心。"),
	TRAIT_TAVERN_FIGHTER = span_info("我对自己的职责始终警醒。酒馆便是我的家，谁也别想在这里撒野，或赖账不付。"),
	TRAIT_BATHHOUSE_DANCER = span_info("我受过浴场技艺的训练。在浴场四壁之内，我能整夜为客人起舞摇摆而不觉疲倦。"),
	TRAIT_GUARDSMAN = span_info("我对自己的职责始终警醒。在这座由我守护的城镇里，凭借日复一日的巡守与熟悉，我的本领会更加敏锐。"),
	TRAIT_WOODSMAN = span_info("我对自己的职责始终警醒。在这片由我守护的野外林地中，凭借日复一日的巡护与熟悉，我的本领会更加敏锐。"),
	TRAIT_DEATHBARGAIN = span_info("一桩可怖的交易已经以你的名义订立。愿你永远不必见到它兑现……"),
	TRAIT_RITUALIST = span_info("我精通神圣仪式之道。借助仪式粉笔，我能更娴熟地通过符文引导神明之力。"),
	TRAIT_INSPIRING_MUSICIAN = span_info("战斗的节拍会随着我的乐声起舞！"),
	TRAIT_INQUISITION = span_info("我效命于神圣的奥塔万宗教裁判所。只消一眼，我便能认出本地教派中的其他同道。"),
	TRAIT_WEAPONLESS = span_info("我的誓言禁止我使用武器……但并未禁止我使用拳头！"),
	TRAIT_CHOSEN = "阿斯特拉塔选中了你，要你彰显她的荣光。",
	TRAIT_WEBWALK = "我能在蛛网间自由穿行。",
	TRAIT_NOSTINK = span_dead("我的鼻子已经闻不出腐朽的气味。"),
	TRAIT_REDOLENT = span_warning("我的体味浓重而独特。若不定期沐浴，旁人便会有所察觉……"),
	TRAIT_ZJUMP = "该跳向更高之处了。",
	TRAIT_JESTERPHOBIA = span_warning("我对弄臣怀有严重而非理性的恐惧。"),
	TRAIT_XENOPHOBIC = span_warning("低等种族正在玷污我们的土地。"),
	TRAIT_TOLERANT = span_info("我梦想着一个理想的未来，一个诸族和平共处的未来。"),
	TRAIT_NIGHT_OWL = span_info("我喜欢在夜里活动。"),
	TRAIT_BEAUTIFUL = span_info("人们都爱看我的脸。"),
	TRAIT_PRETTY = span_info("常有人夸我相貌讨喜。"),
	TRAIT_BEAUTIFUL_UNCANNY = span_info("<i>有些人</i>会说我的容貌是神明亲手雕成的艺术品；另一些人则称我为令人不安的怪物。"),
	TRAIT_UNSETTLING = span_warning("我的容貌会让大多数人感到极度不安。我的五官之间，仿佛有什么地方从根子上就不对。"),
	TRAIT_SCARRED = span_info("我的脸上布满可怖疤痕，让人很难辨认我的身份。"),
	TRAIT_BAD_MOOD = span_warning("不管看什么，我都只觉得火大。"),
	TRAIT_LEAPER = "我能像青蛙那样高高跃起，精准落到自己想去的地方。",
	TRAIT_NUTCRACKER = "我最爱狠狠踢爆蠢货的下体！",
	TRAIT_SEEPRICES = "我能把一件东西的价格精确估到每一枚泽尼。",
	TRAIT_SEEPRICES_SHITTY = "我多少能看出东西值多少钱……<i>大概吧</i>。",
	TRAIT_STRONGBITE = span_info("我的啃咬更为凶狠，咬击更容易造成重创。"),
	TRAIT_VAMPBITE = span_info("被我咬到的人会觉得非常，非常舒服。"),
	TRAIT_STRONGKICK = span_info("我的踢击总能把人踹得后退甚至倒地，根本不需要借助障碍物。"),
	TRAIT_THROWINGARM = span_info("我投掷物品时，速度稍快、距离更远、力道也更足。"),
	TRAIT_IGNORESLOWDOWN = span_info("没有什么能拦得住这辆战车！"),
	TRAIT_IGNOREDAMAGESLOWDOWN = span_info("任何打击都再难拖慢我的脚步。"),
	TRAIT_NOBLE = span_blue("我出身于高贵血脉。"),
	TRAIT_PACIFISM = span_info("我无法伤害任何活着的生灵。"),
	TRAIT_LUX_FREAK = span_warning("我拥有操控他人灵辉的能力。"),
	TRAIT_EORAN_CONTENTED = span_info("我感到格外平和安适。"),
	TRAIT_DEFILED_NOBLE = span_blue("我身怀贵胄血脉，可……总觉得哪里不对劲！"),
	TRAIT_DISGRACED_NOBLE = span_warning("很久以前，我也曾是某个贵族家族的后裔。"),
	TRAIT_ASSASSIN_TARGET = span_warning("我过去所做的某件事让我成了靶子。我总是提心吊胆，时时回头张望。"),
	TRAIT_GNOLL_HUNTED = span_cultsmall("格拉加尔的勇士们渴望猎杀我。无论走到哪里，我都能听见他们的狞笑。"),
	TRAIT_EMPATH = span_info("我能察觉出他人何时正身陷痛苦。"),
	TRAIT_DISCERNING_PALATE = span_info("我曾为公爵试膳，舌头尝得出食物和饮品里是否下了毒。"),
	TRAIT_BREADY = span_info("即使摆好架势与人对峙，我也不会白白耗费精力，还能趁交手的空隙慢慢缓过劲来。"),
	TRAIT_ARMOUR_LIKED = span_greentext("我正穿着与自己风格更相称的护甲。"),
	TRAIT_ARMOUR_DISLIKED = span_warning("我正穿着令我感到累赘的护甲。"),
	TRAIT_FENCERDEXTERITY = span_info("我的一生都在钻研无甲击剑之道，因此身着极轻护甲时能拥有无与伦比的速度。在其他情况下我则非常挑剔。"),
	TRAIT_MAGEDEXTERITY = span_info("金属与硬皮革带来的僵硬束缚感，妨碍了我施法手势的流畅——能避开的话，我绝不穿它们。呸！既已拥有奥术的无尽智慧，谁还需要护甲？"),
	TRAIT_SKILLBLESSED = span_greentext("我与一位旧友重逢。一切都好。"),
	TRAIT_LONGSWORDSMAN = span_info("「任何与我为敌者，我必将其碾碎。我身负王族血脉，我伸张正义、弘扬善道、殄灭邪恶。凡习得我剑路者，我必赐予其兵刃格斗之术的赫赫声名。」——当我手持传统长剑时，我的武艺如同大师，也懂得如何以之施展大师剑招。"),
	TRAIT_SABRIST = span_info("我已穷尽对南方弧刃的一切所知。当我使用瑟伦德尼日内军刀时，我的武艺如同大师。瞄准手部与手臂挥砍时，我的攻击天生更为精准。"),
	TRAIT_BARBARICFIGHTER = span_info("「我绝非懦夫！来领死吧，贵族杂种们！鲜血使我清醒，还得有更多人倒下，我才肯罢休！」——手持我最称手的裂羚斧时，我能如真正的蛮战士般狂攻不休。情急之下，任何长柄斧也能凑合。"),
	TRAIT_MEDIUMARMOR = span_info("我能在中甲中自如行动。"),
	TRAIT_HEAVYARMOR = span_info("我能在重甲中自如行动。"),
	TRAIT_DODGEEXPERT = span_info("穿着轻甲或不着甲时，我更擅长闪避来袭攻击。至于锁甲、板甲之类的重甲，对我来说仍然太过累赘，难以迅速腾挪。"),
	TRAIT_BOMBER_EXPERT = span_greentext("我精通爆炸物。我能瞬间从炸弹带上取出榴弹，而且我学会了如何从补给中多挤出额外一颗炸弹。"),
	TRAIT_EXPLOSIVE_SUPPLY = span_greentext("我有炸弹供应商。每天可以请求一枚送到我的邮箱。"),
	TRAIT_DRUG_SUPPLY = span_greentext("我有药品供应商。每天可以请求一份送到我的邮箱。"),
	TRAIT_DUSTRUNNER = span_greentext("我为公会运送沙尘。其他信使和他们的主顾能通过暗号认出我。"),
	TRAIT_MAGEARMOR = span_info("我的魔法时不时就能替我挡下一击。"),
	TRAIT_DECEIVING_MEEKNESS = span_info("旁人打量我，总当我比他们弱上几分。我也乐得让他们这么想。只要我留着戒心，他们便摸不清我的本事，更难看穿我的恶习与信仰。"),
	TRAIT_CRITICAL_RESISTANCE = span_info("我的体魄坚如铁铸，生命流逝得也更慢。我能扛住那些本会击垮常人的前几道重创，但若反复受创，再坚固的防线也会崩溃。"),
	TRAIT_JOURNEYS_END = span_info ("生命从血脉中流逝之际，我奋力前行的决心愈发坚定。绝不默然步入那良夜。"),
	TRAIT_BLOOD_RESISTANCE = span_info("我的身体紧实，血流也更缓。我的出血远少于常人。"),
	TRAIT_RAGE = span_info ("伤痛与创伤点燃了我的战斗狂怒！"),
	TRAIT_CRITICAL_WEAKNESS = span_danger("那些别人还能扛住的伤势，对我而言却格外致命。"),
	TRAIT_SHATTER_WEAKNESS = span_danger("我的身躯格外脆弱易碎。若胸膛或脊柱遭受一次重度的粉碎性打击，我会当场毙命。"),
	TRAIT_DNR = span_danger("我的灵火已然衰微。我无可指望，这条命便是我仅剩的一切。"),
	TRAIT_MANIAC_AWOKEN = span_danger("我正在<b>醒来</b>，而那些愚民已经察觉。他们会反抗。"),
	TRAIT_NALEDI = span_info("我来自失落的纳莱迪之地。我的血脉与知识蕴藏在无数文本与技法之中。这份与生俱来的传承便是我的骄傲。"),
	TRAIT_INFINITE_STAMINA = "我精力无穷，永远不会疲倦。",
	TRAIT_NUDIST = "我<b>拒绝</b>穿衣。那只会妨碍我的自由。",
	TRAIT_CYCLOPS_LEFT = span_warning("我的左眼已经被戳瞎了……"),
	TRAIT_CYCLOPS_RIGHT = span_warning("我的右眼已经被戳瞎了……"),
	TRAIT_LEECHIMMUNE = "水蛭似乎不太愿意咬我。",
	TRAIT_BITERHELM = "不论是靠设计还是共生，如今就算戴着有面甲的头盔，我也能张口咬人。",
	TRAIT_INHUMEN_ANATOMY = "我的身体构造异于常人，因此无法穿戴帽子和鞋子。",
	TRAIT_NASTY_EATER = span_dead("我能吃下腐坏食物，而那些会毒倒凡人的污水对我毫无影响。"),
	TRAIT_WILD_EATER = span_info("我能生食，也能直接饮用脏水。"),
	TRAIT_RAW_EATER = span_info("我能吃生的、未经烹煮的食物。"),
	TRAIT_UNDERDARK_CHEF = span_info("我已学会幽暗地域的烹饪秘法，能够制作那里的珍馐。"),
	TRAIT_DWARVEN_CHEF = span_info("我懂得矮人切出标准椒盐卷饼的诀窍。"),
	TRAIT_GOSSIPER = span_info("我对流言蜚语十分敏感，就连蓝血贵胄之间的闲话也逃不过我的耳朵。"),
	TRAIT_NOFALLDAMAGE1 = span_warning("我能轻松承受不高的坠落。"),
	TRAIT_NOFALLDAMAGE2 = span_warning("无论从多高的地方跌下，我都撑得住。"),
	TRAIT_GRABIMMUNE = span_warning("凭借惊人的蛮力，或滑不留手的灵巧，别人根本抓不住我！"),
	TRAIT_DISFIGURED = span_warning("没人认得出我了……"),
	TRAIT_MISSING_NOSE = span_warning("我连呼吸都很吃力。"),
	TRAIT_OVERWEIGHT = span_warning("我沉溺于人生的种种享乐，腰围也因此付出了代价。"),
	TRAIT_SPELLCOCKBLOCK = span_warning("我无法施展任何法术。"),
	TRAIT_ANTIMAGIC = "大多数魔法都对我不起作用。",
	TRAIT_ANTISCRYING = "大多数窥探类魔法都无法锁定我。",
	TRAIT_SHOCKIMMUNE = "电击无法伤害我。",
	TRAIT_NOSLEEP = span_warning("我睡不着。"),
	TRAIT_ROT_EATER = span_necrosis("我能吃下腐烂食物。"),
	TRAIT_ORGAN_EATER = span_bloody("我能吃器官，也能生啖血肉。"),
	TRAIT_KNEESTINGER_IMMUNITY = "我不惧刺膝草与藤蔓带来的麻痹冲击。",
	TRAIT_DENDOR_SOULBOUND = "我已将灵魂缚于一棵树。我必须确保它永不被摧毁！",
	TRAIT_SOUL_EXAMINE = span_deadsay("我知道一个人的灵魂是否已经离去。"),
	TRAIT_CRACKHEAD = span_love("我想怎么嗑药都行！"),
	TRAIT_COMMIE = span_bloody("我能认出其他自由之民，他们也同样认得出我。我还能说盗贼黑话，撬锁的本事也比常人更胜一筹。"),
	TRAIT_KNOWNCRIMINAL = span_bloody("我是被官府烙印在案的罪犯。此事无法更改。"),
	TRAIT_NORUN = span_warning("在腐朽衰败之中，我的身体早已萎缩；腿部关节再没有足够的力量与韧性支撑奔跑。"),
	TRAIT_GOODLOVER = span_love("能与我同床，是一种幸运。"),
	TRAIT_LIMPDICK = span_crit("我那话儿死活立不起来！该死！"),
	TRAIT_SEEDKNOW = span_info("我知道各种种子分别会长出什么作物。"),
	TRAIT_PERFECT_TRACKER = span_info("我是追猎之道的大师。只要看到踪迹，我便能辨出其中每一个细节，任何掩盖痕迹的伎俩都骗不过我。"),//Hearthstone port.
	TRAIT_ZIZOSIGHT = span_info("齐佐赐福于我的双眼，使我不再受夜色所困。"), //Hearthstone change.
	TRAIT_NOCSIGHT = span_info("我的夜行天性，使我在诺克的时刻也能看清事物。"),
	TRAIT_CIVILIZEDBARBARIAN = span_info("严苛的武艺修行把我磨成了一件活生生的兵器。拳脚所及之处，无人能逃；我的徒手攻击也更容易造成重创（徒手伤害 +5）。"),
	TRAIT_COMICSANS = span_sans("我被诅咒般地拥有了一副古怪嗓音。"),
	TRAIT_SQUIRE_REPAIR = span_info("我曾在师傅身旁受训，因此只要给我时间，我便能修复各种器械，还能把它们打磨得焕然如新。"),
	TRAIT_WATERBREATHING = span_info("我在水中不会溺亡。"),
	TRAIT_INK_AFFINITY = span_info("我能安然踏过阿比索尔的圣颜料，还能从中获益。"),
	TRAIT_BLEED_PAINT = span_info("只要我还能流血，受伤时就会流出阿比索尔的圣颜料。"),
	TRAIT_DREAM_FRAGMENTS = span_info("我能收到阿比索尔赐予的梦境碎片。"),
	TRAIT_INFUSION = span_info("阿比索尔的梦境晶柱维系着我的生命。"),
	TRAIT_POSSESSED = span_warning("我被外来的灵体附身了。"),
	TRAIT_NUDE_SLEEPER = span_warning("若不赤身躺在床上，我便无法入睡。"),
	TRAIT_MONSTROUS = span_warning("我的身体从根本上便是异民之躯。这一点无从遮掩。"),
	TRAIT_LOOSE_STRAPS = span_warning("我的护甲绑带十分脆弱，容易断裂。若承受过多伤害，护甲很可能会被直接甩脱。"),
	TRAIT_WEAK_HEART = span_warning("我的心脏经不起折腾。劳累或压力过大时，心跳就会乱了节拍，只有歇下来才能真正缓过劲来。"),
	TRAIT_ABYSSOR_SWIM = span_info("游泳时，我比同伴们更不容易疲惫。"),
	TRAIT_LONGSTRIDER = span_info("无论地形多么险恶，我的每一步都能稳稳踏准落点。"),
	TRAIT_TRAINED_SMITH = span_info("长年的铁匠生涯磨出了我的手艺。遇到熟悉的甲胄护层需要修补，一柄趁手的锤子便能让我就地开工。"),
	TRAIT_ENGINEER = span_info("我受过训练，能够制造专门化的武器与机械。"),
	TRAIT_KAZENGUNITE_SMITH = span_info("我研究过古老的风郡锻造传统，从玉钢的反复折叠，到小札片的塑形，再到刃纹的淬火。如今我已能在铁砧前打造他们的兵甲。"),
	TRAIT_CAUTIOUS_FISHER = span_info("我熟知垂钓中的种种危险，也知道该如何避开深处不必要的注意。"),
	TRAIT_DEATHSIGHT = span_info("我能感知到附近何时有人引来了冥下侍女的注视。"),
	TRAIT_FORGEBLESSED = span_info("无数个在炉火前锻金铸铁的长夜，磨炼了我的耐力，让我能比常人在铁砧前坚持得更久而不觉疲惫。"),
	TRAIT_XYLIX = span_info("我懂得用只有诡术者与窃贼才能听懂的暗语交谈，而这份恩赐也让我在音乐上略有天赋。"),
	TRAIT_XYLIX_DEVOTEE = span_info("赛利克斯对我露出笑意。每当命运分岔之时，我总会被牵向较好的那一条路。"),
	TRAIT_APRICITY = span_info("阿斯特拉塔的光辉祝福并温养着我，让我恢复体力的速度更快。"),
	TRAIT_SHARPER_BLADES = span_info("我的刀刃磨损得更慢，能更久保持锋利。"),
	TRAIT_CABAL = span_info("在无人知晓之处，我已潜心研习她飞升成神的道路。"),
	TRAIT_HORDE = span_info("以血与骨起誓，我乃格拉加尔所膏立之众的一员！"),
	TRAIT_PSYDONITE = span_info("神性的轻蔑使我无法接受大多数神迹。"),
	TRAIT_PSYDONIAN_GRIT = span_info("只要我仍未倒下，人类就仍有希望。我的意志越强，就越能在致残重伤中挣扎支撑。"),
	TRAIT_BLACKBAGGER = span_info("我受过专门训练，懂得如何用绞索与黑袋妥善掳走目标。"),
	TRAIT_FORTITUDE = span_info("日常消磨在我身上的疲惫减轻了许多，而我的体能也更胜从前。"),
	TRAIT_GUIDANCE = span_info("奥术的力量会在战斗中辅佐我。"),
	TRAIT_DEPRAVED = span_info("我已熟悉她那慵懒放纵的堕欲气息。"),
	TRAIT_SILVER_BLESSED = span_info("我曾受火中洗礼。受祝的银尘流淌于我血脉之中，庇护我不受吸血与狼化侵害。"),
	TRAIT_UNLYCKERABLE = span_info("吾族无法承受太阳诅咒，因为我们身上早已有另一个诅咒。"),
	TRAIT_GOODTRAINER = span_info("我是个好老师，尤其在兵器技艺上，我能把他人训练得和我一样娴熟。"),
	TRAIT_BADTRAINER = span_info("我花了多年光阴钻研单一兵器之道，可惜并没有耐心去教别人。跟我学习的人，最多只能学到比我低两个等级的程度。"),
	TRAIT_SEA_DRINKER = span_info("身为深海之民，我能安全饮下咸涩的海水。"),
	TRAIT_BIGGUY = span_info("我庞大的身形与体格，让我更容易撞碎木门，也更容易把人掷出去。"),
	TRAIT_OUTDOORSMAN = span_info("我在荒野过惯了夜，寻一根稳当的树枝便能躺下歇息。虽比铺盖卷差些，总胜过倚着墙熬到天明。"),
	TRAIT_WILDERNESSGUIDE = span_info("我走进荒野，连土地也随之安静下来。与我结伴、在近处看得见我的旅人，能避开沿途的伏击。若有人吹角招来敌手，那便另当别论了。"),
	TRAIT_STUDENT =  span_info("这么多知识一下子全涌进来了，让我头昏脑涨！"),
	TRAIT_LEGENDARY_ALCHEMIST = span_info("我是寻找荒野草药之道上的专家。"),
	TRAIT_INTELLECTUAL = span_info("我有一双敏锐的眼睛，能评估一个人在才智与剑术上的造诣。"),
	TRAIT_COUNTERCOUNTERSPELL = span_info("我会本能地察觉何时该反制反制术，甚至无需多想便能做到。"),
	TRAIT_UNSEEMLY = span_info("我的面容丑陋不堪，谁看见我都会心生厌恶。"),
	TRAIT_HERETIC_SEER = span_info("即便不与他们共享信仰，我也能分辨出其他升格诸神的追随者。"),
	TRAIT_DUALWIELDER = span_info("两手各持一把使得熟的单手兵器，我便能左右交替进招。只要攻势不断、气力尚足，打到第三下时，另一只手便能追上一击。空手时我也能如此出拳，只是双手都持着兵器，招架和闪躲便少了几分余裕。"),
	TRAIT_SENTINELOFWITS = span_info("我的智力会辅助防御。每高于 10 点的 2 点 INT，都会额外带来 10% 的闪避或招架几率；药剂与外物带来的正向增益不计入其中。"),
	TRAIT_KEENEARS = span_info("我有一对好耳朵。哪怕对方不在视野里，我也能分辨出是谁在说话；更远处的低语也逃不过我的耳朵。"),
	TRAIT_SCREENSHAKE = span_suicide("我已经再也站不稳了……"),
	TRAIT_GRAVEROBBER = span_info("我在“死后遗物回收”上的经验，使我能够抵抗内克拉施加给那些惊扰安息之地者的诅咒。"),
	TRAIT_PURITAN = span_info("我是奥塔万神圣宗教裁判所的使徒，也是本地教派的牧领者。手持银制普赛圣十字时，我能逼迫被制伏的异教徒跪在十字架前，宣告他们真正的信仰归属。"),
	TRAIT_PURITAN_ADVENTURER = span_info("手持银制普赛圣十字时，我能逼迫被制伏之人跪在十字架前，宣告他们真正的信仰归属。"),
	TRAIT_HEARTFELT = span_info("我效忠于赤心领主的事业。"),
	TRAIT_MIRROR_MAGIC = span_info("明镜啊明镜，墙上的明镜啊，谁才是世上最美之人？"),
	TRAIT_JUSTICARSIGHT = span_info("只需看对方一眼，我就能记起此人的罪行与悬赏金额。"),
	TRAIT_CICERONE = span_info("我深谙各类酒酿与烈饮之间的差别，一眼便能分辨。"),
	TRAIT_BETTER_SLEEP = span_info("睡眠时我能恢复更多精力。"),
	TRAIT_ROTMAN = span_info("我已半入不死。我的心脏不再跳动。"),
	TRAIT_EASYDISMEMBER = span_info("我的四肢脆弱易断，连脖颈也更容易被肢解。"),
	TRAIT_HARDDISMEMBER = span_info("我的身躯强韧耐久，四肢不易被肢解。"),
	TRAIT_EASYDECAPITATION = span_info("我的脑袋总是很容易离开肩膀。"),
	TRAIT_NOPAIN = span_info("我感觉不到痛楚。"),
	TRAIT_NOPAINSTUN = span_info("痛苦不会妨碍我。"),
	TRAIT_NUMBED_LIMBS = span_info("多年反复受创，使我的四肢麻木、痛觉迟钝。即便断肢，我也不会因痛楚而倒下。"),
	TRAIT_NOBREATH = span_info("我无需呼吸。"),
	TRAIT_TOXIMMUNE = span_info("毒素对我不起作用。"),
	TRAIT_ZOMBIE_IMMUNE = span_info("死疫魔的撕咬无法感染我。"),
	TRAIT_NOHUNGER = span_info("我既不会饥饿，也不会口渴。"),
	TRAIT_DARKVISION = span_info("我在黑暗中看得更清楚。"),
	TRAIT_NOCSHADES = span_info("我所佩戴的镜片能让我在黑暗中看得如白昼般清楚，但也会牺牲更远处的视野。"),
	TRAIT_RESIDENT = span_info("我已获准拥有神经锁账户，以及谷地中的一处住房。"),
	TRAIT_LIGHT_STEP = span_info("我的脚步轻巧迅捷。潜行时制造的动静更小，行动也更快。"),
	TRAIT_NOMOOD = span_info("我既无悲伤，也无喜悦，更无压力。"),
	TRAIT_DETACHED = span_info("没有什么能真正触动我。我显露的一切情绪都只是伪装。"),
	TRAIT_AZURENATIVE = span_info("我在这片土地上长大，也一直生活于此。只有我全速冲过埋伏点时，才会触发它们。"),
	TRAIT_SLEUTH = span_info("无需靠近，我就能发现自己追踪标记的踪迹，也能从远处锁定他们。我能更频繁地追踪，而且移动不会妨碍这一行为。我还可以立刻检视足迹。"),
	TRAIT_HARDSHELL = span_info("我披着这身厚重甲壳逼上前去，对手很难稳稳架住我的攻势，却仍能闪身躲开。"),
	TRAIT_MATTHIOS_EYES = span_notice("我能隐约察觉出一个人身上最值钱的东西是什么。"),
	TRAIT_WOODWALKER = span_notice("我攀树比旁人快，下去也利索。每爬上一回树，我学到的攀爬本领足有旁人的两倍。我能踩着树冠的枝叶行走，也知道怎样走过地上的荆棘与枯枝才不会踩响它们。采药草和沼烟草时，我一趟能带回双份。"),
	TRAIT_INFINITE_ENERGY = span_notice ("我的精力永不枯竭，纵然奔跑与厮杀仍会让我气喘。"),
	TRAIT_PERMAMUTE = span_notice("我是个哑巴，无法说话。"),
	TRAIT_STRENGTH_UNCAPPED = span_warning("我的力量已不受束缚！"),
	TRAIT_UNCAPPED_SPEED = span_notice("我的步伐迅疾如电，双腿载我飞驰。"),
	TRAIT_MONK_ROBE = span_notice("身披这袭朴素僧袍，我感到自己离诸神更近了……他们的光辉令我精神振奋。"),
	TRAIT_EORAN_CALM = span_notice("伊欧拉触碰了我，赐予我些许平静。她护我不受极端压力侵袭。"),
	TRAIT_EORAN_SERENE = span_greentext("伊欧拉赐我一颗安宁的心。往日的烦恼，如今反倒能让我平静下来。唯有搅魂器的哀歌仍能搅乱我的心神。"),
	TRAIT_NECRAS_VOW = span_warning("我已将自身誓献于内克拉。若我倒下，便归她所有。"),
	TRAIT_PESTRAS_BLESSING = span_infection("蒙佩斯特拉垂爱，腐食也能入我的口。若她的黑玫瑰已融入我的血肉，凡与我交手的有智之敌，都可能染上她赐下的黑腐。"),
	TRAIT_HERESIARCH = span_warning("我已触及普赛多尼亚的真理。我们所理解的生命，不可能继续在十神或伪托普赛顿之名的秩序下延续。必须有所改变。"),
	TRAIT_ZURCH = span_warning("我知晓升格者信徒秘密集会的圣所，而通往最近秘会地点的道路已深深刻在我记忆里。"),
	TRAIT_CURSE_ASTRATA = span_warning("我已被太阳所弃。在她毫不动摇的注视下，我永远得不到安歇。"),
	TRAIT_CURSE_NOC = span_warning("我已被明月所弃。在他的恩泽中，我再寻不到救赎。"),
	TRAIT_CURSE_DENDOR = span_warning("我已被树父所弃。理智与常识正离我而去。"),
	TRAIT_CURSE_ABYSSOR = span_warning("我已被梦者所弃。祂的领域终将化为我的葬身之地。"),
	TRAIT_CURSE_RAVOX = span_warning("我已被裁决者所弃。我的敌手绝不会对我心慈手软。"),
	TRAIT_CURSE_NECRA = span_warning("我已被冥下侍女所弃。哪怕最轻微的一击，也可能将我送入她的怀抱。"),
	TRAIT_CURSE_XYLIX = span_warning("我已被诡术者所弃。厄运将步步紧随于我。"),
	TRAIT_CURSE_PESTRA = span_warning("我已被疫母所弃。病痛席卷我的身体，让最简单的事情也成了折磨。"),
	TRAIT_CURSE_MALUM = span_warning("我已被造物主所弃。我的双手颤抖不止，迷雾笼罩了我的思绪。"),
	TRAIT_CURSE_EORA = span_warning("我已被爱者所弃。这个世界于我而言，再无半点美丽可言。"),
	TRAIT_EXCOMMUNICATED = span_warning("我已被逐出教门。"),
	TRAIT_CURSE_ZIZO = span_warning("我已被构筑者所弃。她的手掌正向我的心脏逼近。"),
	TRAIT_CURSE_GRAGGAR = span_warning("我已被战主所弃。如今我所真正知晓的，只有嗜血。"),
	TRAIT_CURSE_MATTHIOS = span_warning("我已被巨龙所弃。贪婪将成为我唯一的救赎。"),
	TRAIT_CURSE_BAOTHA = span_warning("我已被碎心者所弃。我正溺死在她的许诺之中。"),
	TRAIT_BLOODLOSS_IMMUNE = span_notice("我的伤口仍会流血，可纵然鲜血流尽，我也不会因此昏厥或丧命。"),
	TRAIT_ADRENALINE_RUSH = span_notice("战斗之中我精神大振！我几乎感觉不到伤势！"),
	TRAIT_MEDICINE_EXPERT = span_greentext("我对本行有着深厚而细致的认知。此道技艺足以让我精进至大师，甚至更高。"),
	TRAIT_ALCHEMY_EXPERT = span_greentext("我对炼金之术有着深厚而细致的认知。这项技艺能够提升至专家以上。"),
	TRAIT_SMITHING_EXPERT = span_greentext("锻造与工学是我的看家本领。假以时日，锻兵、制甲、打铁、冶炼、工程、石工与陶艺我都能练到传奇境界。至于下矿，我也有望成为专家。"),
	TRAIT_SEWING_EXPERT = span_greentext("我熟悉纺缝与皮革工艺。缝纫、剥皮加工与屠宰都能提升到传奇层次。"),
	TRAIT_SURVIVAL_EXPERT = span_greentext("我深谙荒野求生之道。烹饪、钓鱼、屠宰与剥皮加工都能提升到传奇层次；缝纫则能提升到熟练工层次。"),
	TRAIT_HOMESTEAD_EXPERT = span_greentext("开荒立户的手艺我都熟悉。耕作、烹饪、钓鱼、屠宰、伐木、石工与陶艺，我都能练到传奇境界。下矿能练到专家，缝衣和制革能练到熟练工。我也擅长修补坏掉的装备。"),
	TRAIT_SELF_SUSTENANCE = span_greentext("多年逃避律法、靠大地求生的经历，让我成了样样都懂一点的人。所有制造与劳作技能都能提升到熟练工层次。"),
	TRAIT_LEGENDARY_MINER = span_greentext("我受过正规采矿技术的训练。我的采矿技能可精进至传奇。"),
	TRAIT_MARTIAL_PROWESS = span_greentext("我曾受教于战斗大师，这使得我能够将武器技能训练至专家以上。"),
	TRAIT_MASTERFUL_HUNTER = span_greentext("善猎者，须知土地。野兽在哪儿饮水、在哪儿觅食、擦弯了哪一丛灌木，我都看在眼里。凭这份眼力，我有望成为谷地的传奇猎手。"),
	TRAIT_EXPERT_HUNTER = span_greentext("我是名熟练的本地猎手；我的狩猎技能可精进至专家层次。"),
	TRAIT_DEATHLESS = span_info("我是不死之属，生与死的界线于我有着另一番意味。"),
	TRAIT_NOWW = span_info("登多尔的疯狂无法侵入我的心智。"),
	TRAIT_SILVER_WEAK = span_warning("银器是我生命中最大的威胁。银制武器会令我燃烧，压制我的再生，若再受过祝圣，甚至能一击将我击倒。"),
	TRAIT_DYES = span_notice("我精通颜料与色泽，在染缸前总能调出自己想要的准确颜色。"),
	TRAIT_BLACKOAK = span_warning("黑橡树能一眼认出<b>任何</b>外来者与异乡人，无论他们在谷地住了多久。我一眼就能认出入侵者。"),
	TRAIT_GOODWRITER = span_notice("我擅长写作。凡由我编写的技能书，都能让读者更快掌握其中知识。"),
	TRAIT_ROYAL_SUBSIDY = span_notice("我受王权补贴认可。我可免费优先取用库存，任何归还其中的货物皆视为对谷地的贡献。在适用的情况下，我的税收亦获豁免。"),
	TRAIT_NODEF = span_warning("我在战斗中完全暴露自己，毫不设防。"),
	TRAIT_ARCYNE_SAGE = span_info("数十年的钻研使我的心智远超寻常法师。凭借这份才智，我施法也比他们更快。"),
	TRAIT_LEYLINE_HASTE = span_warning("我能完全看清并运用那些维系世界的丝线！法术施放时间与冷却时间现在加快 25%。"),
	TRAIT_PONYGIRL_RIDEABLE = span_notice("无论我是否情愿，我都已被训练成去背负他人的重担。"),
	TRAIT_VENOMOUS = span_necrosis("我带有毒性。若我啃咬曾被自己咬伤的人，就会将毒液注入其体内。"),
	TRAIT_COMBAT_AWARE = span_notice("我敏锐的感官与直觉，让我在战斗中也能轻松注意到重要细节。"),
	TRAIT_DREAMWALKER = span_warning("我同时行走于梦境与现实之间。我的心智正一点点磨损，但我所见终将化为真实。"),
	TRAIT_BLACKLEG = span_warning("我的族裔与赛利克斯天生相连。这让我能在掷硬币与骰子时稍稍偏转命运，令结果向我倾斜。"),
	TRAIT_BEWINGED = span_notice("我在跳跃时振动双翼，因此能够跳得更远！"),
	TRAIT_OVIPOSITOR = span_notice("我的同族通过产卵来繁衍后代……"),
	TRAIT_OVERTHERETIC = span_bloody("我已经亮出了自己的底牌。如今圣地反倒成了我的克星。"),
	TRAIT_DEATHBYSNUSNU = "只要我有心，我在床笫之间便会是个凶暴的伴侣，足以一并折断对方的骨盆与意志。",
	TRAIT_HUMEN_INGENUITY = span_notice("和我的大多数同胞一样，我受到了知识的眷顾。学习对我来说更为轻松。"),
	TRAIT_HELLSPAWN = span_warning("我的血脉源自地狱，可凡间的火焰依旧能烧着我。"),
	TRAIT_WING_BOUND = span_info("背后的双翼让我能够滑翔。虽然飞得不算好，但至少坠落时不会那么痛，尽管依旧谈不上理想。"),
	TRAIT_DWARF_REPAIR = span_info("像我们这样的族群，往后恐怕再也不会有了。对我而言，修理物件是再自然不过的事。"),
	TRAIT_DRUNK_HEALING = span_info("喝上几口酒，从来都不会有坏处！"),
	TRAIT_RESONANCE = span_suppradio("每当我以「奇迹」为人疗伤，神恩也会<b><u>护佑</u></b>近旁的人。若我的主神憎恶不死者，这份恩典便会灼伤它们。"),
	TRAIT_SIMPLESPEECH = span_info("我不会说那些太难的词。"),
	TRAIT_ENGINEERING_GOGGLES = span_warning("我能看见别人看不出的结构细节。"),
	TRAIT_ASSASSIN = span_warning("我的灵魂已被污秽之灵玷染，而我正借他们来践行自己的契约。"),
	TRAIT_MASTER_CARPENTER = span_warning("我受过训练，懂得如何把木材利用到极致。"),
	TRAIT_MASTER_MASON = span_warning("我受过训练，懂得如何把石材利用到极致。"),
	TRAIT_EFFICIENT_WEAVER = span_info("我在织布机上织布比其他人更有效率。"),
	TRAIT_EQUESTRIAN = span_warning("我是娴熟的骑手。我的坐骑便是我身体的延伸。"),
	TRAIT_SPIDERBORN = span_warning("我是名蜘蛛骑手，我亲爱的小宝贝就是我身体的延伸。"),
	TRAIT_BLOODPOOL_BORN = span_bloody("我自吸血鬼领主的血池中诞生。在这片土地上，我已不可能得到任何救赎。"),
	TRAIT_ROYALSERVANT = span_greentext("我侍奉王室已久，久到足以了解他们那些异于常人的嗜好。"),
	TRAIT_SPELL_DISPERSION = span_necrosis("只要我维持着奥术屏障，旁人的法术就难以近身，我自己的咒法却能穿过屏障。"),
	TRAIT_CONVICTION = span_suppradio("我与十神之间的联系坚定不移。仅靠祈祷，我便能继续活下去，因为我是信仰的导体。"),
	TRAIT_WAGES_SUSPENDED = span_warning("总管府停发了我每日的薪资！"),
	TRAIT_SCALEARMOR = span_info("我的鳞片偶尔能替我挡下伤害。"),
	TRAIT_STANDARD_BEARER = span_info("这面旗帜就是我的命脉，而我之于它亦然。只要我能将它护住，随从们便知道该围绕我重新集结。"),
	TRAIT_WHITE_STAG = span_info("白鹿的力量活在我体内！"),
	TRAIT_BAOTHA_FERTILITY_BOON = span_info("巴奥莎已在我身上留下印记。我的腹股沟处烙着清晰可见的痕迹，使我无论处于何种通常会妨碍受孕的生理状态，都仍然能够受孕。"),
	TRAIT_FUSILIER = span_suppradio("我受过安全使用烟火火药的训练。此外，这门技艺还能提升到<b><u>熟练工</u></b>之上。"),
	TRAIT_HEMOPHAGE = span_bloody("唯有灵火之血才能让我继续活下去……"),
	TRAIT_THINBLOOD = span_bloody("我血脉中的该隐诅咒已十分稀薄。唯有命髓能让我活下去，阳光与白银都是我的克星。"),
	TRAIT_CHASTITY_FULL = span_info("我的贞洁装置使我无法进行大多数插入式性行为。"),
	TRAIT_CHASTITY_CAGE = span_info("我的贞洁装置使我无法勃起，也无法进行插入式性行为。"),
	TRAIT_CHASTITY_PENIS_BLOCKED = span_info("我的贞洁装置阻止他人接触我的阴茎。"),
	TRAIT_CHASTITY_VAGINA_BLOCKED = span_info("我的贞洁装置阻止他人接触我的阴道。"),
	TRAIT_CHASTITY_ANAL = span_info("我的贞洁装置配有护板，能够保护我的肛门不被侵入。"),
	TRAIT_CHASTITY_SPIKED = span_info("我的贞洁装置上装有尖刺，始终压迫着我的私处。"),
	TRAIT_CHASTITY_LOCKED = span_info("我的贞洁装置已上锁，没有钥匙就绝不可能拆下。"),
	TRAIT_GANG_A = span_info("我是隆兹鼠帮的一员。"),
	TRAIT_GANG_B = span_info("我是布洛兹狼帮的一员。"),
	TRAIT_EXTREME_TEMPERATURE_IMMUNE = span_info("无论严寒还是酷热，极端温度都不会让我遭受不良影响，但火焰与冰霜本身依旧能伤害我。"),
	TRAIT_TRIBAL = span_info("我属于海岛上的部族。"),
	TRAIT_NATURALARMOR = span_info("我的皮肤天生坚韧，就连散在地上的铁蒺藜也扎不穿我的脚底。"),
	TRAIT_CLERGYRADICAL = span_info("我追随教士中的激进道路，舍弃旧有的虔信之路，转而钻研由自己主导的神迹之学。"),
	TRAIT_TRIBAL = span_info("我属于海岛上的部族。"),
	TRAIT_COMPLIANT = span_info("无论我如何努力，我都无法真正反抗他人。"),
	TRAIT_SELF_AWARE = span_info("我熟知自己的身体，天生便懂得各种疼痛意味着什么。"),
	TRAIT_BOGWALKER = span_info("沼泽的祝福庇佑着我。刺膝草与水蛭不会伤害我，而且在沼泽中除非全速奔跑，否则不会触发埋伏。"),
	TRAIT_DEADITE_RESISTANCE = span_info("我是在腐疫横行的土地上长大的。纵然染上死疫，我这副身子也能比旁人多撑一倍的时间才会转化。"),
	TRAIT_COLD_RESISTANCE = span_info("由于故乡的气候，我已对寒冷生出耐受力。"),
	TRAIT_HEAT_RESISTANCE = span_info("由于故乡的气候，我已对炎热生出耐受力。"),
	TRAIT_STEPPE_RIDER = span_info("童年时我常与马为伴，自小便被教会骑马。"),
	TRAIT_HEARTY_DRINKER = span_info("矮人的血在我血管中流淌！我爱喝上一口烈酒！"),
	TRAIT_BATTLE_CRY = span_info("在格隆恩，没有战吼便不算开战。一声战吼必能在战斗中得到眷顾！"),
	TRAIT_METICULOUS = span_info("在格伦泽尔霍夫特，我被教导要精打细算地利用手头有限的资源。制作对我来说更为容易。"),
	TRAIT_SLOW_METABOLISM = span_info("奥塔瓦的每个孩子都至少熬过一次饥荒。严寒的高山素来贫瘠。我的食量比他人更少。"),
	TRAIT_GOLD_AFFINITY = span_info("我来自纳莱迪之地，穿戴黄金令我精神振奋。那光泽让我想起更辉煌的时代。"),
	TRAIT_WATCHFUL = span_info("兹班图以扒手和窃贼闻名，且并非无凭。我对滑溜的手格外警惕。"),
	TRAIT_LOCAL_KNOWLEDGE = span_info("我在费伦提亚住得够久，足以避开此地的危险。"),
	TRAIT_SOFT_FOOTED = span_info("在遥远的风郡，走路声响大是不礼貌的。我的脚步轻柔而轻巧。"),
	TRAIT_ANCESTOR_GUARDIAN = span_info("在阿瓦尔，我们敬奉先祖，而他们护佑我们免遭危险。时不时的，他们会在战斗中指引我的手。"),
	TRAIT_LIGHT_SENSITIVITY = span_info("住在幽暗地域昏暗的洞窟中，使我的眼睛有所适应。虽然我在黑暗中看得清楚，但强光对我而言是克星！"),
	TRAIT_BITENORECOIL = span_info("我的獠牙坚固，啃咬时不会因反冲而退缩。"),
	TRAIT_FORBIDDEN_RESEARCH = span_info("我正在研习升格诸神的禁忌知识。")
))

// trait accessor defines
#define ADD_TRAIT(target, trait, source) \
	do { \
		var/list/_L; \
		if (!target.status_traits) { \
			target.status_traits = list(); \
			_L = target.status_traits; \
			_L[trait] = list(source); \
			SEND_SIGNAL(target, SIGNAL_ADDTRAIT(trait), trait); \
			SEND_GLOBAL_SIGNAL(COMSIG_ATOM_ADD_TRAIT, target, trait); \
		} else { \
			_L = target.status_traits; \
			if (_L[trait]) { \
				_L[trait] |= list(source); \
			} else { \
				_L[trait] = list(source); \
				SEND_SIGNAL(target, SIGNAL_ADDTRAIT(trait), trait); \
				SEND_GLOBAL_SIGNAL(COMSIG_ATOM_ADD_TRAIT, target, trait); \
			}; \
		} \
	} while (0)
#define REMOVE_TRAIT(target, trait, sources) \
	do { \
		var/list/_L = target.status_traits; \
		var/list/_S; \
		if (sources && !islist(sources)) { \
			_S = list(sources); \
		} else { \
			_S = sources; \
		}; \
		if (_L && _L[trait]) { \
			for (var/_T in _L[trait]) { \
				if ((!_S && (_T != ROUNDSTART_TRAIT)) || (_T in _S)) { \
					_L[trait] -= _T; \
				}; \
			};\
			if (!length(_L[trait])) { \
				_L -= trait; \
				SEND_SIGNAL(target, SIGNAL_REMOVETRAIT(trait), trait); \
				SEND_GLOBAL_SIGNAL(COMSIG_ATOM_REMOVE_TRAIT, target, trait); \
			}; \
			if (!length(_L)) { \
				target.status_traits = null; \
			}; \
		} \
	} while (0)
#define REMOVE_TRAITS_NOT_IN(target, sources) \
	do { \
		var/list/_L = target.status_traits; \
		var/list/_S = sources; \
		if (_L) { \
			for (var/_T in _L) { \
				_L[_T] &= _S; \
				if (!length(_L[_T])) { \
					_L -= _T; \
					SEND_SIGNAL(target, SIGNAL_REMOVETRAIT(_T), _T); \
					SEND_GLOBAL_SIGNAL(COMSIG_ATOM_REMOVE_TRAIT, target, trait); \
				}; \
			};\
			if (!length(_L)) { \
				target.status_traits = null\
			};\
		}\
	} while (0)

#define HAS_TRAIT(target, trait) (target.status_traits ? (target.status_traits[trait] ? TRUE : FALSE) : FALSE)
#define HAS_TRAIT_FROM(target, trait, source) (target.status_traits ? (target.status_traits[trait] ? (source in target.status_traits[trait]) : FALSE) : FALSE)
#define HAS_TRAIT_FROM_ONLY(target, trait, source) (HAS_TRAIT(target, trait) && (source in target._status_traits[trait]) && (length(target.status_traits[trait]) == 1))
#define HAS_TRAIT_NOT_FROM(target, trait, source) (HAS_TRAIT(target, trait) && (length(target.status_traits[trait] - source) > 0))

/*
Remember to update _globalvars/traits.dm if you're adding/removing/renaming traits.
*/

//mob traits
#define TRAIT_BLIND 			"blind"
#define TRAIT_MUTE				"mute"
#define TRAIT_ZOMBIE_SPEECH 	"zombie_speech"
#define TRAIT_GARGLE_SPEECH		"gargle_speech"
#define TRAIT_EMOTEMUTE			"emotemute"
#define TRAIT_DEAF				"deaf"
#define TRAIT_NEARSIGHT			"nearsighted"
#define TRAIT_FAT				"fat"
#define TRAIT_HUSK				"husk"
#define TRAIT_BADDNA			"baddna"
#define TRAIT_CLUMSY			"clumsy"
#define TRAIT_CHUNKYFINGERS		"chunkyfingers" //means that you can't use weapons with normal trigger guards.
#define TRAIT_GNARLYDIGITS		"gnarlydigits" //less aggressive version of chunky fingers to allow -some- fun.
#define TRAIT_DUMB				"dumb"
#define TRAIT_MONKEYLIKE		"monkeylike" //sets IsAdvancedToolUser to FALSE
#define TRAIT_NOTIGHTGRABMESSAGE "notightgrabmessage" // Hides grab tightening messages.
#define TRAIT_NOSSDINDICATOR "nossdindicator" // Hides the SSD indicator. Used with scrying.
#define TRAIT_NOSTRUGGLE "nostruggle" // Instant grabs on someone else.
#define TRAIT_OOZE_SUFFERING "ooze_suffering" // Held by a suffering ooze; dying now is permanent.
#define TRAIT_GARROTED "garroted" // Garrote-wired. Used for a snowflaked grab with item relevant tracking.
#define TRAIT_INDEXED "indexed" // Used in Indexer-mailing to prevent false-flags.
#define TRAIT_ACCUSED "accused" // Used in Indexer-mailing to prevent false-flags.
#define TRAIT_CBLOOD "cursedblood"  // Used in Indexer-mailing to prevent false-flags.
#define TRAIT_CONFESSED "confessed" // Used in Indexer-mailing to prevent false-flags. God, this is snowflakey.
#define TRAIT_BAGGED "bagged" // Black-bagged. More snowflaking.
#define TRAIT_IGNORESLOWDOWN	"忽略减速"
#define TRAIT_IGNOREDAMAGESLOWDOWN "忽略受伤减速"
#define TRAIT_RIGIDMOVEMENT		"忽略自然伤势减速"
#define TRAIT_DEATHCOMA			"死亡昏迷" //Causes death-like unconsciousness
#define TRAIT_DEATHS_DOOR		"死亡之门" //Shows the death's door overlay and lets the mob succumb regardless of health
#define TRAIT_RELAYING_ATTACKER "relaying_attacker"
#define TRAIT_FAKEDEATH			"假死" //Makes the owner appear as dead to most forms of medical examination
#define TRAIT_STUNIMMUNE		"stun_immunity"
#define TRAIT_STUNRESISTANCE    "stun_resistance"
#define TRAIT_SLEEPIMMUNE		"sleep_immunity"
#define TRAIT_PUSHIMMUNE		"push_immunity"
#define TRAIT_STABLEHEART		"stable_heart"
#define TRAIT_STABLELIVER		"stable_liver"
#define TRAIT_RESISTHEAT		"resist_heat"
#define TRAIT_RESISTHEATHANDS	"resist_heat_handsonly" //For when you want to be able to touch hot things, but still want fire to be an issue.
#define TRAIT_RESISTCOLD		"resist_cold"
#define TRAIT_RESISTHIGHPRESSURE	"resist_high_pressure"
#define TRAIT_RESISTLOWPRESSURE	"resist_low_pressure"
#define TRAIT_RADIMMUNE			"rad_immunity"
#define TRAIT_VIRUSIMMUNE		"virus_immunity"
#define TRAIT_PIERCEIMMUNE		"穿刺免疫"
#define TRAIT_CALTROPIMMUNE		"蒺藜免疫"
#define TRAIT_NODISMEMBER		"肢解免疫"
#define TRAIT_FIRE_RESIST		"fire_resistance" // 50% fire damage/heating reduction + 2x stack decay - use this for player-accessible fire resistance
#define TRAIT_NOFIRE			"nonflammable"
#define TRAIT_PEAK_GRAPPLER		"peak_grappler"
#define TRAIT_NOGUNS			"no_guns"
#define TRAIT_NOMETABOLISM		"no_metabolism"
#define TRAIT_LIMBATTACHMENT 	"limb_attach"
#define TRAIT_NOLIMBDISABLE		"no_limb_disable"
#define TRAIT_EASYLIMBDISABLE	"easy_limb_disable"
#define TRAIT_TOXINLOVER		"toxinlover"
#define TRAIT_HOLDBREATH		"hold_breath"
#define TRAIT_HOLY				"holy"
#define TRAIT_DEPRESSION		"depression"
#define TRAIT_JOLLY				"jolly"
#define TRAIT_NOCRITDAMAGE		"no_crit"
#define TRAIT_NOSLIPWATER		"noslip_water"
#define TRAIT_NOSLIPALL			"noslip_all"
#define TRAIT_NODEATH			"nodeath"
#define TRAIT_NOHARDCRIT		"nohardcrit"
#define TRAIT_NOSOFTCRIT		"nosoftcrit"
#define TRAIT_MINDSHIELD		"mindshield"
#define TRAIT_DISSECTED			"dissected"
#define TRAIT_SIXTHSENSE		"sixth_sense" //I can hear dead people
#define TRAIT_FEARLESS			"fearless"
#define TRAIT_PARALYSIS_L_ARM	"para-l-arm" //These are used for brain-based paralysis, where replacing the limb won't fix it
#define TRAIT_PARALYSIS_R_ARM	"para-r-arm"
#define TRAIT_PARALYSIS_L_LEG	"para-l-leg"
#define TRAIT_PARALYSIS_R_LEG	"para-r-leg"
#define TRAIT_CANNOT_OPEN_PRESENTS "cannot-open-presents"
#define TRAIT_PRESENT_VISION    "present-vision"
#define TRAIT_DISK_VERIFIER     "disk-verifier"
#define TRAIT_XRAY_VISION       "xray_vision"
#define TRAIT_THERMAL_VISION    "thermal_vision"
#define TRAIT_ABDUCTOR_TRAINING "abductor-training"
#define TRAIT_ABDUCTOR_SCIENTIST_TRAINING "abductor-scientist-training"
#define TRAIT_SURGEON           "surgeon"
#define TRAIT_STRONG_GRABBER	"strong_grabber"
#define TRAIT_MAGIC_CHOKE		"magic_choke"
#define TRAIT_SOOTHED_THROAT    "soothed-throat"
#define TRAIT_LAW_ENFORCEMENT_METABOLISM "law-enforcement-metabolism"
#define TRAIT_ALWAYS_CLEAN      "always-clean"
#define TRAIT_BOOZE_SLIDER      "booze-slider"
#define TRAIT_QUICK_CARRY		"quick-carry"
#define TRAIT_QUICKER_CARRY		"quicker-carry"
#define TRAIT_UNINTELLIGIBLE_SPEECH "unintelligible-speech"
#define TRAIT_LANGUAGE_BARRIER	"language-barrier"
#define TRAIT_UNSTABLE			"unstable"
#define TRAIT_OIL_FRIED			"oil_fried"
#define TRAIT_MEDICAL_HUD		"med_hud"
#define TRAIT_SECURITY_HUD		"sec_hud"
#define TRAIT_MEDIBOTCOMINGTHROUGH "medbot" //Is a medbot healing you
#define TRAIT_PASSTABLE			"passtable"
#define TRAIT_NOFLASH			"noflash" //Makes you immune to flashes
#define TRAIT_XENO_IMMUNE		"xeno_immune"//prevents xeno huggies implanting skeletons
#define TRAIT_DRUQK				"druqk"
#define TRAIT_BURIED_COIN_GIVEN "buried_coin_given" // prevents a human corpse from being used for a corpse multiple times
#define TRAIT_BLOODLOSS_IMMUNE "失血致死免疫" // can bleed, but will never die from blood loss
#define TRAIT_NO_BLEEDING "无出血" // bleeding wounds do not cause blood loss
#define TRAIT_NO_BLOODLOSS_EFFECTS "无失血影响" // being low on blood does not have any effects
#define TRAIT_NO_BLOOD_REGEN "无血液再生" // prevents blood regeneration for carbons and humans passively
#define TRAIT_NO_BITE "no_bite" //prevents biting
#define TRAIT_LEGENDARY_ALCHEMIST		"寻草专家"
#define TRAIT_STUCKITEMS "stuck_items" // Prevents removing items except for hand slots
/// Used to track if a player has rejected vampire convert
#define TRAIT_REFUSED_VAMP_CONVERT "refused_vampire_conversion"
/// makes your footsteps completely silent
#define TRAIT_SILENT_FOOTSTEPS "silent_footsteps"
#define TRAIT_SANDSTORM_GOGGLES "sandstorm_eyeprotection"
#define TRAIT_NO_VOICEPACK_OVERRIDE "DisablePrefVoicepacks" //Used for roles that should only be using their voicepacks added. MAKE sure you have a Fem+Masq one.
#define TRAIT_NOZIZORECRUIT "Non Recruitable NPC" //Non-user facing trait that prevents recruiting NPCs w/ gravemark, prevents exploits + edge cases
#define TRAIT_NPC_EXAMINE "NPC Examination" //Mindless NPC examination check, goes through armor.

//bodypart traits
#define TRAIT_PARALYSIS	"paralysis" //Used for limb-based paralysis and full body paralysis
#define TRAIT_BRITTLE "brittle" //The limb is more susceptible to fractures
#define TRAIT_FINGERLESS "fingerless" //The limb has no fingies
/// The mob-level effects of this limb's wounds (on_mob_gain/on_mob_loss) stay applied to the owner when the limb
#define TRAIT_PERSIST_WOUNDS "persist_wounds"

//item traits
#define TRAIT_NODROP "nodrop"
#define TRAIT_NOEMBED "noembed"
/// Visible on t-ray scanners if the atom/var/level == 1
#define TRAIT_T_RAY_VISIBLE "t-ray-visible"
/// you just can't
#define TRAIT_NO_TELEPORT "no-teleport"
/// For items you can't remove on wearing but can still hold freely
#define TRAIT_NO_SELF_UNEQUIP "no-self-unequip"
/// Items with this trait will not appear when examined. (only implemented for rings)
#define TRAIT_EXAMINE_SKIP "examine_skip"

//quirk traits
#define TRAIT_ALCOHOL_TOLERANCE	"alcohol_tolerance"
#define TRAIT_AGEUSIA			"ageusia"
#define TRAIT_HEAVY_SLEEPER		"heavy_sleeper"
#define TRAIT_NIGHT_VISION		"night_vision"
#define TRAIT_SPIRITUAL			"spiritual"
#define TRAIT_FAN_CLOWN			"fan_clown"
#define TRAIT_FAN_MIME			"fan_mime"
#define TRAIT_VORACIOUS			"voracious"
#define TRAIT_FREERUNNING		"freerunning"
#define TRAIT_SKITTISH			"skittish"
#define TRAIT_POOR_AIM			"poor_aim"
#define TRAIT_PROSOPAGNOSIA		"prosopagnosia"
#define TRAIT_TAGGER			"tagger"
#define TRAIT_PHOTOGRAPHER		"photographer"
#define TRAIT_MUSICIAN			"musician"
#define TRAIT_LIGHT_DRINKER		"light_drinker"
#define TRAIT_FRIENDLY			"friendly"
#define TRAIT_GRABWEAKNESS		"grab_weakness"
#define TRAIT_SNOB				"snob"

/*/mob/living/proc/on_trait_gain(trait, source)
	SEND_SIGNAL(src, COMSIG_TRAIT_GAIN, trait, source)
	switch(trait)
		if(TRAIT_COMMIE, TRAIT_CABAL, TRAIT_HORDE, TRAIT_DEPRAVED)
			if(ishuman(src))
				var/mob/living/carbon/human/H = src
				H.update_heretic_commune()

/mob/living/proc/on_trait_loss(trait, source)
	SEND_SIGNAL(src, COMSIG_TRAIT_LOSS, trait, source)
	switch(trait)
		if(TRAIT_COMMIE, TRAIT_CABAL, TRAIT_HORDE, TRAIT_DEPRAVED)
			if(ishuman(src))
				var/mob/living/carbon/human/H = src
				H.update_heretic_commune()*/

///The entity has AI 'access', so is either an AI, has an access wand, or is an admin ghost AI. Used to block off regular Silicons from things.
///This is put on the mob, it is used on the client for Admins but they are the exception as they use `isAdminGhostAI`.
#define TRAIT_AI_ACCESS "ai_access_trait"
#define TRAIT_UI_BLOCKED "uiblocked"
/// Prevents usage of manipulation appendages (picking, holding or using items, manipulating storage).
#define TRAIT_HANDS_BLOCKED "handsblocked"
/// This mob should never close UI even if it doesn't have a client
#define TRAIT_PRESERVE_UI_WITHOUT_CLIENT "preserve_ui_without_client"
//important_recursive_contents traits
/*
 * Used for movables that need to be updated, via COMSIG_ENTER_AREA and COMSIG_EXIT_AREA, when transitioning areas.
 * Use [/atom/movable/proc/become_area_sensitive(trait_source)] to properly enable it. How you remove it isn't as important.
 */
#define TRAIT_AREA_SENSITIVE "area-sensitive"
///every hearing sensitive atom has this trait
#define TRAIT_HEARING_SENSITIVE "hearing_sensitive"

#define TRAIT_CLAN_LEADER "clan_leader"
#define TRAIT_IN_FRENZY "in_frenzy"
#define TRAIT_VIOLATOR "违逆秘盟者"
#define TRAIT_TORPOR "永恒沉眠"
/// Trait given as a result of vampiric activities
#define VAMPIRE_TRAIT "vampire"
#define TABOO_TRAIT "taboo"
#define TRAIT_COVEN_BANE "coven_bane"
#define TRAIT_COVEN_RESISTANT "coven_resistance"
#define TRAIT_MOVEMENT_BLOCKED "movement_blocked"
/// Mobs that have this trait cannot be extinguished
#define TRAIT_NO_EXTINGUISH "no_extinguish"
#define TRAIT_EMPOWERED_UNARMED "Empowered Unarmed" // Temporary trait — next unarmed attack bypasses defense
