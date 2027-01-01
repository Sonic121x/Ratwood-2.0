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

/obj/item/rogueweapon/scabbard/sword/update_icon(mob/living/user)
	var/obj/item/rogueweapon/blade = hol_comp?.sheathed
	var/static/list/sanctum_states = list("zero_saber", "zero_sword", "zero_longsword")
	if(blade && (blade.sheathe_icon in sanctum_states) && (initial(icon_state) in list("scabbard", "nscabbard", "rscabbard")))
		icon = 'modular_z121/spells/chronomancy/icons/weapons/scabbards.dmi'
	else if(icon == 'modular_z121/spells/chronomancy/icons/weapons/scabbards.dmi')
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

/obj/item/clothing/head/roguetown/helmet/sallet/visored/everwatch
	name = "归零者战盔「恒视」"
	desc = "面甲内侧刻着一排陌生的名字。敌人击碎守卫的残影时消减 8 悖论，每十秒一次。"
	icon = 'modular_z121/spells/chronomancy/icons/uniforms/officer_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/icons/uniforms/officer_worn.dmi'
	icon_state = "zero_helm"
	item_state = "zero_helm"
	max_integrity = 300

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
	max_integrity = 220

/obj/item/clothing/head/roguetown/roguehood/observer/on_adjusted(state_type)
	. = ..()
	if(obj_broken)
		update_damaged_state()

/obj/item/clothing/suit/roguetown/armor/gambeson/sanctum
	name = "归零者战斗外套「千途」"
	desc = "绣线从同一粒砂中分出千条岔路。守卫以时间残影或守卫之召唤来的残影多停留八秒。"
	icon = 'modular_z121/spells/chronomancy/icons/uniforms/officer_items.dmi'
	mob_overlay_icon = 'modular_z121/spells/chronomancy/icons/uniforms/officer_worn.dmi'
	icon_state = "zero_mantle"
	item_state = "zero_mantle"
	color = null
	slot_flags = ITEM_SLOT_ARMOR
	boobed = TRUE
	sleeved = null
	sleevetype = null
	nodismemsleeves = TRUE
	max_integrity = 300

/obj/item/clothing/suit/roguetown/armor/gambeson/sanctum/continuum
	name = "归零者法衣「恒序」"
	desc = "绣在襟上的沙漏总要慢上两息。时空法师的时流结界破裂时，恢复多持续两秒。"
	icon_state = "zero_vestment"
	item_state = "zero_vestment"
	max_integrity = 270


/datum/component/chronomancy
	var/next_sabre_parry = 0
	var/next_bow_echo = 0
	var/next_helm_refund = 0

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

// 人类招架在父过程扣除体力后才确定成功。闪避、盾挡不经过军刀判定。
/mob/living/carbon/do_parry(obj/item/weapon, parrydrain, mob/living/attacker)
	. = ..()
	if(!. || !ishuman(src) || !attacker || !chrono_equipped(weapon, /obj/item/rogueweapon/sword/sabre/instant) || !is_holding(weapon))
		return
	var/datum/component/chronomancy/C = GetComponent(/datum/component/chronomancy)
	if(!C || C.mage || world.time < C.next_sabre_parry)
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
		return 6 SECONDS * (1 + get_magedex_mult())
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
