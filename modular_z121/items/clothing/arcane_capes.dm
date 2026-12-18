/obj/item/clothing/cloak/cape/z121_arcane
	abstract_type = /obj/item/clothing/cloak/cape/z121_arcane
	icon = 'modular_z121/icon/clothes/arcane_capes.dmi'
	icon_state = null
	mob_overlay_icon = 'modular_z121/icon/clothes/arcane_capes_worn.dmi'
	sleeved = 'modular_z121/icon/clothes/arcane_capes_worn.dmi'
	// 左右图层合成整幅披风图案，体型差异直接绘制在各自的四向贴图里。
	nodismemsleeves = TRUE
	boobed = FALSE

/obj/item/clothing/cloak/cape/z121_arcane/Initialize(mapload)
	. = ..()
	var/datum/weakref/record = GLOB.z121_arcane_capes[type]
	var/datum/z121_cape_weaving/attempt = record?.resolve()
	if(!istype(attempt) || !attempt.paid || attempt.site != loc || attempt.recipe.result != type)
		return INITIALIZE_HINT_QDEL
	// 用成品替换一次性织造许可。弱引用只在物品真正删除后失效，转手、入库和破损都不释放名额。
	attempt.paid = FALSE
	GLOB.z121_arcane_capes[type] = WEAKREF(src)

/obj/item/mimictrinket/attack_obj(obj/target, mob/living/user)
	if(istype(target, /obj/item/clothing/cloak/cape/z121_arcane))
		to_chat(user, span_warning("拟态饰物无法模仿这件披风。"))
		return FALSE
	return ..()

/obj/item/melee/touch_attack/parlor_trick/make_copy(atom/target, mob/user)
	if(istype(target, /obj/item/clothing/cloak/cape/z121_arcane))
		to_chat(user, span_warning("这件披风的纹样在幻象中消散了。"))
		return
	return ..()

/obj/effect/proc_holder/spell/invoked/mimicry/cast(list/targets, mob/living/user)
	if(istype(targets[1], /obj/item/clothing/cloak/cape/z121_arcane))
		to_chat(user, span_warning("这件披风的纹样在幻象中消散了。"))
		revert_cast()
		return FALSE
	return ..()

/obj/item/clothing/cloak/cape/z121_arcane/fire
	name = "烬焰披风"
	desc = "一簇簇金红的火舌舔过焦黑的衣摆。伸手去接飘起的火星，指间却只余一缕凉丝。"
	icon_state = "ember"

/obj/item/clothing/cloak/cape/z121_arcane/dragon
	name = "苍龙披风"
	desc = "金龙盘踞在墨青色的云海里，鬃须翻飞，利爪下护着一颗明珠。"
	icon_state = "dragon"

/obj/item/clothing/cloak/cape/z121_arcane/blood
	name = "血渊披风"
	desc = "猩红的细流沿暗色褶裥汇成血珠，一滴滴坠下，却从未在脚边留下血迹。"
	icon_state = "blood"

/obj/item/clothing/cloak/cape/z121_arcane/sun
	name = "曜日披风"
	desc = "象牙白的绸缎托起一轮金日。日轮缓缓转动，缕缕金芒沿着绣线铺向衣角。"
	icon_state = "sun"

/obj/item/clothing/cloak/cape/z121_arcane/moon
	name = "望月披风"
	desc = "细碎的银星缀满深蓝夜幕。看着那弯月牙渐渐盈满，又悄悄缺去，仿佛一月只在转瞬之间。"
	icon_state = "moon"
