/datum/reagent/consumable
	/// Brew buff this drink grants while it is in the body, if any.
	var/datum/status_effect/buff/brew/brew_buff

/// Applies this drink's brew buff. Fresh sips start the buff, later ticks only keep it going.
/datum/reagent/consumable/proc/apply_brew(mob/living/drinker, fresh = FALSE)
	if(!brew_buff)
		return
	if(fresh || drinker.has_status_effect(brew_buff))
		drinker.apply_status_effect(brew_buff)

/// Slowly mends a drinker. Beastly drinkers are singed by beast_burn instead.
/datum/reagent/consumable/proc/brew_mend(mob/living/carbon/drinker, mend_amount, oxygen_amount, wound_amount = 1, beast_burn = 0.5)
	if(drinker.mob_biotypes & MOB_BEAST)
		drinker.adjustFireLoss(beast_burn * REAGENTS_EFFECT_MULTIPLIER)
		return
	drinker.adjustBruteLoss(-mend_amount * REAGENTS_EFFECT_MULTIPLIER)
	drinker.adjustFireLoss(-mend_amount * REAGENTS_EFFECT_MULTIPLIER)
	drinker.adjustOxyLoss(-oxygen_amount, 0)
	if(length(drinker.get_wounds()) && drinker.heal_wounds(wound_amount))
		drinker.update_damage_overlays()

/datum/status_effect/buff/brew
	id = "brew"
	duration = 10 MINUTES

/datum/status_effect/buff/brew/on_apply()
	// Only one brew can be felt at a time, the newest one wins
	for(var/datum/status_effect/buff/brew/other_brew in owner.status_effects?.Copy())
		if(other_brew != src)
			qdel(other_brew)
	return ..()

/atom/movable/screen/alert/status_effect/buff/fyreball
	name = "焰球耐力"
	desc = "烧得真痛快……"
	icon_state = "drunk"

/datum/status_effect/buff/fyreball
	id = "fyreball"
	alert_type = /atom/movable/screen/alert/status_effect/buff/fyreball
	effectedstats = list(STATKEY_WIL = 1)
	duration = 2 MINUTES

/datum/status_effect/buff/fyreball/on_creation(mob/living/new_owner)
	if(HAS_TRAIT(new_owner, TRAIT_NOHUNGER))
		return FALSE
	. = ..()

/datum/status_effect/buff/brew/ravox_calm
	id = "ravoxcalm"
	alert_type = /atom/movable/screen/alert/status_effect/buff/brew/ravox_calm
	effectedstats = list(STATKEY_SPD = 1, STATKEY_CON = 1)

/datum/status_effect/buff/brew/perception
	id = "pertea"
	alert_type = /atom/movable/screen/alert/status_effect/buff/brew/per
	effectedstats = list(STATKEY_PER = 1)

/datum/status_effect/buff/brew/constitution
	id = "contea"
	alert_type = /atom/movable/screen/alert/status_effect/buff/brew/con
	effectedstats = list(STATKEY_CON = 1)

/datum/status_effect/buff/brew/willpower
	id = "wiltea"
	alert_type = /atom/movable/screen/alert/status_effect/buff/brew/wil
	effectedstats = list(STATKEY_WIL = 1)

/datum/status_effect/buff/brew/intelligence
	id = "inttea"
	alert_type = /atom/movable/screen/alert/status_effect/buff/brew/int
	effectedstats = list(STATKEY_INT = 1)

/atom/movable/screen/alert/status_effect/buff/brew
	desc = "一剂草药茶让你的身体更强健。"
	icon_state = "buff"

/atom/movable/screen/alert/status_effect/buff/brew/ravox_calm
	name = "拉沃克斯之静"

/atom/movable/screen/alert/status_effect/buff/brew/per
	name = "目光敏锐"

/atom/movable/screen/alert/status_effect/buff/brew/con
	name = "体魄强健"

/atom/movable/screen/alert/status_effect/buff/brew/wil
	name = "意志如钢"

/atom/movable/screen/alert/status_effect/buff/brew/int
	name = "头脑清明"

/datum/status_effect/debuff/baothaforget
	id = "baothaforget"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/baothaforget
	effectedstats = list(STATKEY_INT = -5)
	duration = 3 MINUTES

/atom/movable/screen/alert/status_effect/debuff/baothaforget
	name = "遭唾弃的放纵"
	desc = "记忆和才智都离你而去。仿佛只有眼下这一刻还重要。"
	icon_state = "debuff"

/datum/stressevent/bittertea
	timer = 2 MINUTES
	stressadd = 1
	desc = span_red("呸！这东西苦得几乎咽不下去！")
