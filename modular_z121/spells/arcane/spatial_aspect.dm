#define Z121_SPATIAL_ATTUNEMENT "空间"
#define Z121_SPATIAL_ICON 'modular_z121/spells/arcane/spatial_magic.dmi'

/datum/magic_aspect/z121_spatial
	name = "空间术"
	latin_name = "主法相·空间"
	desc = "折叠距离，使人影错位，以空间裂隙斩伤敌人，也能开辟随身储物的空间。精通此道的法师还可在两地之间开启传送门。"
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
		/datum/action/cooldown/spell/z121/self/spatial_storage,
		/datum/action/cooldown/spell/z121/self/storage_spell,
	)
	variants = list("mastery" = list(VARIANT_ADDITIVE = /datum/action/cooldown/spell/z121/self/z121_portal))

/datum/magic_aspect/z121_spatial/revoke_spells(datum/mind/target, list/skip_spells)
	var/datum/action/cooldown/spell/z121/self/storage_spell/storage = target.get_spell(/datum/action/cooldown/spell/z121/self/storage_spell)
	if(storage && storage.source_aspect != type)
		// 绑定时会沿用已学的储物术，解绑时也应保留该实例和其中的物品。
		skip_spells = (skip_spells || list()) | storage.type
	return ..(target, skip_spells)

/datum/mind/RemoveSpell(datum/spell)
	if(spell != /datum/action/cooldown/spell/z121/self/storage_spell || !("[spell]" in z121_confirming_picker?.staged_unbind_utilities))
		return ..()
	var/datum/action/cooldown/spell/z121/self/storage_spell/storage = get_spell(spell)
	if(!storage?.utility_learned || !has_aspect(/datum/magic_aspect/z121_spatial))
		return ..()
	// 只退还实用法术点。空间法相继续授予同一个实例，已存的物品仍可取出。
	storage.utility_learned = FALSE
	mark_spell_source_aspect(storage, /datum/magic_aspect/z121_spatial)
	return TRUE

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture
	name = "空间碎裂"
	desc = "周身 5×5 范围内出现裂纹，脚下留空。裂纹随你移动，2 秒后同时碎裂。所有被击中的生物各受到 60 点斩击伤害和 20 点真实伤害，存活者的移动速度降低 25%，持续 5 秒。友方也会受到影响。"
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
	var/list/offsets = list()
	for(var/dx in -2 to 2)
		for(var/dy in -2 to 2)
			if(dx || dy)
				offsets += list(list(dx, dy))
	return offsets

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/get_sweep_bands()
	return list(get_pattern_offsets())

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/on_pattern_turf(turf/tile, mob/living/caster, facing)
	new /obj/effect/temp_visual/telegraph/z121_spatial_fracture/burst(tile)

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/can_strike_victim(mob/living/caster, mob/living/victim)
	return victim.stat != DEAD && !(victim.status_flags & GODMODE)

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture/on_hit_target(mob/living/caster, mob/living/victim, facing)
	z121_highwayman_true_damage(caster, victim, 20, BRUTE, caster.zone_selected)
	if(!QDELETED(victim) && victim.stat != DEAD)
		victim.apply_status_effect(/datum/status_effect/z121_arrow_frost/spatial_drag)

/datum/status_effect/z121_arrow_frost/spatial_drag
	id = "z121_spatial_drag"
	duration = 5 SECONDS
	slow_factor = 4 / 3
	alert_type = /atom/movable/screen/alert/status_effect/z121_spatial_drag

/atom/movable/screen/alert/status_effect/z121_spatial_drag
	name = "空间迟滞"
	desc = "脚下的空间被拉长了，我的移动速度降低 25%。"
	icon = Z121_SPATIAL_ICON
	icon_state = "spatial_fracture"

/datum/action/cooldown/spell/projectile/z121_spatial_slash
	name = "空间斩"
	desc = "引导 1 秒后，沿瞄准方向斩开空间。蓄力或蓄满待发时，受击、踢击和精准诱招均无法打断空间斩，期间你也无法闪避或招架。裂刃发射后隐形 1 秒，再用 0.3 秒显形。直射造成 60 点斩击伤害和 10 点真实伤害。按替代模式键（默认 Shift+G）可切换为弧射，造成 40 点斩击伤害和 10 点真实伤害。"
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
	charge_time = CHARGETIME_MINOR
	blocks_defense_while_channeling = TRUE
	charge_sound = 'sound/magic/charging.ogg'
	cast_range = SPELL_RANGE_PROJECTILE
	projectile_type = /obj/projectile/magic/z121_spatial_slash
	projectile_type_arc = /obj/projectile/magic/z121_spatial_slash/arc

/datum/action/cooldown/spell/projectile/z121_spatial_slash/apply_charge_intent()
	..()
	// 起手时通用流程已注册踢击中断，换手、死亡等监听继续由该流程管理。
	UnregisterSignal(owner, COMSIG_MOB_KICKED_SUCCESSFUL)

/mob/living/carbon/human/interrupt_spell_channel()
	if(istype(channeling_spell, /datum/action/cooldown/spell/projectile/z121_spatial_slash))
		return FALSE
	return ..()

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

/datum/action/cooldown/spell/z121/self/spatial_storage
	name = "存储空间"
	desc = "打开一个随身的 5×5 背包空间。物品按实际大小占格，关闭后仍会保留。你死亡或失去此法术时，存放的物品会立刻落在脚下。"
	button_icon = 'modular_z121/icon/custompell.dmi'
	button_icon_state = "storage"
	attunement_school = Z121_SPATIAL_ATTUNEMENT
	spell_color = GLOW_COLOR_ARCANE
	invocations = list("为我开辟一方储物之境！")
	invocation_type = INVOCATION_SHOUT
	associated_skill = /datum/skill/magic/arcane
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN
	gesture_required = TRUE
	charge_required = TRUE
	charge_time = 0.5 SECONDS
	charge_slowdown = 0
	hold_drain = 0
	cooldown_time = 1 SECONDS
	primary_resource_cost = 3
	sound = 'sound/foley/equip/rummaging-01.ogg'
	var/obj/effect/z121_spatial_pocket/pocket

/datum/action/cooldown/spell/z121/self/spatial_storage/z121_apply(atom/cast_on)
	var/mob/living/caster = owner
	var/turf/caster_turf = get_turf(caster)
	if(cast_on != caster || !caster?.client || caster.stat != CONSCIOUS || !caster_turf)
		return FALSE
	if(QDELETED(pocket))
		pocket = new(caster)
	pocket.last_opened_at = caster_turf
	return pocket.storage.show_to(caster)

/datum/action/cooldown/spell/z121/self/spatial_storage/Remove(mob/living/remove_from)
	QDEL_NULL(pocket)
	return ..()

// 让网格内的物品能从施法者身上取出，同时避免把空间本身当作可掉落的背包。
/obj/effect/z121_spatial_pocket
	name = "存储空间"
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/datum/component/storage/concrete/roguetown/z121_spatial/storage
	var/turf/last_opened_at

/obj/effect/z121_spatial_pocket/Initialize(mapload)
	. = ..()
	storage = AddComponent(/datum/component/storage/concrete/roguetown/z121_spatial)
	if(isliving(loc))
		RegisterSignal(loc, COMSIG_LIVING_DEATH, PROC_REF(spill_contents))

/obj/effect/z121_spatial_pocket/proc/spill_contents()
	SIGNAL_HANDLER
	storage.close_all()
	var/mob/living/caster = loc
	if(istype(caster) && caster.active_storage == storage)
		caster.active_storage = null // 离线角色没有客户端，原生关闭流程会跳过。
	storage.do_quick_empty(get_turf(src) || last_opened_at)

/obj/effect/z121_spatial_pocket/Destroy()
	spill_contents()
	storage = null
	last_opened_at = null
	return ..()

/datum/component/storage/concrete/roguetown/z121_spatial
	screen_max_rows = 5
	screen_max_columns = 5
	max_w_class = WEIGHT_CLASS_NORMAL

/datum/component/storage/concrete/roguetown/z121_spatial/show_to(mob/user)
	var/atom/pocket = parent
	if(!user || user != pocket.loc || user.stat == DEAD)
		return FALSE
	return ..()

/datum/component/storage/concrete/roguetown/z121_spatial/handle_item_insertion(obj/item/storing, prevent_warning, mob/user, datum/component/storage/remote, params, storage_click)
	// 部分物品存入前有读条，完成时施法者可能已经死亡、关闭界面或失去法术。
	if(QDELETED(src) || !user || user.active_storage != src || user.stat == DEAD)
		return FALSE
	if(!can_be_inserted(storing, prevent_warning, user, params = params, storage_click = storage_click))
		return FALSE
	return ..()

#undef Z121_SPATIAL_ICON
#undef Z121_SPATIAL_ATTUNEMENT
