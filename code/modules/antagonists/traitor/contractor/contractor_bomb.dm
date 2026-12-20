/obj/item/contractor_bomb
	name = "ANNETODO"
	desc = "ANNETODO"
	icon = 'code/modules/antagonists/traitor/contractor/icons/contractor_bomb.dmi'
	icon_state = "bomb"

	/// Atom overlay for our bomb mob sprite
	var/atom/movable/bomb_overlay_atom
	/// The mutable that is actually overlayed on the mob
	var/mutable_appearance/bomb_overlay_appearance
	/// identifier for the overlay
	var/static/overlay_id = 0

	/// What the charge is stuck to
	var/mob/living/carbon/human/owner = null
	/// If the bomb has been attached to a clown, it gains permanent trauma
	var/clown_bomb = FALSE
	/// The contractor state tracking this bomb in its detonator UI
	var/datum/contractor_state/controlling_state
	/// Is the bomb counting down?
	var/active = FALSE
	/// Set once the bomb is committed to exploding, so nothing can defuse it or start a second explosion
	var/detonating = FALSE
	/// If the bomb has been attached and got disarmed
	var/disarmed = FALSE
	///How long it takes for a grenade to explode after being armed
	var/det_time = 10 MINUTES
	/// How long the contractor has to stay dead or unconscious before a dormant bomb arms itself
	var/contractor_down_arm_time = 5 MINUTES
	/// Counts how long the contractor has been down
	COOLDOWN_DECLARE(contractor_down_timer)
	/// The timer for the bomb.
	COOLDOWN_DECLARE(detonation_timer)
	/// Timer id for the grace period after the victim leaves the station
	var/off_station_timer
	/// Is the victim away from the station right now?
	var/off_station = FALSE
	/// How many times the victim has left the station
	var/off_station_trips = 0
	/// What sound do we make as we beep down the timer?
	var/beepsound = 'sound/items/timer.ogg'
	/// When do we beep next?
	COOLDOWN_DECLARE(next_beep)
	/// If true, will explode when the next boom cable is cut, has a bigger bomb radius as well
	var/upgraded_explosion = FALSE

	/// List of cables belonging to the bomb, used for defusal
	var/list/cable_list
	/// Cable icons
	var/list/cable_icons
	/// Cached base64 mugshot of the owner, generated for the detonation suite UI
	var/cached_mugshot
	/// Explosion flags for the bomb actually going off. Priority is nuclear -> Tesla -> Normal
	var/explosion_flags = NONE

	//---- Explosion variables, can be increased from a few things
	var/ex_dev = 1
	var/ex_heavy = 2
	var/ex_light = 4
	var/ex_flame = 2

/obj/item/contractor_bomb/Initialize(mapload)
	. = ..()
	overlay_id++
	bomb_overlay_atom = new()
	bomb_overlay_atom.icon = icon
	bomb_overlay_atom.render_target = "*bomb_overlay_atom_[overlay_id]"
	bomb_overlay_atom.vis_flags |= VIS_INHERIT_DIR | VIS_INHERIT_LAYER | VIS_INHERIT_ID
	bomb_overlay_atom.icon_state = "mob_bomb"

	bomb_overlay_appearance = new /mutable_appearance()
	bomb_overlay_appearance.render_source = "*bomb_overlay_atom_[overlay_id]"

	for(var/datum/contractor_wire/new_cable as anything in subtypesof(/datum/contractor_wire))
		cable_icons += list(new_cable.name = image(icon = new_cable.cable_icon, icon_state = new_cable.cable_icon_state))
		cable_list += list(new_cable.name = new new_cable(src))
	add_cable_functions()
	AddComponent(/datum/component/dialogue_system/contractor_bomb)
	RegisterSignal(src, COMSIG_DIALOGUE_SOUND_EMITTED, PROC_REF(on_dialogue))

/obj/item/contractor_bomb/update_icon_state()
	. = ..()
	if(disarmed)
		icon_state = "bomb_hatch_open"
		return
	if(explosion_flags & CONTRACTOR_EXPLOSION_NUCLEAR)
		icon_state = "bomb_plutoniumcore"
		bomb_overlay_atom.icon_state = "mob_" + icon_state
		if(active)
			icon_state = "bomb_plutoniumcore_active"
			bomb_overlay_atom.icon_state = "mob_" + icon_state
		return
	if(active)
		icon_state = "bomb_active"
		bomb_overlay_atom.icon_state = "mob_" + icon_state
		return
	icon_state = "bomb"
	bomb_overlay_atom.icon_state = "mob_" + icon_state

/// Flicks a talking icon anytime the bomb decides it wants to yap our ears off
/obj/item/contractor_bomb/proc/on_dialogue(datum/source, duration)
	SIGNAL_HANDLER
	addtimer(CALLBACK(src, TYPE_PROC_REF(/atom, update_appearance)), duration)
	if(disarmed)
		icon_state = "bomb_hatch_open_talk"
		return
	if(explosion_flags & CONTRACTOR_EXPLOSION_NUCLEAR)
		icon_state = "bomb_plutoniumcore_talk"
		bomb_overlay_atom.icon_state = "mob_" + icon_state
		return
	icon_state = "bomb_talk"
	bomb_overlay_atom.icon_state = "mob_" + icon_state

/// Assign a function to several cables (Leaving the rest as empty duds)
/obj/item/contractor_bomb/proc/add_cable_functions()
	var/list/cable_assignment = cable_list.Copy()
	var/datum/contractor_wire/modified_cable

	// 2 Explosive cables needed to detonate
	for(var/loop in 1 to 2)
		modified_cable = cable_list[pick_n_take(cable_assignment)]
		modified_cable.wire_flags |= CONTRACTOR_WIRE_EXPLOSIVE

		//XANTODO DEBUG
		to_chat(world, "[modified_cable.name] explosive cable")

	// 1 Cable to defuse the bomb
	modified_cable = cable_list[pick_n_take(cable_assignment)]
	modified_cable.wire_flags |= CONTRACTOR_WIRE_DEFUSIVE

	//XANTODO DEBUG
	to_chat(world, "[modified_cable.name] defusal cable")

	// 2 Cables that add time to the countdown
	for(var/loop in 1 to 2)
		modified_cable = cable_list[pick_n_take(cable_assignment)]
		modified_cable.wire_flags |= CONTRACTOR_WIRE_TIME_ADDER

		//XANTODO DEBUG
		to_chat(world, "[modified_cable.name] time adder cable")

	// 1 Cable that removes time from the countdown
	modified_cable = cable_list[pick_n_take(cable_assignment)]
	modified_cable.wire_flags |= CONTRACTOR_WIRE_TIME_REDUCER

	//XANTODO DEBUG
	to_chat(world, "[modified_cable.name] time remover cable")

/obj/item/contractor_bomb/Destroy()
	if(owner)
		actually_explode()
	STOP_PROCESSING(SSobj, src)
	controlling_state?.bomb_implants -= src
	controlling_state = null
	cable_list = null
	cable_icons = null
	bomb_overlay_appearance = null
	QDEL_NULL(bomb_overlay_atom)
	return ..()

/obj/item/contractor_bomb/process(seconds_per_tick)
	if(owner?.stat == DEAD)
		active = FALSE
		update_appearance()
		pre_explosion()
		return PROCESS_KILL

	if(!active)
		if(disarmed)
			SEND_SIGNAL(src, COMSIG_CONTRACTOR_DISARMED_PROCESS)
			return
		SEND_SIGNAL(src, COMSIG_CONTRACTOR_NOT_YET_ARMED_PROCESS)
		check_contractor_down()
		return

	for(var/obj/effect/forcefield/cosmic_field/potential_field as anything in GLOB.active_cosmic_fields)
		if(get_dist(potential_field, src) < 3)
			new /obj/effect/temp_visual/revenant(get_turf(src))
			defuse()
			return

	if(COOLDOWN_STARTED(src, next_beep) && COOLDOWN_FINISHED(src, next_beep))
		var/volume
		var/time_remaining = seconds_remaining()
		switch(time_remaining)
			if(0 to 5)
				volume = 50
			if(5 to 10)
				volume = 40
			if(10 to 15)
				volume = 30
			if(15 to 20)
				volume = 20
			if(20 to 25)
				volume = 10
			else
				volume = 5
		SEND_SIGNAL(src, COMSIG_CONTRACTOR_BOMB_TIME_LOWERED, (time_remaining*10 / initial(det_time) * 100))
		playsound(get_turf(src), beepsound, volume, FALSE)
		COOLDOWN_START(src, next_beep, 1 SECONDS)

	if(COOLDOWN_FINISHED(src, detonation_timer))
		active = FALSE
		update_appearance()
		pre_explosion()
		return PROCESS_KILL

/// Arms a dormant bomb once its contractor has been dead or unconscious for contractor_down_arm_time
/obj/item/contractor_bomb/proc/check_contractor_down()
	var/mob/contractor = controlling_state?.owner?.current
	if(!isnull(contractor) && !IS_UNCONSCIOUS(contractor))
		COOLDOWN_RESET(src, contractor_down_timer)
	else if(!COOLDOWN_STARTED(src, contractor_down_timer))
		COOLDOWN_START(src, contractor_down_timer, contractor_down_arm_time)
	else if(COOLDOWN_FINISHED(src, contractor_down_timer))
		arm()

/// Plants the bomb on our victim and adds it to the contractor's bomb UI
/obj/item/contractor_bomb/proc/attach_to(mob/living/carbon/human/victim, datum/contractor_state/state)
	owner = victim
	controlling_state = state
	if(owner.job == JOB_CLOWN)
		clown_bomb = TRUE
	forceMove(victim.get_bodypart(BODY_ZONE_CHEST))
	register_owner_signals()
	SEND_SIGNAL(src, COMSIG_CONTRACTOR_BOMB_ATTACHED_TO, victim)
	victim.vis_contents += bomb_overlay_atom
	victim.add_overlay(bomb_overlay_appearance)
	START_PROCESSING(SSobj, src) // Just because it processes doesn't strictly mean it's armed. Our bomb has idle voice lines

	if(isnull(state))
		arm()
		return

	state.bomb_implants += src

/// Hooks everything the bomb needs from its victim
/obj/item/contractor_bomb/proc/register_owner_signals()
	RegisterSignal(owner, COMSIG_ATOM_ITEM_INTERACTION, PROC_REF(on_item_interact))
	RegisterSignal(owner, COMSIG_SPECIES_GAIN, PROC_REF(on_species_gained))
	RegisterSignal(owner, COMSIG_CARBON_REMOVE_LIMB, PROC_REF(on_owner_limb_removed))
	RegisterSignal(owner, COMSIG_CARBON_POST_ATTACH_LIMB, PROC_REF(on_owner_limb_attached))
	RegisterSignals(owner, list(COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF), PROC_REF(on_mind_swapped))
	RegisterSignal(owner, COMSIG_QDELETING, PROC_REF(on_owner_deleted))
	RegisterSignal(owner, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(on_owner_z_changed))
	RegisterSignal(owner, COMSIG_LIVING_PRE_SELF_TRANSFORM, PROC_REF(on_self_transform))

/// Lets go of the victim: unhooks signals and removes the visuals
/obj/item/contractor_bomb/proc/detach_from_owner()
	var/mob/living/carbon/human/victim = owner
	if(isnull(victim))
		return
	UnregisterSignal(victim, list(
		COMSIG_ATOM_ITEM_INTERACTION,
		COMSIG_SPECIES_GAIN,
		COMSIG_CARBON_REMOVE_LIMB,
		COMSIG_CARBON_POST_ATTACH_LIMB,
		COMSIG_MOB_MIND_TRANSFERRED_INTO,
		COMSIG_MOB_MIND_TRANSFERRED_OUT_OF,
		COMSIG_QDELETING,
		COMSIG_MOVABLE_Z_CHANGED,
		COMSIG_LIVING_PRE_SELF_TRANSFORM,
	))
	deltimer(off_station_timer)
	off_station_timer = null
	victim.vis_contents -= bomb_overlay_atom
	victim.cut_overlay(bomb_overlay_appearance)
	owner = null
	SEND_SIGNAL(src, COMSIG_CONTRACTOR_BOMB_DETACHED, victim)

/// Lets you install a nuclear core if the victim is clicked on with the core/container while the bomb is glued on
/obj/item/contractor_bomb/proc/on_item_interact(atom/source, mob/living/user, obj/item/tool, list/modifiers)
	SIGNAL_HANDLER

	if(istype(tool, /obj/item/nuke_core))
		INVOKE_ASYNC(src, PROC_REF(install_core), user, tool, source)
		return ITEM_INTERACT_SUCCESS

	else if(istype(tool, /obj/item/nuke_core_container))
		var/obj/item/nuke_core_container/container = tool
		INVOKE_ASYNC(src, PROC_REF(install_core), user, container.core, source)
		return ITEM_INTERACT_SUCCESS

	else
		return NONE

/// Installs the nuke core into the bomb after a do_after
/obj/item/contractor_bomb/proc/install_core(mob/living/user, obj/item/nuke_core/core, atom/target)
	if(!do_after(user, 5 SECONDS, target))
		return
	transfer_core(core)

// XANTODO: SECOND REMINDER THIS WHOLE PROC IS PLACEHOLDER JUST FOR TESTING SHIT OUT DO NOT LEAVE THIS IN
// XANTODO : Currently sticking the bomb on someone by stealing C4 code, should be done automatically when the victim is kidnapped
/obj/item/contractor_bomb/interact_with_atom(atom/interacting_with, mob/living/user, list/modifiers)
	if(!ishuman(interacting_with))
		return ..()
	return plant_c4(interacting_with, user) ? ITEM_INTERACT_SUCCESS : ITEM_INTERACT_BLOCKING

/obj/item/contractor_bomb/proc/plant_c4(mob/living/carbon/human/bomb_target, mob/living/user)
	if(bomb_target != user && HAS_TRAIT(user, TRAIT_PACIFISM) && isliving(bomb_target))
		to_chat(user, span_warning("You don't want to harm other living beings!"))
		return FALSE

	to_chat(user, span_notice("You start planting [src]. The timer is set to [det_time]..."))

	if(!do_after(user, 3 SECONDS, target = bomb_target))
		return FALSE
	if(!user.temporarilyRemoveItemFromInventory(src))
		return FALSE
	owner = bomb_target
	//active = TRUE

	message_admins("[ADMIN_LOOKUPFLW(user)] planted [name] on [owner.name] at [ADMIN_VERBOSEJMP(owner)] with [det_time] second fuse")
	user.log_message("planted [name] on [owner.name] with a [det_time] second fuse.", LOG_ATTACK)
	var/icon/target_icon = icon(bomb_target.icon, bomb_target.icon_state)
	target_icon.Blend(icon(icon, icon_state), ICON_OVERLAY)
	var/mutable_appearance/bomb_target_image = mutable_appearance(target_icon)
	notify_ghosts(
		"[user.real_name] has planted \a [src] on [owner] with a [det_time] second fuse!",
		source = bomb_target,
		header = "Explosive Planted",
		alert_overlay = bomb_target_image,
		notify_flags = NOTIFY_CATEGORY_NOFLASH,
	)
	user.temporarilyRemoveItemFromInventory(src, TRUE)
	forceMove(bomb_target.get_bodypart(BODY_ZONE_CHEST))
	bomb_target.vis_contents += bomb_overlay_atom
	bomb_target.add_overlay(bomb_overlay_appearance)
	to_chat(user, span_notice("You plant the bomb. Timer counting down from [det_time]."))
	COOLDOWN_START(src, detonation_timer, det_time)
	COOLDOWN_START(src, next_beep, 0.1 SECONDS)
	START_PROCESSING(SSobj, src)
	register_owner_signals()
	return TRUE
// XANTODO: SECOND REMINDER THIS WHOLE PROC IS PLACEHOLDER JUST FOR TESTING SHIT OUT DO NOT LEAVE THIS IN
// DON'T LEAVE THIS IN  ^^^^^^^^^^^^^^^^^^^^^

/// Sticking a fork in the bomb has very interesting results
/obj/item/contractor_bomb/proc/get_forked()
	upgrade_explosion()
	SEND_SIGNAL(src, COMSIG_FORK_STUCK_IN_BOMB)

/// Makes the blast bigger and drops the fuse to 30 seconds
/obj/item/contractor_bomb/proc/upgrade_explosion()
	upgraded_explosion = TRUE
	ex_dev = max(5, ex_dev)
	ex_heavy = max(10, ex_heavy)
	ex_light = max(20, ex_light)
	ex_flame = max(20, ex_flame)
	COOLDOWN_START(src, detonation_timer, 30 SECONDS)

/// Sticking a plutonium core will make the bomb end the round
/obj/item/contractor_bomb/proc/transfer_core(obj/item/nuke_core/core)
	if(core.type != /obj/item/nuke_core) // No subtypes here
		return
	// These values are hard set instead of being x3, because it is forced to be the maximum size variant.
	// I don't want to see a contractor add a nuke core to the bomb just for it to be 1 deva *3
	ex_dev = 20
	ex_heavy = 40
	ex_light = 60
	ex_flame = 60
	explosion_flags |= CONTRACTOR_EXPLOSION_NUCLEAR
	qdel(core)
	update_appearance(UPDATE_ICON)
	SEND_SIGNAL(src, COMSIG_PLUTONIUM_INSERTED)
	arm()

/// Begins defusing the bomb
/obj/item/contractor_bomb/proc/perform_defusal(mob/defuser)
	if(active) // If the bomb is already active, we are more lenient
		defusal_loop(defuser)
		return

	// ANNETODO: Maybe you want a better prompt?
	if(tgui_alert(defuser, "Are you sure you want to attempt to defuse the bomb while inactive? The difficulty will be higher", "Attempt Defuse?", list("Try my luck", "Cancel"), 10 SECONDS) != "Try my luck")
		return
	// Arms the bomb and gives you the negative effects of cutting a bomb wire. It effectively means you still have 2 explosive cables but only need to hit 1 to explode
	arm()
	upgrade_explosion()
	defusal_loop(defuser)

/// Shows the radial menu, performs the cut on the selected wire
/obj/item/contractor_bomb/proc/defusal_loop(mob/defuser)
	var/selection = show_radial_menu(defuser, owner, cable_icons, require_near = TRUE)
	if(!selection)
		return
	var/datum/contractor_wire/chosen_wire = cable_list[selection]
	if(chosen_wire.cut)
		return
	INVOKE_ASYNC(src, PROC_REF(cut_wire), chosen_wire, defuser)

/// Cuts the selected wire, will perform effects based on the wire (or be a dud)
/obj/item/contractor_bomb/proc/cut_wire(datum/contractor_wire/chosen_wire, mob/defuser)
	cable_icons -= chosen_wire.name

	if(chosen_wire.wire_flags & CONTRACTOR_WIRE_EXPLOSIVE)
		//XANTODO DEBUG
		to_chat(world, "explosive cable cut")

		if(upgraded_explosion)
			return // The signal sent to the dialogue system handles the exploding
		else
			upgrade_explosion() // No math here, you can either benefit or suffer from this

	if(chosen_wire.wire_flags & CONTRACTOR_WIRE_DEFUSIVE)
		//XANTODO DEBUG
		to_chat(world, "defusal cable cut")
		SEND_GLOBAL_SIGNAL(COMSIG_GLOB_CONTRACTOR_BOMB_DEFUSED)
		defuse()

	if(chosen_wire.wire_flags & CONTRACTOR_WIRE_TIME_ADDER)
		COOLDOWN_START(src, detonation_timer, COOLDOWN_TIMELEFT(src, detonation_timer) + 2 MINUTES)
		//XANTODO DEBUG
		to_chat(world, "delay cable cut")

	if(chosen_wire.wire_flags & CONTRACTOR_WIRE_TIME_REDUCER)
		COOLDOWN_START(src, detonation_timer, max(30 SECONDS, COOLDOWN_TIMELEFT(src, detonation_timer) - 2 MINUTES)) // Tries to reduce the timer by 2 minutes but minimum 30 second fuse remaining
		//XANTODO DEBUG
		to_chat(world, "speedup cable cut")

	chosen_wire.cable_icon_state = initial(chosen_wire.cable_icon_state) + "_cut"
	chosen_wire.cut = TRUE
	cable_icons += list(chosen_wire.name = image(icon = chosen_wire.cable_icon, icon_state = chosen_wire.cable_icon_state))
	defuser.playsound_local(defuser, 'sound/items/tools/wirecutter.ogg', 50, 0)
	if(active)
		INVOKE_ASYNC(src, PROC_REF(defusal_loop), defuser)
	SEND_SIGNAL(src, COMSIG_CONTRACTOR_BOMB_WIRE_CUT, chosen_wire.wire_flags)

/// Called when the bomb is defused
/obj/item/contractor_bomb/proc/defuse()
	if(detonating)
		return
	active = FALSE
	COOLDOWN_RESET(src, detonation_timer)
	COOLDOWN_RESET(src, next_beep)
	detach_from_owner()
	forceMove(get_turf(src))
	disarmed = TRUE
	update_appearance(UPDATE_ICON)

/// Checks if there are any special conditions, plays a voiceline if any match and then explode afterwards
/obj/item/contractor_bomb/proc/pre_explosion()
	if(detonating || isnull(owner))
		return
	var/obj/item/organ/heart/cybernetic/anomalock/funny_organ = locate(/obj/item/organ/heart/cybernetic/anomalock) in owner.organs
	if(funny_organ?.core)
		explosion_flags |= CONTRACTOR_EXPLOSION_ENERGYBALL

	if(SEND_SIGNAL(src, COMSIG_CONTRACTOR_PRE_EXPLOSION, explosion_flags) & EXPLOSION_DIALOGUE_HANDLED)
		return

	// No custom line, just blow up regular
	actually_explode()

/// Primes the bomb to explode after a certain delay
/obj/item/contractor_bomb/proc/delayed_explosion(delay_time)
	if(isnull(delay_time))
		CRASH("Attempted to call a delayed explosion without passing a valid delay_time")
	if(detonating)
		return
	detonating = TRUE
	active = FALSE
	COOLDOWN_RESET(src, detonation_timer)
	COOLDOWN_RESET(src, next_beep)
	STOP_PROCESSING(SSobj, src)
	// We typically delay the bomb to play a voiceline. The 0.2 is just a small safety so the line isnt abruptly cut off
	addtimer(CALLBACK(src, PROC_REF(actually_explode)), delay_time + 0.2 SECONDS)

/// Does the kaboom, deletes what it has to, spawns the energy ball if needed
/obj/item/contractor_bomb/proc/actually_explode()
	var/mob/living/carbon/human/victim = owner
	if(isnull(victim))
		return
	SEND_GLOBAL_SIGNAL(COMSIG_GLOB_CONTRACTOR_BOMB_EXPLODING)
	detonating = TRUE
	detach_from_owner()
	// gibbing deletes the chest, and the chest would delete us a second time
	forceMove(get_turf(victim))

	// Voltaic organ makes an energy ball when it detonates
	var/obj/item/organ/heart/cybernetic/anomalock/funny_organ = locate(/obj/item/organ/heart/cybernetic/anomalock) in victim.organs
	if(funny_organ?.core)
		new /obj/energy_ball(get_turf(src))

	// Delete our victim's brain, ensures they are gone for good
	var/obj/item/organ/brain/to_delete = locate(/obj/item/organ/brain) in victim.organs
	if(to_delete)
		to_delete.Remove(victim)
		qdel(to_delete)

	explosion(src, ex_dev, ex_heavy, ex_light, ex_flame, ignorecap = (explosion_flags & CONTRACTOR_EXPLOSION_NUCLEAR))
	if(!QDELETED(victim))
		victim.gib(DROP_ALL_REMAINS) // prevents a changeling in a bomb-suit from cheesing
	if(!QDELETED(src))
		qdel(src)

/obj/item/contractor_bomb/proc/seconds_remaining()
	if(active)
		return round(COOLDOWN_TIMELEFT(src, detonation_timer) / 10, 1)
	return det_time

/// Arms the bomb, starting the countdown to detonation. Cannot be disarmed once armed.
/obj/item/contractor_bomb/proc/arm()
	if(active || detonating)
		return FALSE
	active = TRUE
	COOLDOWN_START(src, detonation_timer, det_time)
	COOLDOWN_START(src, next_beep, 0.1 SECONDS)
	if(!isnull(owner))
		owner.investigate_log("had their contractor bomb implant armed.", INVESTIGATE_DEATHS)
		message_admins("[ADMIN_LOOKUPFLW(owner)]'s contractor bomb implant was armed at [ADMIN_VERBOSEJMP(owner)].")
	return TRUE

/// Builds a base64 mugshot of the owner for the detonation suite UI, cached after first use.
/obj/item/contractor_bomb/proc/get_mugshot()
	if(!isnull(cached_mugshot))
		return cached_mugshot
	if(isnull(owner))
		return null
	var/mutable_appearance/portrait = new(owner)
	portrait.dir = SOUTH
	cached_mugshot = icon2base64(getFlatIcon(portrait))
	return cached_mugshot

/// Returns a list of fluff vitals + status for the detonation suite UI.
/// Blood pressure, blood oxygen and pulse are simulated from blood volume and
/// crit state with a little randomization - it is flavor, not a real readout.
/obj/item/contractor_bomb/proc/to_ui_data()
	var/list/data = list(
		"ref" = REF(src),
		"armed" = active,
		"nuclear" = (explosion_flags & CONTRACTOR_EXPLOSION_NUCLEAR),
		"time_left" = active ? COOLDOWN_TIMELEFT(src, detonation_timer) : 0,
		"fuse_length" = det_time,
		"mugshot" = get_mugshot(),
	)

	var/mob/living/carbon/human/victim = owner
	if(!istype(victim))
		data["name"] = "Signal Lost"
		data["rank"] = "Unknown"
		data["location"] = "Unknown"
		data["dead"] = TRUE
		data["stat_text"] = "NO SIGNAL"
		data["blood_pressure"] = "--/--"
		data["blood_oxygen"] = 0
		data["pulse"] = 0
		data["brute"] = 0
		data["burn"] = 0
		data["tox"] = 0
		data["oxy"] = 0
		data["max_health"] = 100
		return data

	data["name"] = victim.real_name
	data["rank"] = victim.mind?.assigned_role?.title || victim.job || "Unknown"
	data["location"] = get_area_name(victim, format_text = TRUE) || "Unknown"
	data["dead"] = victim.stat == DEAD
	data["brute"] = round(victim.get_brute_loss())
	data["burn"] = round(victim.get_fire_loss())
	data["tox"] = round(victim.get_tox_loss())
	data["oxy"] = round(victim.get_oxy_loss())
	data["max_health"] = victim.maxHealth
	var/list/vitals = contractor_vitals(victim)
	for(var/key in vitals)
		data[key] = vitals[key]
	return data

/proc/contractor_vitals(mob/living/carbon/victim)
	var/list/vitals = list()
	switch(victim.stat)
		if(DEAD)
			vitals["stat_text"] = "FLATLINE"
		if(HARD_CRIT)
			vitals["stat_text"] = "CRITICAL"
		if(SOFT_CRIT)
			vitals["stat_text"] = "PAIN CRIT"
		else
			if(victim.IsSleeping())
				vitals["stat_text"] = "ASLEEP"
			else if(IS_UNCONSCIOUS(victim))
				vitals["stat_text"] = "UNCONSCIOUS"
			else
				vitals["stat_text"] = "CONSCIOUS"
	if(victim.stat == DEAD)
		vitals["blood_pressure"] = "0/0"
		vitals["blood_oxygen"] = 0
		vitals["pulse"] = 0
		return vitals
	var/blood_pct = clamp(round((victim.blood_volume / BLOOD_VOLUME_NORMAL) * 100), 0, 100)
	var/vitality = clamp(((blood_pct / 100) + (victim.health / victim.maxHealth)) / 2, 0, 1)
	vitals["pulse"] = clamp(round(64 + (1 - vitality) * 90 + rand(-4, 4)), 0, 220)
	vitals["blood_oxygen"] = clamp(round(99 - (100 - blood_pct) * 0.4 - round(victim.get_oxy_loss()) * 0.3 + rand(-2, 2)), 0, 100)
	var/systolic = clamp(round(118 * vitality + 12 + rand(-6, 6)), 0, 200)
	var/diastolic = clamp(round(76 * vitality + 8 + rand(-4, 4)), 0, 140)
	vitals["blood_pressure"] = "[systolic]/[diastolic]"
	return vitals

/datum/contractor_wire
	var/name = "cable"
	var/cable_icon = 'code/modules/antagonists/traitor/contractor/icons/contractor_bomb.dmi'
	var/cable_icon_state = null
	/// If the cable is cut, we give it the cut icon state
	var/cut = FALSE
	/// determines wire behaviour
	var/wire_flags = NONE

/datum/contractor_wire/white
	name = "white cable"
	cable_icon_state = "white"

/datum/contractor_wire/yellow
	name = "yellow cable"
	cable_icon_state = "yellow"

/datum/contractor_wire/red
	name = "red cable"
	cable_icon_state = "red"

/datum/contractor_wire/green
	name = "green cable"
	cable_icon_state = "green"

/datum/contractor_wire/blue
	name = "blue cable"
	cable_icon_state = "blue"

/datum/contractor_wire/purple
	name = "purple cable"
	cable_icon_state = "purple"

/datum/contractor_wire/brown
	name = "brown cable"
	cable_icon_state = "brown"

/datum/contractor_wire/orange
	name = "orange cable"
	cable_icon_state = "orange"

/datum/contractor_wire/pink
	name = "pink cable"
	cable_icon_state = "pink"

/datum/contractor_wire/darkblue
	name = "darkblue cable"
	cable_icon_state = "darkblue"


// XANTODO BOX OF DEBUG AHAHAHAHA
/obj/item/storage/box/XANDER/PopulateContents()
	new /obj/item/debug/human_spawner(src)
	new /obj/item/contractor_bomb(src)
	new /obj/item/storage/backpack/duffelbag/syndie/surgery(src)
	new /obj/item/storage/box/syndicate/contract_kit(src)
	new /obj/item/wirecutters(src)
	new /obj/item/kitchen/fork(src)
	new /obj/item/gun/magic/wand/resurrection/debug(src)
