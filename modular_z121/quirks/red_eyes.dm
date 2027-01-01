#define TRAIT_Z121_RED_EYES "红眼"

/datum/quirk/z121_red_eyes
	name = TRAIT_Z121_RED_EYES
	desc = "进入战斗模式时，你的双眼会泛起猩红的光芒，即使在黑暗中也清晰可见。"
	custom_text = "红芒能透过头盔，但会被眼罩或蒙眼布遮住。它不会照亮周围，也不会增强视力。"
	point_cost = 0
	triumph_cost = 0
	added_traits = list(TRAIT_Z121_RED_EYES)

/datum/quirk/z121_red_eyes/proc/register_trait()
	GLOB.roguetraits[TRAIT_Z121_RED_EYES] = custom_text
	RegisterSignal(SSdcs, COMSIG_ATOM_ADD_TRAIT, PROC_REF(on_trait_added))

/datum/quirk/z121_red_eyes/proc/on_trait_added(datum/source, mob/living/carbon/human/holder, trait)
	SIGNAL_HANDLER
	if(trait == TRAIT_Z121_RED_EYES && ishuman(holder))
		holder.AddComponent(/datum/component/z121_red_eyes)

// 使用照明上方的空闲平面，单独套用角色视锥遮罩，不影响共用的预警特效。
/atom/movable/screen/plane_master/z121_red_eyes
	name = "红眼"
	plane = BYOND_LIGHTING_PLANE
	appearance_flags = PLANE_MASTER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/atom/movable/screen/plane_master/z121_red_eyes/backdrop(mob/mymob)
	clear_filters()
	filters += filter(type = "alpha", render_source = FIELD_OF_VISION_BLOCKER_RENDER_TARGET, flags = MASK_INVERSE)

/datum/component/z121_red_eyes
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/list/glows
	var/shown_eyes = NONE
	var/datum/sprite_accessory/eyes/shown_style
	var/list/shown_offset

/datum/component/z121_red_eyes/Initialize()
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/z121_red_eyes/RegisterWithParent()
	// 装备和身体重绘时立即同步。部分法术会直接改写 cmode，由生命更新兜底。
	RegisterSignal(parent, list(COMSIG_Z121_COMBAT_MODE_CHANGED, COMSIG_LIVING_OVERLAYS_APPLIED, COMSIG_LIVING_DEATH, COMSIG_HUMAN_LIFE), PROC_REF(sync_glow))
	RegisterSignal(parent, list(COMSIG_ITEM_EQUIPPED, COMSIG_ITEM_DROPPED), PROC_REF(on_equipment_change))
	RegisterSignal(parent, SIGNAL_REMOVETRAIT(TRAIT_Z121_RED_EYES), PROC_REF(on_trait_removed))
	sync_glow(parent)

/datum/component/z121_red_eyes/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_Z121_COMBAT_MODE_CHANGED, COMSIG_LIVING_OVERLAYS_APPLIED, COMSIG_LIVING_DEATH, COMSIG_HUMAN_LIFE))
	UnregisterSignal(parent, list(COMSIG_ITEM_EQUIPPED, COMSIG_ITEM_DROPPED, SIGNAL_REMOVETRAIT(TRAIT_Z121_RED_EYES)))
	clear_glow()

// 头盔隐藏面罩时，换眼罩可能不触发重绘。卸下物品的信号早于槽位清空。
/datum/component/z121_red_eyes/proc/on_equipment_change(mob/living/carbon/human/holder, obj/item/item)
	SIGNAL_HANDLER
	if(holder.cmode && (item == holder.wear_mask || item == holder.head || item == holder.glasses))
		addtimer(CALLBACK(src, PROC_REF(sync_glow), holder), 0, TIMER_UNIQUE)

/datum/component/z121_red_eyes/proc/on_trait_removed()
	SIGNAL_HANDLER
	qdel(src)

/datum/component/z121_red_eyes/proc/clear_glow()
	if(!glows)
		return
	var/mob/living/carbon/human/holder = parent
	if(!QDELETED(holder))
		holder.cut_overlay(glows)
		holder.request_overlay_vision_update()
	glows = null
	shown_eyes = NONE
	shown_style = null
	shown_offset = null

/datum/component/z121_red_eyes/proc/visible_eyes(mob/living/carbon/human/holder)
	// 眼镜类蒙眼布也能戴在头部槽位。普通头盔不遮红芒。
	if(istype(holder.wear_mask, /obj/item/clothing/mask/rogue/blindfold))
		return NONE
	if(istype(holder.head, /obj/item/clothing/glasses/blindfold) || istype(holder.glasses, /obj/item/clothing/glasses/blindfold))
		return NONE
	var/visible = EYES
	if(istype(holder.wear_mask, /obj/item/clothing/mask/rogue/eyepatch/left))
		visible &= ~LEFT_EYE
	else if(istype(holder.wear_mask, /obj/item/clothing/mask/rogue/eyepatch))
		visible &= ~RIGHT_EYE
	if(HAS_TRAIT(holder, TRAIT_CYCLOPS_LEFT))
		visible &= ~LEFT_EYE
	if(HAS_TRAIT(holder, TRAIT_CYCLOPS_RIGHT))
		visible &= ~RIGHT_EYE
	return visible

/datum/component/z121_red_eyes/proc/sync_glow(mob/living/carbon/human/holder)
	SIGNAL_HANDLER
	if(!holder.cmode || holder.stat == DEAD || !holder.dna?.species || (NO_ORGAN_FEATURES in holder.dna.species.species_traits))
		clear_glow()
		return
	var/obj/item/bodypart/head/head = holder.get_bodypart(BODY_ZONE_HEAD)
	var/obj/item/organ/eyes/eyes = holder.getorganslot(ORGAN_SLOT_EYES)
	var/visible = visible_eyes(holder)
	if(!visible || !head || head.skeletonized || !eyes?.is_visible())
		clear_glow()
		return

	var/datum/sprite_accessory/eyes/style = SPRITE_ACCESSORY(eyes.get_render_accessory_type())
	if(!style)
		clear_glow()
		return
	if(istype(style, /datum/sprite_accessory/eyes/humanoid) || istype(style, /datum/sprite_accessory/eyes/humanoid_cyber))
		style = SPRITE_ACCESSORY(/datum/sprite_accessory/eyes/humanoid_glow)
	var/list/offset = holder.dna.species.offset_features[holder.gender == FEMALE ? OFFSET_FACE_F : OFFSET_FACE]
	if(visible == shown_eyes && style == shown_style && offset == shown_offset)
		return

	// 暗影裔和阿瓦利的第一张贴图是角色左眼，和类人眼、弗卢维安眼相反。
	var/left_first = istype(style, /datum/sprite_accessory/eyes/shadekin) || istype(style, /datum/sprite_accessory/eyes/avali)
	if(glows)
		holder.cut_overlay(glows)
	glows = list()
	if(visible & RIGHT_EYE)
		glows += make_glow(style, left_first ? 2 : 1)
	if(visible & LEFT_EYE)
		glows += make_glow(style, left_first ? 1 : 2)
	style.adjust_appearance_list(glows, eyes, head, holder)
	shown_eyes = visible
	shown_style = style
	shown_offset = offset
	holder.add_overlay(glows)
	holder.request_overlay_vision_update()

/datum/component/z121_red_eyes/proc/make_glow(datum/sprite_accessory/eyes/style, index)
	var/mutable_appearance/glow = mutable_appearance(style.icon, "[style.icon_state]_[index]", ABOVE_LIGHTING_LAYER, BYOND_LIGHTING_PLANE)
	glow.appearance_flags |= KEEP_APART | RESET_COLOR
	glow.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	glow.color = "#ff1818"
	if(!istype(style, /datum/sprite_accessory/eyes/humanoid_glow))
		glow.filters += filter(type = "outline", size = 1, color = "#ff000040")
	return glow

#undef TRAIT_Z121_RED_EYES
