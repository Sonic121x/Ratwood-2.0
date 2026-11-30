#define Z121_SPATIAL_ATTUNEMENT "空间"
#define Z121_SPATIAL_ICON 'modular_z121/spells/arcane/spatial_magic.dmi'
#define Z121_SPATIAL_FRACTURE_DAMAGE 60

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
		/datum/action/cooldown/spell/blink/z121_spatial,
	)
	variants = list("mastery" = list(VARIANT_ADDITIVE = /datum/action/cooldown/spell/z121/self/z121_portal))

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture
	name = "空间碎裂"
	desc = "周身 5×5 范围内出现裂纹，脚下留空。裂纹随你移动，2 秒后同时碎裂。波及的敌友各受到 60 点斩击伤害和 20 点真实伤害。对墙壁、门窗等建筑的物理伤害为三倍，基础值为 180 点。"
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
	damage = Z121_SPATIAL_FRACTURE_DAMAGE
	structure_damage = 3 * Z121_SPATIAL_FRACTURE_DAMAGE
	damage_structures = FALSE // 建筑在本次生物命中结算后统一受伤，避免击碎掩体时伤到其后的目标。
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
	var/list/offsets = list()
	for(var/dx in -2 to 2)
		for(var/dy in -2 to 2)
			if(dx || dy)
				offsets += list(list(dx, dy))
	return offsets

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/get_sweep_bands()
	return list(get_pattern_offsets())

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/get_pattern_turfs(mob/living/caster, facing, list/offs)
	var/turf/origin = get_pattern_origin(caster)
	var/list/tiles = list()
	if(!origin)
		return tiles
	for(var/list/offset in (offs || get_pattern_offsets()))
		var/list/rotated = rotate_offset(offset[1], offset[2], facing)
		var/turf/tile = locate(origin.x + rotated[1], origin.y + rotated[2], origin.z)
		if(tile && (!tile.density || iswallturf(tile)) && !path_blocked(origin, tile))
			tiles += tile
	return tiles

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/draw_offsets(mob/living/caster, facing, list/indicator, list/offs)
	telegraph_apply(indicator, get_pattern_turfs(caster, facing, offs), telegraph_type)

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/execute_hits(mob/living/caster, facing, list/indicator, atom/movable/visual)
	var/list/impact_tiles
	if(!QDELETED(caster) && caster.stat == CONSCIOUS)
		impact_tiles = get_pattern_turfs(caster, facing)
	..()
	for(var/turf/tile as anything in impact_tiles)
		damage_obstacles(tile)
		if(iswallturf(tile))
			new /obj/effect/temp_visual/telegraph/z121_spatial_fracture/burst(tile)
			tile.take_damage(structure_damage, BRUTE, "blunt")

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/on_pattern_turf(turf/tile, mob/living/caster, facing)
	new /obj/effect/temp_visual/telegraph/z121_spatial_fracture/burst(tile)

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/can_strike_victim(mob/living/caster, mob/living/victim)
	return victim.stat != DEAD && !(victim.status_flags & GODMODE)

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/on_hit_target(mob/living/caster, mob/living/victim, facing)
	z121_highwayman_true_damage(caster, victim, 20, BRUTE, caster.zone_selected)

/datum/action/cooldown/spell/projectile/z121_spatial_slash
	name = "空间斩"
	desc = "沿瞄准方向斩开空间。裂刃在发射后的前 1 秒完全透明，随后在 0.3 秒内显形。直射命中造成 60 点斩击伤害和 10 点真实伤害；按替代模式键（默认 Shift+G）切换弧射，造成 40 点斩击伤害和 10 点真实伤害。"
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
	alpha = 0
	damage = 60
	damage_type = BRUTE
	nodamage = FALSE
	flag = "slash"
	woundclass = BCLASS_CUT
	range = SPELL_RANGE_PROJECTILE
	speed = MAGE_PROJ_MEDIUM
	guard_deflectable = TRUE
	hitsound = 'sound/combat/hits/bladed/smallslash (1).ogg'
	var/reveal_at

/obj/projectile/magic/z121_spatial_slash/fire(angle, atom/direct_target)
	reveal_at = world.time + 1 SECONDS
	return ..()

/obj/projectile/magic/z121_spatial_slash/process()
	// 弹体每步都会重设位移动画，按发射时间更新透明度以免渐显被位移打断。
	if(alpha < 255 && world.time > reveal_at)
		alpha = min(255, round(255 * (world.time - reveal_at) / (0.3 SECONDS)))
	return ..()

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

// 法相改版前的闪现参数，位移与特效沿用现有普通闪现。
/datum/action/cooldown/spell/blink/z121_spatial
	name = "闪现术"
	attunement_school = Z121_SPATIAL_ATTUNEMENT
	spell_color = GLOW_COLOR_ARCANE
	cast_range = 5
	charge_time = 0.3 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	cooldown_time = 16 SECONDS
	primary_resource_cost = 30
	invocations = list("闪烁吧，传跃于此！")

/datum/action/cooldown/spell/blink/z121_spatial/can_cast_spell(feedback = TRUE)
	if(!..())
		return FALSE
	var/mob/living/carbon/human/caster = owner
	if(caster.handcuffed || caster.buckled?.buckle_blocks_spells || !caster.has_active_hand())
		if(feedback)
			to_chat(caster, span_warning("我无法做出闪现术的手势。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/blink/z121_spatial/before_cast(atom/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	var/turf/start = get_turf(owner)
	var/turf/destination = get_turf(cast_on)
	if(!start || !destination || start.z != destination.z)
		return . | SPELL_CANCEL_CAST
	for(var/turf/tile in getline(start, destination))
		var/area/crossed_area = get_area(tile)
		if(crossed_area.noteleport)
			to_chat(owner, span_warning("这片区域阻断了闪现术的去路。"))
			return . | SPELL_CANCEL_CAST

#undef Z121_SPATIAL_ICON
#undef Z121_SPATIAL_FRACTURE_DAMAGE
#undef Z121_SPATIAL_ATTUNEMENT
