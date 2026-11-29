/datum/magic_aspect/z121_reconnaissance
	name = "侦察术"
	latin_name = "次法相·侦察"
	desc = "从四道侦察法术中任选两道，窥见四周、看穿障碍、追寻熟人的踪迹，或借同伴的双眼观察远处。"
	aspect_type = ASPECT_MINOR
	school_color = GLOW_COLOR_ARCANE
	binding_chants = list("让隐匿之物显于我眼前。", "侦察，与我同在！")
	unbinding_chants = list("我收回远望的目光。", "侦察，离我而去！")
	pointbuy_budget = 2
	pointbuy_spells = list(
		/datum/action/cooldown/spell/z121/invoked/insight_all_things,
		/datum/action/cooldown/spell/z121/invoked/xray_vision,
		/datum/action/cooldown/spell/z121/self/locate_person,
		/datum/action/cooldown/spell/z121/self/sensory_sharing,
	)

/datum/magic_aspect/z121_group
	name = "群体术"
	latin_name = "次法相·群体"
	desc = "从六道群体法术中任选两道，让身旁的同伴共享法术效果，或以心声相通。"
	aspect_type = ASPECT_MINOR
	school_color = GLOW_COLOR_BUFF
	binding_chants = list("愿此咒及于同行之人。", "群体，与我同在！")
	unbinding_chants = list("我收回分予众人的魔力。", "群体，离我而去！")
	pointbuy_budget = 2
	pointbuy_spells = list(
		/datum/action/cooldown/spell/z121/invoked/group_darkvision,
		/datum/action/cooldown/spell/z121/invoked/group_enlarge,
		/datum/action/cooldown/spell/z121/invoked/group_shrink,
		/datum/action/cooldown/spell/z121/invoked/group_longstrider,
		/datum/action/cooldown/spell/z121/self/group_mindlink,
		/datum/action/cooldown/spell/z121/invoked/group_leap,
	)

/datum/magic_aspect/z121_phantasmal_creation
	name = "幻造术"
	latin_name = "次法相·幻造"
	desc = "从五道法术中任选三道。你可以为一桌幻宴裁制礼服，让记忆中的兵刃重现掌中，也可以用魔力充饥、为旅人盛一杯清水。"
	aspect_type = ASPECT_MINOR
	school_color = GLOW_COLOR_ARCANE
	binding_chants = list("愿心中所绘，在我手中成形。", "幻造，与我同在！")
	unbinding_chants = list("我收起描摹万物的画笔。", "幻造，离我而去！")
	pointbuy_budget = 3
	pointbuy_spells = list(
		/datum/action/cooldown/spell/z121/self/illusory_food,
		/datum/action/cooldown/spell/z121/self/illusory_attire,
		/datum/action/cooldown/spell/z121/self/projection_spell,
		/datum/action/cooldown/spell/z121/invoked/magic_satiety,
		/datum/action/cooldown/spell/z121/invoked/clearwater_spring,
	)
