// 零点圣域 · 制式武装。物品、手持和入鞘图独立于上游图集。
/obj/item/rogueweapon/sword/established
	name = "磨损的制式单手剑「既定」"
	desc = "刃上的豁口同那人胸前的旧伤严丝合缝。时空守卫每挥剑攻击一次，悖论减少 1，即使被挡开或落空。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/established.dmi'
	icon_state = "zero_sword"
	sheathe_icon = "zero_sword"
	gripsprite = TRUE
	bigboy = TRUE
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	pixel_x = -16
	pixel_y = -16
	dam_icon = 'icons/effects/item_damage64.dmi'
	force = 25
	force_wielded = 29
	wdefense = 5
	max_integrity = 180
	max_blade_int = 230

/obj/item/rogueweapon/sword/established/getonmobprop(tag)
	if(tag == "wielded")
		// 新横握图宽 40 像素，0.68 与旧 32 像素图在 0.85 下的显示大小一致。
		return list("shrink" = 0.68, "sx" = 6, "sy" = -4, "nx" = -6, "ny" = 1, "wx" = -8, "wy" = 1, "ex" = 8, "ey" = 1, "northabove" = 0, "southabove" = 1, "eastabove" = 1, "westabove" = 0, "nturn" = 5, "sturn" = -190, "wturn" = -170, "eturn" = -10, "nflip" = 8, "sflip" = 8, "wflip" = 1, "eflip" = 0)
	return ..()

/obj/item/rogueweapon/sword/long/parallel
	name = "制式长剑「并行」"
	desc = "刃脊上，两道寒光永不相交。守卫以此剑发动近战针型聚焦时，出手的残影只需一半时间便能再次挥剑。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/parallel.dmi'
	icon_state = "zero_longsword"
	item_state = "zero_longsword"
	sheathe_icon = "zero_longsword"
	force = 27
	force_wielded = 32
	max_blade_int = 360

/obj/item/rogueweapon/sword/long/parallel/update_transform()
	. = ..()
	if(altgripped && gripsprite && istype(current_alt_grip, /datum/alt_grip/mordhau))
		icon_state = "[initial(icon_state)]_mordhau"

/obj/item/rogueweapon/sword/long/parallel/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	// 反握人物仍用 ...1 和握法原版参数，不再额外反转。
	if(tag == "altgrip")
		used_index = "[initial(icon_state)]1"
	return ..(tag, prop, behind, mirrored, used_index)

/obj/item/rogueweapon/greatsword/terminus
	name = "制式大剑「终焉」"
	desc = "护手上刻着最后一道钟声。守卫双手持用时，千刃回响的第三击穿甲 +3。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/terminus.dmi'
	icon_state = "zero_greatsword"
	force = 12
	force_wielded = 34
	wdefense = 5
	max_blade_int = 360
	minstr = 9

/obj/item/rogueweapon/greatsword/terminus/update_transform()
	. = ..()
	if(altgripped && gripsprite && istype(current_alt_grip, /datum/alt_grip/mordhau))
		icon_state = "[initial(icon_state)]_mordhau"

/obj/item/rogueweapon/greatsword/terminus/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	if(tag == "altgrip")
		// 反握与半剑人物图使用 ...1 和原版握法参数，不再追加镜像或翻转。
		return ..(tag, prop, behind, mirrored, "[initial(icon_state)]1")
	if(tag == "gen" || tag == "wielded")
		// 同 DMI 已含位置与左右手镜像，直接按方向取帧，按前后来分叠层。
		var/base_state = tag == "wielded" ? "[initial(icon_state)]1" : "[initial(icon_state)]"
		var/side = mirrored ? "left" : "right"
		var/state = "[base_state]_[side]"
		var/icon/result = icon('icons/roguetown/helpers/inhand_64.dmi', "blank")
		for(var/direction in GLOB.cardinals)
			var/in_front = (direction == SOUTH) || (mirrored ? (direction == WEST) : (direction == EAST))
			if(behind ? in_front : !in_front)
				continue
			var/icon/frame = icon(icon, state, direction, 1)
			result.Insert(frame, "", direction, 1)
		return result
	return ..(tag, prop, behind, mirrored, used_index)

/obj/item/rogueweapon/sword/sabre/instant
	name = "制式军刀「刹那」"
	desc = "每次架开兵刃，护弓便传来一声迟到的铮鸣。守卫成功招架近战时，最近一道尚在休整的残影提前两秒就绪。每六秒一次。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/instant.dmi'
	icon_state = "zero_saber"
	sheathe_icon = "zero_saber"
	force = 24

/proc/chrono_sanctum_onmob(icon_file, state, behind = FALSE, mirrored = FALSE, mask = 'icons/roguetown/helpers/inhand_64.dmi', back_slot = FALSE)
	// 32 帧先落在对应尺寸的空白层，再居中放进 64 画布，保持默认手持尺寸与背负/腰带通用渲染一致。
	var/icon/blank = icon(mask, "blank")
	var/icon/result = icon('icons/roguetown/helpers/inhand_64.dmi', "blank")
	var/pad = 1 + round((64 - blank.Width()) / 2)
	var/side = mirrored ? "left" : "right"
	var/used_state = "[state]_[side]"
	for(var/direction in GLOB.cardinals)
		var/in_front = back_slot ? (direction == NORTH) : ((direction == SOUTH) || (mirrored ? (direction == WEST) : (direction == EAST)))
		if(behind ? in_front : !in_front)
			continue
		var/icon/frame = icon(icon_file, used_state, direction, 1)
		if(blank.Width() < 64)
			var/icon/tile = icon(mask, "blank", SOUTH)
			tile.Blend(frame, ICON_OVERLAY)
			var/icon/padded = icon('icons/roguetown/helpers/inhand_64.dmi', "blank", SOUTH)
			padded.Blend(tile, ICON_OVERLAY, pad, pad)
			frame = padded
		result.Insert(frame, "", direction, 1)
	return result

/obj/item/rogueweapon/sword/rapier/foresight
	name = "制式刺剑「先见」"
	desc = "一柄剑身纤长的决斗用刺剑。环状护手容许剑士将食指越过横格，紧扣剑根，以便在交锋时更为精确地控制剑尖。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/foresight.dmi'
	icon_state = "zero_foresight"
	item_state = "zero_foresight"
	sheathe_icon = "zero_foresight"
	force = 24
	wdefense = 7
	max_integrity = 180

/obj/item/rogueweapon/sword/rapier/foresight/examine(mob/user)
	. = ..()
	. += span_notice("时空守卫用这把刺剑施展近战「针型聚焦」时，残影的攻击穿甲提高 1。")

/obj/item/rogueweapon/sword/rapier/foresight/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	if(tag == "gen")
		return chrono_sanctum_onmob(icon, initial(icon_state), behind, mirrored)
	return ..(tag, prop, behind, mirrored, used_index)

/obj/item/rogueweapon/estoc/through
	name = "制式双手刺剑「贯时」"
	desc = "专为对付重甲骑士而锻造的双手刺剑。狭长而坚硬的剑身自护手处逐渐收窄，直至末端几乎与锥尖无异。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/through.dmi'
	icon_state = "zero_through"
	item_state = "zero_through"
	force = 20
	force_wielded = 30
	wdefense = 3
	wdefense_wbonus = 6
	max_integrity = 300
	max_blade_int = 400

/obj/item/rogueweapon/estoc/through/examine(mob/user)
	. = ..()
	. += span_notice("时空守卫双手握持这把剑时，「闪烁灵刃」对选中目标造成穿刺伤害，穿甲为 3。")

/obj/item/rogueweapon/estoc/through/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	if(tag == "gen")
		return chrono_sanctum_onmob(icon, initial(icon_state), behind, mirrored)
	if(tag == "wielded")
		return chrono_sanctum_onmob(icon, "[initial(icon_state)]1", behind, mirrored)
	return ..(tag, prop, behind, mirrored, used_index)

/obj/item/rogueweapon/huntingknife/afterlife
	name = "制式猎刀「余生」"
	desc = "一把刃腹宽阔、刀尖略向上翘的猎刀，适于剥取整张兽皮。柄上的齿痕与时空猎犬的獠牙恰好吻合。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/afterlife.dmi'
	icon_state = "zero_afterlife"
	item_state = "zero_afterlife"
	sheathe_icon = "zero_afterlife"
	force = 18
	throwforce = 16
	wdefense = 4
	max_integrity = 180
	max_blade_int = 240

/obj/item/rogueweapon/huntingknife/afterlife/examine(mob/user)
	. = ..()
	. += span_notice("时空守卫用猎刀击中敌人后，若有时空猎犬够得着对方，其中一只会尝试追击。每 5 秒最多生效一次。")

/obj/item/rogueweapon/huntingknife/afterlife/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	if(tag == "gen")
		return chrono_sanctum_onmob(icon, initial(icon_state), behind, mirrored, 'icons/roguetown/helpers/inhand.dmi')
	return ..(tag, prop, behind, mirrored, used_index)

/obj/item/rogueweapon/shield/buckler/interval
	name = "制式小盾「间隙」"
	desc = "一面中央隆起的小型拳盾，常与单手剑配对使用。轻巧的盾身便于剑士迅速格开对方的兵刃，却经不起重兵器的反复劈砍。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/interval.dmi'
	icon_state = "zero_interval"
	item_state = "zero_interval"
	force = 16
	wdefense = 9
	coverage = 10
	max_integrity = 90

/obj/item/rogueweapon/shield/buckler/interval/examine(mob/user)
	. = ..()
	. += span_notice("时空守卫用这面小盾招架近战攻击后，悖论减少 3。每 5 秒最多生效一次。")

/obj/item/rogueweapon/shield/buckler/interval/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	if(tag == "gen")
		return chrono_sanctum_onmob(icon, initial(icon_state), behind, mirrored, 'icons/roguetown/helpers/inhand.dmi')
	return ..(tag, prop, behind, mirrored, used_index)

/obj/item/rogueweapon/sword/short/messer/sever
	name = "制式猎剑「断续」"
	desc = "这柄单刃猎剑保留了格伦泽尔霍夫特式大刀厚重的刀背，刃身向前端逐渐加宽，因而有着同等长度的直剑难以企及的劈砍威力。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/sever.dmi'
	icon_state = "zero_sever"
	item_state = "zero_sever"
	sheathe_icon = "zero_sever"
	force = 27
	wdefense = 4
	max_integrity = 200
	max_blade_int = 280

/obj/item/rogueweapon/sword/short/messer/sever/examine(mob/user)
	. = ..()
	. += span_notice("时空守卫用这把猎剑近战触发「螺旋斩击」时，伤害倍率为 110%。")

/obj/item/rogueweapon/sword/short/messer/sever/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	if(tag == "gen")
		return chrono_sanctum_onmob(icon, initial(icon_state), behind, mirrored, 'icons/roguetown/helpers/inhand.dmi')
	return ..(tag, prop, behind, mirrored, used_index)

/obj/item/rogueweapon/greatsword/grenz/flamberge/vesper
	name = "制式焰形剑「暮火」"
	desc = "奥塔瓦贵族素来珍视的焰形大剑。剑刃两侧起伏相间，钢面映出的火光沿着刃缘蜿蜒而上，宛如一簇迎风摇曳的长焰。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/vesper.dmi'
	icon_state = "zero_vesper"
	item_state = "zero_vesper"
	force = 14
	force_wielded = 38
	wdefense = 5
	max_integrity = 130
	max_blade_int = 180
	minstr = 10

/obj/item/rogueweapon/greatsword/grenz/flamberge/vesper/examine(mob/user)
	. = ..()
	. += span_notice("时空守卫双手握持这把剑时，「编织战线」对残影的伤害加成提高至 35%。")

/obj/item/rogueweapon/greatsword/grenz/flamberge/vesper/update_transform()
	. = ..()
	if(altgripped && gripsprite && istype(current_alt_grip, /datum/alt_grip/mordhau))
		icon_state = "[initial(icon_state)]_mordhau"

/obj/item/rogueweapon/greatsword/grenz/flamberge/vesper/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	var/state
	if(tag == "gen")
		state = initial(icon_state)
	else if(tag == "wielded")
		state = "[initial(icon_state)]1"
	else if(tag == "altgrip")
		if(istype(current_alt_grip, /datum/alt_grip/mordhau))
			state = "[initial(icon_state)]_rev"
		else if(istype(current_alt_grip, /datum/alt_grip/halfsword))
			state = "[initial(icon_state)]_half"
	if(state)
		return chrono_sanctum_onmob(icon, state, behind, mirrored)
	return ..(tag, prop, behind, mirrored, used_index)

/obj/item/rogueweapon/scabbard/sword/update_icon(mob/living/user)
	var/obj/item/rogueweapon/blade = hol_comp?.sheathed
	var/static/list/sanctum_states = list("zero_saber", "zero_sword", "zero_longsword")
	var/sanctum_scabbard
	if(blade && (initial(icon_state) in list("scabbard", "nscabbard", "rscabbard")))
		if(blade.sheathe_icon in sanctum_states)
			sanctum_scabbard = 'modular_z121/spells/chronomancy/icons/weapons/scabbards.dmi'
		else if(blade.sheathe_icon == "zero_foresight")
			sanctum_scabbard = 'modular_z121/spells/chronomancy/icons/weapons/sheath_foresight.dmi'
		else if(blade.sheathe_icon == "zero_sever")
			sanctum_scabbard = 'modular_z121/spells/chronomancy/icons/weapons/sheath_sever.dmi'
	if(sanctum_scabbard)
		icon = sanctum_scabbard
	else if(icon in list('modular_z121/spells/chronomancy/icons/weapons/scabbards.dmi', 'modular_z121/spells/chronomancy/icons/weapons/sheath_foresight.dmi', 'modular_z121/spells/chronomancy/icons/weapons/sheath_sever.dmi'))
		icon = initial(icon)
	return ..()

/obj/item/rogueweapon/scabbard/sheath/update_icon(mob/living/user)
	var/obj/item/rogueweapon/blade = hol_comp?.sheathed
	if(blade && blade.sheathe_icon == "zero_afterlife" && (initial(icon_state) in list("sheath", "nsheath", "rsheath")))
		icon = 'modular_z121/spells/chronomancy/icons/weapons/sheath_afterlife.dmi'
	else if(icon == 'modular_z121/spells/chronomancy/icons/weapons/sheath_afterlife.dmi')
		icon = initial(icon)
	return ..()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/recurve/unwritten
	name = "制式反曲弓「未然」"
	desc = "松弦之后，还有一人留在原地。守卫以针型聚焦或奇点箭实射时可多用 6 悖论留下十秒残影，两秒后出手。每十六秒一次。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/unwritten.dmi'
	icon_state = "zero_recurve"
	damfactor = 1.2
	accfactor = 1.1
	penfactor = 0
	max_integrity = 180

/obj/item/rogueweapon/woodstaff/implement/greater/constant
	name = "制式法杖「恒定」"
	base_implement_name = "制式法杖「恒定」"
	desc = "铜环中的晶石始终悬在同一点。时空法师以此杖施法，晶尘与引力井多留存三秒。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/constant.dmi'
	icon_state = "zero_staff"
	gripsprite = TRUE
	force = 12
	force_wielded = 24
	max_integrity = 280

/obj/item/rogueweapon/woodstaff/implement/greater/constant/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	// 新图没有 _held 状态；仅将人物手持/双手持的武器层压暗到 RGB 68%。
	var/icon/generated = ..(tag, prop, behind, mirrored, used_index)
	if(generated && (tag == "gen" || tag == "wielded"))
		generated.Blend(rgb(173, 173, 173), ICON_MULTIPLY)
	return generated

/obj/item/rogueweapon/spellbook/greater/annals
	name = "制式奥术书「纪年」"
	base_implement_name = "制式奥术书「纪年」"
	desc = "书中记下了尚未到来的昨日。时空法师以此书稳定现实，基础吟唱缩短至 6 秒。可重新绑定法相。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/annals.dmi'
	icon_state = "zero_codex_0"
	base_icon_state = "zero_codex"
	picked = TRUE
	force = 22
	max_integrity = 160

/obj/item/rogueweapon/woodstaff/quarterstaff/steel/tempo
	name = "制式钢制四分杖「抢拍」"
	desc = "一根以钢环箍紧两端的四分杖。零点圣域的战斗法师惯于在挥杖迎敌的同时吟诵咒文。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/tempo.dmi'
	icon_state = "zero_tempo"

/obj/item/rogueweapon/woodstaff/quarterstaff/steel/tempo/examine(mob/user)
	. = ..()
	. += span_notice("时空法师用杖击中敌人后，6 秒内开始吟唱的下一道法术耗时减半。再次命中会刷新时限。吟唱开始便消耗这次机会，即使中途被打断也一样。")

/obj/item/rogueweapon/woodstaff/quarterstaff/steel/tempo/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	if(tag == "gen")
		return chrono_sanctum_onmob(icon, initial(icon_state), behind, mirrored)
	if(tag == "wielded")
		return chrono_sanctum_onmob(icon, "[initial(icon_state)]1", behind, mirrored)
	return ..(tag, prop, behind, mirrored, used_index)

/datum/intent/axe/cut/verdict
	name = "劈砍"
	damfactor = 1.1

/datum/intent/axe/chop/heavy/verdict
	name = "重劈"
	desc = "抡起书脊重重劈下。起手时容易被打断，一旦落下便无法闪避或招架。"
	icon_state = "inhack"
	damfactor = 1.5
	swingdelay = 1 SECONDS
	dodgeable_intent = FALSE
	parriable_intent = FALSE
	swingdelay_type = SWINGDELAY_CANCEL

/datum/intent/mace/smash/verdict
	name = "粉碎"
	damfactor = 1
	desc = "蓄力后用封面砸退对手。智力至少为 10 才能击退，最远两格。同一目标每 5 秒只会被击退一次。"

/datum/intent/mace/smash/verdict/spec_on_apply_effect(mob/living/H, mob/living/user, params)
	var/caster_intelligence = user.STAINT
	if(H.has_status_effect(/datum/status_effect/debuff/yeetcd))
		return
	if(caster_intelligence < 10)
		return
	var/scaling = CLAMP((caster_intelligence - 10), 1, 2)
	H.apply_status_effect(/datum/status_effect/debuff/yeetcd)
	H.Slowdown(scaling)
	var/knockback_tiles = scaling
	if(H.resting)
		knockback_tiles = max(1, knockback_tiles / 2)
	if(user?.z121_melee_charge() < 100)
		knockback_tiles = 1
	var/turf/edge_target_turf = get_edge_target_turf(H, get_dir(user, H))
	if(istype(edge_target_turf))
		H.safe_throw_at(edge_target_turf, \
		knockback_tiles, \
		scaling, \
		user, \
		spin = FALSE, \
		force = H.move_force)

/obj/item/rogueweapon/spellbook/greater/verdict
	name = "制式魔导书「裁页」"
	base_implement_name = "制式魔导书「裁页」"
	desc = "这部魔导书以厚重的钢板装订，书脊与包角均开有利刃。施法过后，书页间的符文会在钢刃上短暂浮现。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/verdict.dmi'
	icon_state = "zero_verdict_0"
	base_icon_state = "zero_verdict"
	picked = TRUE
	force = 22
	max_integrity = 160
	possible_item_intents = list(/datum/intent/axe/cut/verdict, /datum/intent/axe/chop/heavy/verdict, /datum/intent/mace/smash/verdict)

/obj/item/rogueweapon/spellbook/greater/verdict/examine(mob/user)
	. = ..()
	. += span_notice("用书角劈砍，或抡起书脊重劈。若要把人逼退，便用封面猛砸。可重新绑定法相。")
	. += span_notice("余咒　时空法师持书施放增加悖论的时空法术后，6 秒内首次用这本书击中敌人，额外造成 25 凿伤，穿甲为 2。每 6 秒最多触发一次。")

/obj/item/rogueweapon/spellbook/greater/verdict/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_ITEM_ATTACK_SUCCESS, PROC_REF(verdict_on_hit))

/obj/item/rogueweapon/spellbook/greater/verdict/proc/verdict_intact()
	return !QDELETED(src) && !obj_broken && !obj_destroyed && !(max_integrity && obj_integrity <= 0)

/obj/item/rogueweapon/spellbook/greater/verdict/proc/verdict_on_hit(datum/source, mob/living/target, mob/living/user)
	SIGNAL_HANDLER
	if(QDELETED(src) || QDELETED(target) || QDELETED(user))
		return
	if(!ishuman(user) || !isliving(target))
		return
	var/mob/living/carbon/human/H = user
	if(H.stat == DEAD || !H.is_holding(src))
		return
	if(!verdict_intact())
		return
	if(target == H || target.stat == DEAD || chrono_attuned(H, target))
		return
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		return
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C || !C.mage || C.clearing)
		return
	if(!H.has_status_effect(/datum/status_effect/buff/chrono_verdict))
		return
	if(!H.remove_status_effect(/datum/status_effect/buff/chrono_verdict))
		return
	// 信号在原生近战伤害前发出，延后到本次近战结算完成后再追加余咒伤害。
	addtimer(CALLBACK(src, PROC_REF(verdict_lingering_hit), H, target), 0)

/obj/item/rogueweapon/spellbook/greater/verdict/proc/verdict_lingering_hit(mob/living/carbon/human/H, mob/living/target)
	if(QDELETED(src) || QDELETED(H) || QDELETED(target))
		return
	if(H.stat == DEAD || target.stat == DEAD || !H.is_holding(src))
		return
	if(!verdict_intact())
		return
	if(target == H || chrono_attuned(H, target))
		return
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		return
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C || !C.mage || C.clearing)
		return
	// time_hit 对 stab 的 BCLASS_PICK 固定再减 1 穿甲，传入 3 使实际结算为穿甲 2。
	time_hit(H, target, 25, "stab", 3, src, BCLASS_PICK, null, "余咒", null, FALSE)

/obj/item/rogueweapon/spellbook/greater/verdict/generateonmob(tag, prop, behind = FALSE, mirrored = FALSE, used_index = null)
	if(tag == "gen")
		return chrono_sanctum_onmob(icon, icon_state, behind, mirrored, 'icons/roguetown/helpers/inhand.dmi')
	return ..(tag, prop, behind, mirrored, used_index)

/proc/chrono_clothing_actual_coverage(obj/item/clothing/C)
	if(!C)
		return null
	var/list/zones = body_parts_covered2organ_names(C.body_parts_covered_dynamic, precise = TRUE)
	var/zone_text = length(zones) ? jointext(zones, "、") : "无"
	var/state_text = ""
	var/datum/component/adjustable_clothing/adjust = C.GetComponent(/datum/component/adjustable_clothing)
	if(adjust)
		var/datum/clothing_adjust_state/state = adjust.states[adjust.stage]
		if(istype(state, /datum/clothing_adjust_state/visor_raised))
			state_text = "（面罩抬起）"
		else if(istype(state, /datum/clothing_adjust_state/pulled_down))
			state_text = "（兜帽放下）"
	return span_info("实际覆盖[state_text]：[zone_text]")

/proc/chrono_clothing_adjust_coverage(obj/item/clothing/C)
	var/datum/component/adjustable_clothing/adjust = C?.GetComponent(/datum/component/adjustable_clothing)
	if(!adjust || length(adjust.states) < 2)
		return null
	var/list/parts = list()
	for(var/i = 2 to length(adjust.states))
		var/datum/clothing_adjust_state/state = adjust.states[i]
		var/label
		if(istype(state, /datum/clothing_adjust_state/visor_raised))
			label = "面罩抬起"
		else if(istype(state, /datum/clothing_adjust_state/pulled_down))
			label = "兜帽放下"
		else
			continue
		var/list/zones = body_parts_covered2organ_names(state.coverage, precise = TRUE)
		parts += "[label]：[length(zones) ? jointext(zones, "、") : "无"]"
	if(!length(parts))
		return null
	return span_info("[jointext(parts, "；")]。")

/obj/item/clothing/head/roguetown/helmet/sallet/visored/everwatch
	name = "归零者战盔「恒视」"
	desc = "面甲内侧刻着一排陌生的名字。敌人击碎守卫的残影时消减 8 悖论，每十秒一次。"
	icon = 'modular_z121/spells/chronomancy/icons/uniforms/officer_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/icons/uniforms/officer_worn.dmi'
	icon_state = "zero_helm"
	item_state = "zero_helm"
	max_integrity = 350

/obj/item/clothing/head/roguetown/helmet/sallet/visored/everwatch/examine(mob/user)
	. = ..()
	. += chrono_clothing_actual_coverage(src)
	var/adjusted_coverage = chrono_clothing_adjust_coverage(src)
	if(adjusted_coverage)
		. += adjusted_coverage

/obj/item/clothing/head/roguetown/helmet/sallet/visored/everwatch/update_icon()
	. = ..()
	if(obj_broken)
		update_damaged_state()

/obj/item/clothing/head/roguetown/roguehood/observer
	name = "归零者兜帽「观测」"
	desc = "透过垂下的金线，晶尘与引力的轨迹清晰可见。时空法师的攻击借助自有领域得到强化时，消减 3 悖论，每次施法一次。"
	icon = 'modular_z121/spells/chronomancy/icons/uniforms/officer_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/icons/uniforms/officer_worn.dmi'
	icon_state = "zero_cowl"
	item_state = "zero_cowl"
	color = null
	armor = ARMOR_LEATHER
	armor_class = ARMOR_CLASS_LIGHT
	max_integrity = 300

/obj/item/clothing/head/roguetown/roguehood/observer/examine(mob/user)
	. = ..()
	. += chrono_clothing_actual_coverage(src)
	var/adjusted_coverage = chrono_clothing_adjust_coverage(src)
	if(adjusted_coverage)
		. += adjusted_coverage

/obj/item/clothing/head/roguetown/roguehood/observer/on_adjusted(state_type)
	. = ..()
	if(obj_broken)
		update_damaged_state()

/proc/chrono_garment_worn(mob/living/carbon/human/H, garment_path, allow_broken = FALSE, exact_type = FALSE)
	if(!ishuman(H) || QDELETED(H))
		return null
	for(var/obj/item/clothing/C in list(H.wear_armor, H.wear_shirt))
		if(!C || QDELETED(C))
			continue
		if(exact_type ? C.type != garment_path : !istype(C, garment_path))
			continue
		if(!allow_broken && C.obj_broken)
			continue
		return C
	return null

/obj/item/clothing/suit/roguetown/armor/gambeson/sanctum
	name = "归零者战斗外套「千途」"
	desc = "肩头和腋下都多缝了一层衬布，免得锁甲磨破衣裳。单穿也够暖和。"
	icon = 'modular_z121/spells/chronomancy/icons/uniforms/officer_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/icons/uniforms/officer_worn.dmi'
	icon_state = "zero_mantle"
	item_state = "zero_mantle"
	color = null
	slot_flags = ITEM_SLOT_ARMOR|ITEM_SLOT_SHIRT
	boobed = TRUE
	sleeved = null
	sleevetype = null
	nodismemsleeves = TRUE
	max_integrity = 350

/obj/item/clothing/suit/roguetown/armor/gambeson/sanctum/proc/chrono_garment_examine_text()
	return "穿在外套或内衬位均可。衣物完好时，时空守卫用「时间残影」和「守卫之召」唤出的常规残影多停留 8 秒。"

/obj/item/clothing/suit/roguetown/armor/gambeson/sanctum/examine(mob/user)
	. = ..()
	. += chrono_clothing_actual_coverage(src)
	. += span_info(chrono_garment_examine_text())

/obj/item/clothing/suit/roguetown/armor/gambeson/sanctum/continuum
	name = "归零者法衣「恒序」"
	desc = "领口绣着一只小沙漏。翻开里衬，才看得出那几根银线一直缝到了下摆。法衣很薄，穿在甲下也不碍事。"
	icon_state = "zero_vestment"
	item_state = "zero_vestment"
	max_integrity = 350

/obj/item/clothing/suit/roguetown/armor/gambeson/sanctum/continuum/chrono_garment_examine_text()
	return "时空法师的时流结界破碎时，「现实缝合」会清空悖论，给予 12 秒肾上腺冲击，并在这 12 秒内每秒恢复一次体力、能量和生命。\n外穿、内穿均可。法衣破了仍能生效，穿两件也只生效一次。"


/atom/movable/screen/alert/status_effect/buff/chrono_verdict
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "余咒"
	desc = "书页间还留着刚才那道咒的余威。趁它尚未散尽，拿这本书给人一下准没错。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/verdict_buff.dmi'
	icon_state = "verdict"

/datum/status_effect/buff/chrono_verdict
	id = "chrono_verdict"
	duration = 6 SECONDS
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_verdict

/datum/component/chronomancy
	var/next_sabre_parry = 0
	var/next_bow_echo = 0
	var/next_helm_refund = 0
	var/next_verdict_buff = 0

/datum/component/chronomancy/proc/grant_verdict_lingering(mob/living/carbon/human/H)
	if(QDELETED(H) || H.stat == DEAD || !mage || clearing)
		return
	if(world.time < next_verdict_buff)
		return
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		return
	var/obj/item/rogueweapon/spellbook/greater/verdict/book
	for(var/obj/item/held in list(H.get_active_held_item(), H.get_inactive_held_item()))
		if(!istype(held, /obj/item/rogueweapon/spellbook/greater/verdict))
			continue
		var/obj/item/rogueweapon/spellbook/greater/verdict/candidate = held
		if(candidate.verdict_intact())
			book = candidate
			break
	if(!book)
		return
	if(H.has_status_effect(/datum/status_effect/buff/chrono_verdict))
		return
	if(!H.apply_status_effect(/datum/status_effect/buff/chrono_verdict))
		return
	next_verdict_buff = world.time + 6 SECONDS

/proc/chrono_equipped(obj/item/I, path)
	return istype(I, path) && !QDELETED(I) && !I.obj_broken

/datum/component/chronomancy/proc/established_swing(mob/living/carbon/human/H, mob/living/target, mob/living/user, obj/item/weapon)
	SIGNAL_HANDLER
	if(mage || H != user || !chrono_equipped(weapon, /obj/item/rogueweapon/sword/established))
		return
	if(QDELETED(target) || target == H || target.stat == DEAD || H.incapacitated() || HAS_TRAIT(H, TRAIT_PACIFISM))
		return
	if(H.is_holding(weapon) && H.used_intent && !H.used_intent.no_attack && !H.used_intent.tranged && H.CanReach(target, weapon))
		change(-1)

// 人类招架在父过程扣除体力后才确定成功。按实际招架武器区分小盾「间隙」与军刀「刹那」。
/mob/living/carbon/do_parry(obj/item/weapon, parrydrain, mob/living/attacker)
	. = ..()
	if(!. || !ishuman(src) || !attacker || !weapon || QDELETED(weapon) || weapon.obj_broken || !is_holding(weapon))
		return
	var/datum/component/chronomancy/C = GetComponent(/datum/component/chronomancy)
	if(!C || C.mage || C.clearing)
		return
	if(chrono_equipped(weapon, /obj/item/rogueweapon/shield/buckler/interval))
		if(world.time < C.next_interval_parry)
			return
		C.next_interval_parry = world.time + 5 SECONDS
		C.change(-3)
		return
	if(!chrono_equipped(weapon, /obj/item/rogueweapon/sword/sabre/instant) || world.time < C.next_sabre_parry)
		return
	var/obj/structure/time_echo/nearest
	for(var/obj/structure/time_echo/E in C.echoes)
		if(QDELETED(E) || E.z != z || C.echo_cooldowns[E] <= world.time)
			continue
		if(!nearest || get_dist(src, E) < get_dist(src, nearest))
			nearest = E
	if(nearest)
		C.next_sabre_parry = world.time + 6 SECONDS
		C.echo_cooldowns[nearest] = max(world.time, C.echo_cooldowns[nearest] - 2 SECONDS)
		C.refresh_echo_brightness()
		if(C.echo_cooldowns[nearest] > world.time)
			addtimer(CALLBACK(C, TYPE_PROC_REF(/datum/component/chronomancy, refresh_echo_brightness)), C.echo_cooldowns[nearest] - world.time)
		time_fx(nearest, "pulse")

/datum/component/chronomancy/proc/bow_echo(obj/item/bow)
	if(mage || !chrono_equipped(bow, /obj/item/gun/ballistic/revolver/grenadelauncher/bow/recurve/unwritten))
		return
	if(world.time < next_bow_echo || length(echoes) >= CHRONO_ECHO_MAX || !can_spend_paradox(6))
		return
	var/obj/structure/time_echo/E = spawn_echo(get_turf(parent), parent, 10 SECONDS)
	if(!E)
		return
	next_bow_echo = world.time + 16 SECONDS
	change(6)
	mark_echo_attack(E, 2 SECONDS)

/obj/structure/time_echo/obj_destruction(damage_flag)
	if(ishuman(owner) && isliving(forcing_user) && forcing_user != owner && !chrono_attuned(owner, forcing_user))
		var/mob/living/carbon/human/H = owner
		var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
		if(C && !C.mage && (src in C.echoes) && world.time >= C.next_helm_refund && chrono_equipped(H.head, /obj/item/clothing/head/roguetown/helmet/sallet/visored/everwatch))
			C.next_helm_refund = world.time + 10 SECONDS
			C.change(-8)
			time_fx(H, "pulse")
	return ..()

// 与 get_held_implement 一致，同阶时优先主手。
/proc/chrono_focus(mob/living/carbon/human/H, path)
	if(!ishuman(H))
		return FALSE
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C?.mage)
		return FALSE
	var/obj/item/rogueweapon/best
	for(var/obj/item/rogueweapon/W in list(H.get_active_held_item(), H.get_inactive_held_item()))
		if(W.implement_refund > (best ? best.implement_refund : 0))
			best = W
	return chrono_equipped(best, path)

/datum/action/cooldown/spell/chrono/stabilize/get_magedex_charge_time()
	if(chrono_focus(owner, /obj/item/rogueweapon/spellbook/greater/annals))
		return chrono_tempo_duration(6 SECONDS * (1 + get_magedex_mult()))
	return ..()

/proc/chrono_observe(mob/living/carbon/human/H, list/cast)
	if(!ishuman(H) || QDELETED(H) || H.stat == DEAD || cast?["observed"])
		return
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C?.mage)
		return
	if(!chrono_equipped(H.head, /obj/item/clothing/head/roguetown/roguehood/observer) && !chrono_equipped(H.wear_mask, /obj/item/clothing/head/roguetown/roguehood/observer))
		return
	if(cast)
		cast["observed"] = TRUE
	C.change(-3)
