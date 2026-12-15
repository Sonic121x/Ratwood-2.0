#define Z121_SPATIAL_ATTUNEMENT "空间"
#define Z121_SPATIAL_ICON 'modular_z121/spells/arcane/spatial_magic.dmi'

/datum/magic_aspect/z121_spatial
	name = "空间术"
	latin_name = "主法相·空间"
	desc = "从八道空间法术中任选六道。你可以折叠距离、撕开裂隙，也能立起屏障或开辟随身储物的空间。精通后额外学会传送门。"
	aspect_type = ASPECT_MAJOR
	attuned_name = Z121_SPATIAL_ATTUNEMENT
	school_color = GLOW_COLOR_ARCANE
	binding_chants = list("我丈量此身与彼处。", "愿远近相叠，使歧路交汇。", "空间，与我缔结！")
	unbinding_chants = list("我松开相叠的边界。", "让歧路各归其位。", "空间，离我而去！")
	pointbuy_budget = 6
	pointbuy_spells = list(
		/datum/action/cooldown/spell/z121/invoked/yixinghuanying,
		/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture,
		/datum/action/cooldown/spell/projectile/z121_spatial_slash,
		/datum/action/cooldown/spell/z121_spatial_blur,
		/datum/action/cooldown/spell/z121_spatial_barrier,
		/datum/action/cooldown/spell/blink/z121_spatial,
		/datum/action/cooldown/spell/z121/self/spatial_storage,
		/datum/action/cooldown/spell/z121/self/storage_spell,
	)
	variants = list("mastery" = list(VARIANT_ADDITIVE = /datum/action/cooldown/spell/z121/self/z121_portal))

/datum/magic_aspect/z121_spatial/grant_spells(datum/mind/target)
	// 在绑定生效时记下并授予这六项。之后其他法相的咏唱即使中断，也不会丢失本次选择。
	var/list/choices = target.z121_confirming_picker?.pointbuy_selections?["[type]"]
	fixed_spells = list()
	for(var/path in pointbuy_spells)
		if("[path]" in choices)
			fixed_spells += path
	return ..()

/datum/aspect_picker/get_pointbuy_spent(aspect_path_str, datum/magic_aspect/aspect)
	if(aspect?.type == /datum/magic_aspect/z121_spatial && !(aspect.type in staged_unbind_aspects))
		var/datum/magic_aspect/live = get_live_aspect(aspect_path_str)
		if(length(live?.fixed_spells))
			// 独立学过的法术可以占一个名额，来源和原实例仍属于原持有者。
			return length(live.fixed_spells)
	return ..()

/datum/aspect_picker/is_spell_selected_elsewhere(spell_path, exclude_aspect_path)
	. = ..()
	if(. == "duplicate" && exclude_aspect_path == "[/datum/magic_aspect/z121_spatial]" && (/datum/magic_aspect/z121_spatial in staged_majors))
		if(owner.mind.has_spell(text2path(spell_path), specific = TRUE))
			return FALSE

/datum/aspect_picker/proc/z121_show_spatial_choices(list/data)
	var/aspect_key = "[/datum/magic_aspect/z121_spatial]"
	if(/datum/magic_aspect/z121_spatial in staged_majors)
		var/datum/magic_aspect/aspect = GLOB.magic_aspect_singletons[/datum/magic_aspect/z121_spatial]
		var/list/selections = pointbuy_selections[aspect_key]
		for(var/path in aspect.pointbuy_spells)
			if(owner.mind.has_spell(path, specific = TRUE) && !("[path]" in selections))
				data["all_selected_spells"] -= "[path]"
		return
	var/datum/magic_aspect/live = get_live_aspect(aspect_key)
	if(!length(live?.fixed_spells))
		return
	// 高亮法相实际选中的六项；只读展示不能写入待确认的选学清单。
	var/list/selected = list()
	for(var/path in live.fixed_spells)
		selected += "[path]"
	var/list/display_selections = pointbuy_selections.Copy()
	display_selections[aspect_key] = selected
	data["pointbuy_selections"] = display_selections

/datum/mind/RemoveSpell(datum/spell)
	if(spell != /datum/action/cooldown/spell/z121/self/storage_spell || !("[spell]" in z121_confirming_picker?.staged_unbind_utilities))
		return ..()
	var/datum/magic_aspect/live = z121_confirming_picker.get_live_aspect("[/datum/magic_aspect/z121_spatial]")
	var/binding_storage = (/datum/magic_aspect/z121_spatial in z121_confirming_picker.staged_majors) && ("[spell]" in z121_confirming_picker.pointbuy_selections["[/datum/magic_aspect/z121_spatial]"])
	var/datum/action/cooldown/spell/z121/self/storage_spell/storage = get_spell(spell)
	if(!storage?.utility_learned || (!(spell in live?.fixed_spells) && !binding_storage))
		return ..()
	// 已绑定或即将绑定的六项中含有储物术，退还实用点时保留同一实例及其中的物品。
	if(binding_storage && !live)
		z121_confirming_picker.z121_transferred_storage = storage
	storage.utility_learned = FALSE
	mark_spell_source_aspect(storage, /datum/magic_aspect/z121_spatial)
	return TRUE

/datum/action/cooldown/spell/telegraphed_strike/z121_spatial_fracture
	name = "空间碎裂"
	point_cost = 1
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
	z121_spatial_true_damage(victim, 20, caster.zone_selected)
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
	point_cost = 1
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
		var/hidden = !alpha
		alpha = min(255, round(255 * (world.time - reveal_at) / (0.3 SECONDS)))
		if(hidden && alpha)
			z121_wake_flight_observers()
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
		z121_spatial_true_damage(victim, 10, def_zone)

// 空间碎裂与空间斩的额外伤害直接作用于部位，仍受无敌与空间屏障保护。
/proc/z121_spatial_true_damage(mob/living/victim, amount, zone)
	if(QDELETED(victim) || amount <= 0 || (victim.status_flags & GODMODE) || victim.z121_has_spatial_barrier())
		return
	if(iscarbon(victim))
		var/mob/living/carbon/target = victim
		var/obj/item/bodypart/part = target.get_bodypart(check_zone(zone))
		if(!part)
			part = target.get_bodypart(BODY_ZONE_CHEST)
		if(part)
			part.receive_damage(amount, 0)
			target.updatehealth()
			return
	victim.apply_damage(amount, BRUTE, zone, blocked = 0, forced = TRUE)

/datum/action/cooldown/spell/z121_spatial_blur
	name = "空间模糊"
	point_cost = 1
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
	point_cost = 1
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
	parent_type = /datum/action/cooldown/spell/z121/self/spatial_storage_base

// 两个版本共用施法流程，但各自独立，解绑普通法相时不会移除管理员的空间。
/datum/action/cooldown/spell/z121/self/spatial_storage_base
	abstract_type = /datum/action/cooldown/spell/z121/self/spatial_storage_base
	name = "存储空间"
	point_cost = 1
	desc = "打开一个随身的 5×5 背包空间。物品按实际大小占格，关闭后仍会保留。空间拒绝收纳任何生物的头颅，包括装在容器里的头颅。你死亡或失去此法术时，存放的物品会立刻落在脚下。"
	button_icon = Z121_SPATIAL_ICON
	button_icon_state = "spatial_storage"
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
	var/storage_type = /datum/component/storage/concrete/roguetown/z121_spatial

/datum/action/cooldown/spell/z121/self/spatial_storage_base/z121_apply(atom/cast_on)
	var/mob/living/caster = owner
	var/turf/caster_turf = get_turf(caster)
	if(cast_on != caster || !caster?.client || caster.stat != CONSCIOUS || !caster_turf)
		return FALSE
	if(QDELETED(pocket))
		pocket = new(caster, storage_type)
	pocket.last_opened_at = caster_turf
	return pocket.storage.show_to(caster)

/datum/action/cooldown/spell/z121/self/spatial_storage_base/Remove(mob/living/remove_from)
	QDEL_NULL(pocket)
	return ..()

// 让网格内的物品能从施法者身上取出，同时避免把空间本身当作可掉落的背包。
/obj/effect/z121_spatial_pocket
	name = "存储空间"
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/datum/component/storage/concrete/roguetown/z121_spatial/storage
	var/turf/last_opened_at

/obj/effect/z121_spatial_pocket/Initialize(mapload, storage_type = /datum/component/storage/concrete/roguetown/z121_spatial)
	. = ..()
	storage = AddComponent(storage_type)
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

/obj/effect/z121_spatial_pocket/proc/accepts_item(obj/item/storing, mob/user, silent)
	var/static/list/head_types = typecacheof(list(
		/obj/item/bodypart/head,
		/obj/item/natural/head,
		/obj/item/skull,
		/obj/item/organ/head_feature/xeno_head,
	))
	if(!istype(storing))
		return FALSE
	// 同时检查物品本身和包装中的物品；活物身上的肢体不属于收纳物品。
	for(var/atom/part as anything in storing.GetAllContentsIgnoring(GLOB.typecache_mob))
		if(is_type_in_typecache(part, head_types))
			if(user && !silent)
				to_chat(user, span_warning("存储空间拒绝收纳生物的头颅。"))
			return FALSE
	return TRUE

/datum/component/storage/concrete/roguetown/z121_spatial
	screen_max_rows = 5
	screen_max_columns = 5
	max_w_class = WEIGHT_CLASS_NORMAL

/datum/component/storage/concrete/roguetown/z121_spatial/show_to(mob/user)
	var/atom/pocket = parent
	if(!user || user != pocket.loc || user.stat == DEAD)
		return FALSE
	return ..()

/datum/component/storage/concrete/roguetown/z121_spatial/can_be_inserted(obj/item/storing, stop_messages, mob/user, worn_check = FALSE, params, storage_click = FALSE)
	var/obj/effect/z121_spatial_pocket/pocket = parent
	return pocket.accepts_item(storing, user, stop_messages) && ..()

// 先存空袋、再往袋里放东西时，接收物品的是内层容器。实际移交前也检查它所在的空间。
/datum/component/storage/concrete/handle_item_insertion(obj/item/storing, prevent_warning, mob/user, datum/component/storage/remote, params, storage_click)
	var/atom/destination = real_location()
	if(isitem(destination) && ismovable(destination.loc))
		var/obj/effect/z121_spatial_pocket/pocket = recursive_loc_check(destination, /obj/effect/z121_spatial_pocket)
		if(pocket && !pocket.accepts_item(storing, user, prevent_warning || silent))
			return FALSE
	return ..()

/datum/component/storage/concrete/roguetown/z121_spatial/handle_item_insertion(obj/item/storing, prevent_warning, mob/user, datum/component/storage/remote, params, storage_click)
	// 部分物品存入前有读条，完成时施法者可能已经死亡、关闭界面或失去法术。
	if(QDELETED(src) || !user || user.active_storage != src || user.stat == DEAD)
		return FALSE
	if(!can_be_inserted(storing, prevent_warning, user, params = params, storage_click = storage_click))
		return FALSE
	return ..()

#define Z121_BARRIER_SELF 1
#define Z121_BARRIER_WALL 2

/datum/action/cooldown/spell/z121_spatial_barrier
	name = "空间屏障"
	point_cost = 1
	desc = "选中后按替代模式键（默认 Shift+G）切换，中键施放。护体瞬发，使自己在 2 秒内免受伤害与即死效果，仍会被控制。立墙需引导 1 秒，在 7 格内横向展开最多五格透明屏障，持续 5 秒，能够阻挡通行和普通投射物。两种模式共用冷却：护体消耗 20 耐力、冷却 60 秒；立墙消耗 15 耐力、冷却 120 秒。"
	button_icon = Z121_SPATIAL_ICON
	button_icon_state = "spatial_barrier_self"
	attunement_school = Z121_SPATIAL_ATTUNEMENT
	spell_color = GLOW_COLOR_ARCANE
	spell_tier = 2
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z
	invocations = list("护我周身！")
	invocation_type = INVOCATION_SHOUT
	charge_required = FALSE
	charge_swingdelay_type = SWINGDELAY_CANCEL
	hold_drain = 0
	aim_assist = FALSE
	cast_range = SPELL_RANGE_GROUND
	cooldown_time = 1 MINUTES
	primary_resource_cost = SPELLCOST_STAT_BUFF
	var/current_mode = Z121_BARRIER_SELF
	var/resolving_cast = FALSE
	// 与原生多模式法术共用施法因数的重算流程。
	var/static/list/modes = list(
		list("label" = "护体", "icon" = "spatial_barrier_self", "charge" = 0, "cost" = SPELLCOST_STAT_BUFF, "cooldown" = 1 MINUTES, "invocation" = "护我周身！"),
		list("label" = "立墙", "icon" = "spatial_barrier_wall", "charge" = CHARGETIME_MINOR, "cost" = SPELLCOST_MINOR_AOE, "cooldown" = 2 MINUTES, "invocation" = "此界止步！"),
	)

/datum/action/cooldown/spell/z121_spatial_barrier/toggle_alt_mode(mob/user)
	if(user != owner || user.click_intercept != src)
		return FALSE
	if(currently_charging || charged || resolving_cast)
		user.balloon_alert(user, "施法中无法切换模式。")
		return TRUE
	current_mode = current_mode == Z121_BARRIER_SELF ? Z121_BARRIER_WALL : Z121_BARRIER_SELF
	var/list/mode = modes[current_mode]
	button_icon_state = mode["icon"]
	invocations = list(mode["invocation"])
	charge_time = mode["charge"]
	charge_required = current_mode == Z121_BARRIER_WALL
	cooldown_time = mode["cooldown"]
	primary_resource_cost = mode["cost"]
	if(mob_charge_effect)
		mob_charge_effect.icon_state = button_icon_state
	if(charge_required && !charge_sound_instance && charge_sound)
		charge_sound_instance = sound(charge_sound)
	// 瞬发监听中键点击，蓄力监听按下和松开；切换不触碰已有冷却。
	on_retrigger_reselect()
	build_all_button_icons()
	user.balloon_alert(user, "[mode["label"]]模式")
	return TRUE

/datum/action/cooldown/spell/z121_spatial_barrier/apply_button_icon(atom/movable/screen/movable/action_button/button, force)
	. = ..()
	if(!button.maptext_holder)
		button.maptext_holder = new /atom/movable/screen/maptext_holder/cooldown/z121_spatial_barrier(button)
		button.vis_contents += button.maptext_holder
	var/atom/movable/screen/arc_maptext_holder/label = locate() in button.vis_contents
	if(!label)
		label = new(button)
		label.maptext_x = 0
		label.maptext_width = 32
		button.vis_contents += label
	var/list/mode = modes[current_mode]
	label.maptext = "<div align='center' class='maptext' style='font-family: Microsoft YaHei, sans-serif; font-size: 9px;'>[mode["label"]]</div>"

/atom/movable/screen/maptext_holder/cooldown/z121_spatial_barrier/update_maptext(cd_time_deciseconds, color_cd, color_neutral)
	return ..(cd_time_deciseconds, "#ffe5a1", color_neutral)

/datum/action/cooldown/spell/z121_spatial_barrier/PreActivate(atom/target)
	if(resolving_cast || !owner || !IsAvailable())
		return FALSE
	resolving_cast = TRUE
	. = ..(current_mode == Z121_BARRIER_SELF ? owner : get_turf(target))
	resolving_cast = FALSE

/datum/action/cooldown/spell/z121_spatial_barrier/resolve_out_of_view_click(client/source, click_params)
	// 松开中键时没有指向地图上的地格，就结束本次立墙，不把落点回退到脚下。
	if(current_mode == Z121_BARRIER_WALL)
		charged = FALSE
		return null
	return ..()

/datum/action/cooldown/spell/z121_spatial_barrier/cast(atom/cast_on)
	var/mob/living/caster = owner
	if(current_mode == Z121_BARRIER_WALL)
		if(!raise_wall(get_turf(cast_on), caster))
			to_chat(caster, span_warning("这里没有能立起空间屏障的空地。"))
			return FALSE
	else
		caster.apply_status_effect(/datum/status_effect/buff/z121_spatial_barrier)
		if(!caster.has_status_effect(/datum/status_effect/buff/z121_spatial_barrier))
			return FALSE
	..()
	return TRUE

#undef Z121_BARRIER_SELF
#undef Z121_BARRIER_WALL
#undef Z121_SPATIAL_ICON
#undef Z121_SPATIAL_ATTUNEMENT
