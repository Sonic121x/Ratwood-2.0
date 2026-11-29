#define Z121_SPATIAL_ATTUNEMENT "空间"
#define Z121_SPATIAL_ICON 'modular_z121/spells/arcane/spatial_magic.dmi'

/datum/magic_aspect/z121_spatial
	name = "空间术"
	latin_name = "主法相·空间"
	desc = "折叠距离，使人影错位，以空间裂隙斩伤敌人。精通此道的法师还可在两地之间开启传送门。"
	aspect_type = ASPECT_MAJOR
	attuned_name = Z121_SPATIAL_ATTUNEMENT
	school_color = GLOW_COLOR_ARCANE
	binding_chants = list("我丈量此身与彼处。", "愿远近相叠，使歧路交汇。", "空间，与我缔结！")
	unbinding_chants = list("我松开相叠的边界。", "让歧路各归其位。", "空间，离我而去！")
	fixed_spells = list(
		/datum/action/cooldown/spell/z121/invoked/yixinghuanying,
		/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture,
		/datum/action/cooldown/spell/projectile/z121_spatial_slash,
		/datum/action/cooldown/spell/z121_spatial_blur,
	)
	variants = list("mastery" = list(VARIANT_ADDITIVE = /datum/action/cooldown/spell/z121/self/z121_portal))

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture
	name = "空间碎裂"
	desc = "令周身八格的空间出现裂纹。裂纹随你移动，两秒后同时碎裂，对其中的敌友各造成 60 点斩击伤害和 20 点真实伤害。"
	button_icon = Z121_SPATIAL_ICON
	button_icon_state = "spatial_fracture"
	attunement_school = Z121_SPATIAL_ATTUNEMENT
	spell_color = GLOW_COLOR_ARCANE
	invocations = list("四方俱裂！")
	associated_skill = /datum/skill/magic/arcane
	spell_tier = 2
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN
	primary_resource_cost = SPELLCOST_MAJOR_AOE
	cooldown_time = 30 SECONDS
	committed_strike = FALSE
	windup_time = 2 SECONDS
	sweep_step = 0
	damage = 60
	damage_structures = FALSE
	expose_caster_on_deflect = FALSE
	telegraph_type = /obj/effect/temp_visual/telegraph/z121_spatial_fracture
	spell_impact_intensity = SPELL_IMPACT_MEDIUM

/obj/effect/temp_visual/telegraph/z121_spatial_fracture
	icon = Z121_SPATIAL_ICON
	icon_state = "fracture_warning"
	light_color = GLOW_COLOR_ARCANE
	duration = 3 SECONDS

/obj/effect/temp_visual/telegraph/z121_spatial_fracture/Initialize(mapload, custom_duration)
	. = ..()
	// 同一地格的预警与爆裂沿同一道裂纹展开，相邻地格交错朝向。
	var/matrix/rotation = matrix()
	rotation.Turn(90 * ((x % 2) + 2 * (y % 2)))
	transform = rotation

/obj/effect/temp_visual/telegraph/z121_spatial_fracture/burst
	icon_state = "fracture_burst"
	duration = 0.5 SECONDS
	fade_time = 0.2 SECONDS

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/get_pattern_offsets()
	return list(list(-1, -1), list(0, -1), list(1, -1), list(-1, 0), list(1, 0), list(-1, 1), list(0, 1), list(1, 1))

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/get_sweep_bands()
	return list(get_pattern_offsets())

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/on_pattern_turf(turf/tile, mob/living/caster, facing)
	new /obj/effect/temp_visual/telegraph/z121_spatial_fracture/burst(tile)

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/can_strike_victim(mob/living/caster, mob/living/victim)
	return victim.stat != DEAD && !(victim.status_flags & GODMODE)

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/on_hit_target(mob/living/caster, mob/living/victim, facing)
	z121_highwayman_true_damage(caster, victim, 20, BRUTE, caster.zone_selected)

/datum/action/cooldown/spell/projectile/z121_spatial_slash
	name = "空间斩"
	desc = "沿瞄准方向斩开空间。直射命中造成 60 点斩击伤害和 10 点真实伤害；按替代模式键（默认 Shift+G）切换弧射，造成 40 点斩击伤害和 10 点真实伤害。"
	button_icon = Z121_SPATIAL_ICON
	button_icon_state = "spatial_slash"
	attunement_school = Z121_SPATIAL_ATTUNEMENT
	spell_color = GLOW_COLOR_ARCANE
	invocations = list("断界！")
	invocation_type = INVOCATION_SHOUT
	associated_skill = /datum/skill/magic/arcane
	spell_tier = 2
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN
	primary_resource_cost = SPELLCOST_MAJOR_PROJECTILE
	cooldown_time = 8 SECONDS
	charge_required = TRUE
	charge_time = 1.5 SECONDS
	charge_swingdelay_type = SWINGDELAY_CANCEL
	charge_sound = 'sound/magic/charging.ogg'
	cast_range = SPELL_RANGE_PROJECTILE
	projectile_type = /obj/projectile/magic/z121_spatial_slash
	projectile_type_arc = /obj/projectile/magic/z121_spatial_slash/arc

/obj/projectile/magic/z121_spatial_slash
	name = "空间斩"
	icon = Z121_SPATIAL_ICON
	icon_state = "slash_wave"
	damage = 60
	damage_type = BRUTE
	nodamage = FALSE
	flag = "slash"
	woundclass = BCLASS_CUT
	range = SPELL_RANGE_PROJECTILE
	speed = MAGE_PROJ_MEDIUM
	guard_deflectable = TRUE
	hitsound = 'sound/combat/hits/bladed/smallslash (1).ogg'

/obj/projectile/magic/z121_spatial_slash/arc
	name = "弧射空间斩"
	damage = 40
	arcshot = TRUE

/obj/projectile/magic/z121_spatial_slash/on_hit(atom/target, blocked = FALSE, shield_zone)
	if(!isliving(target))
		return ..()
	var/mob/living/victim = target
	// 持盾拦截会传入第三个参数；普通护甲只扣减物理段。
	if(shield_zone || (victim.status_flags & GODMODE))
		return BULLET_ACT_BLOCK
	if(victim.anti_magic_check())
		victim.visible_message(span_warning("[src]在[victim]身前消散了！"))
		playsound(victim, 'sound/magic/magic_nulled.ogg', 80, TRUE)
		return BULLET_ACT_BLOCK
	. = ..()
	if(. == BULLET_ACT_HIT && !QDELETED(victim))
		z121_highwayman_true_damage(firer, victim, 10, BRUTE, def_zone)

/datum/action/cooldown/spell/z121_spatial_blur
	name = "空间模糊"
	desc = "使自己或另一名活着的人形目标的身影错位。普通闪避判定提高 15 个百分点，持续 3 分钟。再次施放可刷新持续时间。"
	button_icon = Z121_SPATIAL_ICON
	button_icon_state = "spatial_blur"
	attunement_school = Z121_SPATIAL_ATTUNEMENT
	spell_color = GLOW_COLOR_ARCANE
	invocations = list("身影相错！")
	invocation_type = INVOCATION_WHISPER
	associated_skill = /datum/skill/magic/arcane
	spell_tier = 2
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z
	primary_resource_cost = SPELLCOST_STAT_BUFF
	cooldown_time = 90 SECONDS
	charge_required = TRUE
	charge_time = CHARGETIME_MINOR
	cast_range = SPELL_RANGE_GROUND
	self_cast_possible = TRUE

/datum/action/cooldown/spell/z121_spatial_blur/is_valid_target(atom/cast_on)
	var/mob/living/carbon/human/target = cast_on
	return istype(target) && target.stat != DEAD && ..()

/datum/action/cooldown/spell/z121_spatial_blur/cast(atom/cast_on)
	. = ..()
	if(!is_valid_target(cast_on))
		return FALSE
	var/mob/living/carbon/human/target = cast_on
	target.apply_status_effect(/datum/status_effect/buff/z121_spatial_blur)
	target.visible_message(span_notice("[target]的身影微微错开，轮廓变得模糊。"), span_notice("我的身影与脚步错开了半拍。"))
	return TRUE

/datum/status_effect/buff/z121_spatial_blur
	id = "z121_spatial_blur"
	duration = 3 MINUTES
	alert_type = /atom/movable/screen/alert/status_effect/buff/z121_spatial_blur

/atom/movable/screen/alert/status_effect/buff/z121_spatial_blur
	name = "空间模糊"
	desc = "我的身影与实际位置略有偏差，普通闪避判定提高 15 个百分点。"
	icon = Z121_SPATIAL_ICON
	icon_state = "spatial_blur"

#undef Z121_SPATIAL_ICON
#undef Z121_SPATIAL_ATTUNEMENT
