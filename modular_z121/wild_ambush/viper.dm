/datum/intent/simple/bite/z121_viper
	name = "毒牙"
	attack_verb = list("咬了")
	blade_class = BCLASS_STAB
	item_d_type = "stab"
	penfactor = PEN_NONE
	reach = 1
	swingdelay = 0.3 SECONDS
	clickcd = 2.5 SECONDS

/mob/living/simple_animal/hostile/retaliate/rogue/z121_viper
	name = "毒蛇"
	desc = "一条覆着细密软鳞的毒蛇。扑咬前，它会发出短促的嘶声。"
	icon = 'modular_z121/wild_ambush/viper.dmi'
	icon_state = "z121_viper"
	icon_living = "z121_viper"
	icon_dead = "z121_viper_dead"
	footstep_type = null
	mob_size = MOB_SIZE_SMALL
	mob_biotypes = MOB_ORGANIC | MOB_BEAST | MOB_REPTILE
	faction = list("z121_viper")
	health = 45
	maxHealth = 45
	max_stamina = 100
	STASTR = 4
	STACON = 4
	STASPD = 11
	base_intents = list(/datum/intent/simple/bite/z121_viper)
	attack_verb_continuous = "咬了"
	attack_verb_simple = "咬"
	attack_sound = list('sound/vo/mobs/snake/hiss.ogg')
	melee_damage_lower = 5
	melee_damage_upper = 8
	d_type = "stab"
	armor_penetration = PEN_NONE
	obj_damage = 0
	d_intent = INTENT_DODGE
	mob_can_dodge = TRUE
	mob_can_parry = FALSE
	dodgetime = 3 SECONDS

	// 伏击通过 GiveTarget 指派目标，仅使用原生敌对动物 AI。
	ai_controller = null
	aggressive = TRUE
	deaggroprob = 0
	minimum_distance = 1
	retreat_distance = null
	move_to_delay = 0.6 SECONDS
	aggro_vision_range = 9
	wander = FALSE
	food_type = null
	pooptype = null
	// 在两次 AI 更新之间检查近身距离，实际出手仍受毒牙冷却限制。
	rapid_melee = 4
	COOLDOWN_DECLARE(bite_cooldown)

	butcher_results = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/steak = 1,
		/obj/item/alch/viscera = 1,
	)
	botched_butcher_results = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/steak = 1,
	)
	perfect_butcher_results = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/steak = 2,
		/obj/item/alch/viscera = 1,
	)

/mob/living/simple_animal/hostile/retaliate/rogue/z121_viper/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_MOB_AFTERATTACK_SUCCESS, PROC_REF(inject_venom))

/mob/living/simple_animal/hostile/retaliate/rogue/z121_viper/PickTarget(list/Targets)
	if(target && (target in Targets))
		return target
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_viper/on_enemy_destroyed(datum/source)
	// 父类会直接清空被删除的目标，先启动伏击脱战计时。
	if(source == target)
		LoseTarget()
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_viper/AttackingTarget()
	if(AIStatus != AI_ON || !can_act || swinging || incapacitated() || COOLDOWN_TIMELEFT(src, bite_cooldown))
		return FALSE
	if(QDELETED(target) || !isliving(target) || !isturf(target.loc) || !Adjacent(target) || !CanAttack(target))
		return FALSE
	// attack_animal 在嘶声后等待 swingdelay，再检查原受击者的距离和防御。
	COOLDOWN_START(src, bite_cooldown, a_intent.clickcd)
	walk(src, 0)
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/z121_viper/proc/inject_venom(mob/living/source, mob/living/victim)
	SIGNAL_HANDLER
	// 使用伤害结算传回的受击者，避免攻击期间换目标导致注毒错位。
	if(!QDELETED(victim) && victim.reagents)
		victim.reagents.add_reagent(/datum/reagent/toxin/venom, 2)
