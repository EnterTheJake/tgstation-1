/// Still putting up with you hip firing darkmatter
#define DARKMATTER_STEVE_ANNOYED 0
/// Had enough, won't fire darkmatter until you pester it into giving in
#define DARKMATTER_STEVE_REFUSING 1
/// Gave in, but every hip fire from now on disappoints it
#define DARKMATTER_STEVE_RESIGNED 2

/// Raijin Horizon Gauss Rifle dialogue component.
/datum/component/dialogue_system/contractor_gun
	dupe_mode = COMPONENT_DUPE_UNIQUE
	signals_to_unregister = list(COMSIG_ITEM_PICKUP, COMSIG_ITEM_DROPPED, COMSIG_GAUSS_RIFLE_MODE_CHANGED, COMSIG_CONTRACTOR_KIDNAPPED)
	/// Weakref to the mob currently holding the parent, used to register/unregister kidnap signals.
	var/datum/weakref/current_holder_ref
	/// Weakref to the contractor. This is the person we care about in more unique cases than the everyday spessman
	var/datum/weakref/contractor_ref

	//---- Gun has a lot of lines, means we got a lot of lists for different situations. Buncha snowflake
	/// Job-title keyed kidnapped sound pools (e.g. JOB_HEAD_OF_PERSONNEL => list(...)).
	var/list/kidnapped_sounds_by_rank
	/// Fallback list of sounds for any kidnapee who doesn't have anything special about them whatsoever
	var/list/user_paid
	/// Tracks wether this is our first kidnapping, remains TRUE until it happens
	var/first_kidnapping = TRUE
	var/list/user_paid_first_time
	/// Ammo-casing-type keyed mode swap sound pools.
	var/list/mode_swap_sounds_by_ammo_type
	var/list/mode_unlocked
	var/list/unathorized_user
	var/list/unathorized_user_poisoned
	var/list/deconstruction
	var/list/overheated
	var/list/reloaded
	var/list/box_take_out
	var/list/box_put_in
	var/list/gun_smack
	var/list/scope_activated
	var/list/nope
	var/list/pointblank_shot
	var/list/pointblank_shot_scoped

	//---- Darkmatter hip fire lines, these all play in order and the shot only goes off if its line gets to play
	/// One line per darkmatter hip fire, the gun refuses the shot after these run out
	var/list/darkmatter_hip_fire
	/// The gun has had enough of your hip firing
	var/list/darkmatter_refusal
	/// Played while you keep pestering the refusing gun, it gives in after these run out
	var/list/darkmatter_nope
	/// The gun lets you fire darkmatter again
	var/list/darkmatter_concession
	/// Hip firing darkmatter after the gun gave in
	var/list/darkmatter_disappointment
	/// How fed up the gun is with your darkmatter hip firing
	var/darkmatter_mood = DARKMATTER_STEVE_ANNOYED
	/// How many darkmatter hip fire lines we went through
	var/darkmatter_hip_fires = 0
	/// How many nope lines we went through while refusing
	var/darkmatter_nags = 0
	/// Ammo-casing-type keyed lines for winding up an empowered shot
	var/list/charge_up_by_ammo_type
	/// You shot a singularity with darkmatter
	var/list/darkmatter_singulo_conjured

	/// Time since last idle complaint
	COOLDOWN_DECLARE(lonely_cooldown)
	/// Sequential tracker for how long we've spent on the floor
	var/im_so_lonely = 0
	var/list/idle_on_floor

	/// Tracker that remembers how many times we've played the "empty mag" line. Plays it sequentially and resets on shot
	var/empty_mag_annoyance = 0
	/// Cooldown so we can't just zoom through all the empty mag lines
	COOLDOWN_DECLARE(empty_mag_cooldown)
	var/list/empty_mag

	//---- Lines that care about the actual contractor
	var/list/user_died
	/// Cooldown because yelling after every shot gets annoying fast
	COOLDOWN_DECLARE(shot_cooldown)
	var/list/user_shot
	/// Tracks if gun has greeted the contractor yet. One time event
	var/first_greeting = FALSE
	/// greeting lines
	var/list/activation

	///Callback to execute upon roundend to check whether the contractor green or red texted
	var/datum/callback/greentext_callback
	var/list/greentext
	var/list/redtext
	/// Bomb was activated via the contractor UI
	var/list/bomb_activation
	/// Bomb has exploded :sunglasses:
	var/list/bomb_detonated
	/// Plays if the crew disarms the bomb (Via surgery basically)
	var/list/bomb_defused
	/// Big list of events that you do *NOT* want to be seeing
	var/list/apocalypse

/datum/component/dialogue_system/contractor_gun/setup_sound_lists()
	. = ..()

	dropped_sounds = list(
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_dropped/on_dropped_floor_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_dropped/on_dropped_floor_2_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_dropped/on_dropped_floor_3_take3.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_dropped/on_dropped_floor_4_take1.ogg'),
	)

	pickup_sounds = list(
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_1_take2_rare.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_2_stitched_take1_rare.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_3_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_3_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_3_take3.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_4_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_4_take3.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_5_take_bonus.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_5_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_5_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_6_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_6_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup_6_take3.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup7_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/on_pickup/on_pickup7_take5.ogg'),
	)

	kidnapped_sounds_by_rank = list( // Special lines if we kidnap people with particular conditions (antag/head/dead)
		"DEAD" = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/corpse/kidnapped_corpse_1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/corpse/kidnapped_corpse_2_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/corpse/kidnapped_corpse_3_take1.ogg'),
		),
		"DEAD HEAD" = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/corpse/kidnapped_important_corpse_1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/corpse/kidnapped_important_corpse_2_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/corpse/kidnapped_important_corpse_3_take4.ogg'),
		),
		JOB_CAPTAIN = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/captain/kidnapped_captain_1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/captain/kidnapped_captain_2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/captain/kidnapped_captain_3_take1.ogg'),
		),
		JOB_HEAD_OF_PERSONNEL = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/hop/kidnapped_hop_1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/hop/kidnapped_hop_2_take1.ogg'), // XANTODO Cant play if Ian is dead
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/hop/kidnapped_hop_3_take3.ogg'), // XANTODO Has to play when you kill Ian
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/hop/kidnapped_hop_4_take1.ogg'),
		),
		JOB_RESEARCH_DIRECTOR = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/rd/kidnapped_rd_1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/rd/kidnapped_rd_2_take1.ogg'),
		),
		JOB_CHIEF_MEDICAL_OFFICER = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/cmo/kidnapped_cmo_1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/cmo/kidnapped_cmo_2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/cmo/kidnapped_cmo_3_take2.ogg'),
		),
		JOB_CHIEF_ENGINEER = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/ce/kidnapped_ce_1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/ce/kidnapped_ce_2_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/ce/kidnapped_ce_3_take2.ogg'),
		),
		JOB_HEAD_OF_SECURITY = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/hos/kidnapped_hos_1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/hos/kidnapped_hos_2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/hos/kidnapped_hos_3_take2.ogg'),
		),
		JOB_QUARTERMASTER = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/qm/kidnapped_qm_1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/qm/kidnapped_qm_2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/qm/kidnapped_qm_3_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/qm/kidnapped_qm_4_take1.ogg'),
		),
		JOB_MIME = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/mime/kidnapped_mime_1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/mime/kidnapped_mime_2_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/mime/kidnapped_mime_3_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/mime/kidnapped_mime_4_take1.ogg'),
		),
		JOB_CLOWN = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/clown/kidnapped_clown_1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/clown/kidnapped_clown_2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/clown/kidnapped_clown_3_take1.ogg'),
		),
		/datum/antagonist/changeling = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/changeling/kidnapped_changeling_4_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/changeling/kidnapped_changeling1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/changeling/kidnapped_changeling2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/changeling/kidnapped_changeling3_take2.ogg'),
		),
		/datum/antagonist/heretic = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/heretic/kidnapped_heretic1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/heretic/kidnapped_heretic2_take3.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/heretic/kidnapped_heretic3_take2.ogg'),
		),
		"Ascended Heretic" = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/heretic/kidnapped_ascended_heretic_take1.ogg'),
		),
		/datum/antagonist/spy = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/spy/kidnapped_spy_1_take3.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/spy/kidnapped_spy_2_take3.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/spy/kidnapped_spy_3_take1.ogg'),
		),
		"Dead Spy" = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/spy/kidnapped_spy_dead_take3.ogg'),
		),
		/datum/antagonist/traitor = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/traitor/kidnapped_traitor_4_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/traitor/kidnapped_traitor1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/traitor/kidnapped_traitor2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/kidnapped/traitor/kidnapped_traitor3_take1.ogg'),
		),
	)

	// kidnapped_sounds_by_rank will take priority. If there are no special lines to the person we kidnapped, we fall back to "user_paid" which is our standard basically
	user_paid = list( // Successfully kidnapped someone
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_paid/user_paid_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_paid/user_paid_2_take4.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_paid/user_paid_3_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_paid/user_paid_5_take1.ogg'),
	)
	user_paid_first_time = list( // Contractor's first kidnapping! I time worth celebrating!
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_paid/user_paid_first_time.ogg'),
	)

	mode_unlocked = list(
		/obj/item/ammo_casing/energy/gauss/emp = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_emp/mode_unlocked/mode_swap_emp_2_take1_rare.ogg'),
		),
		/obj/item/ammo_casing/energy/gauss/thermite = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_thermal/mode_unlocked/thermal_mode_unlocked.ogg'),
		),
		/obj/item/ammo_casing/energy/gauss/darkmatter = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/mode_unlocked/dark_matter_installed.ogg'),
		),
	)

	mode_swap_sounds_by_ammo_type = list(
		/obj/item/ammo_casing/energy/gauss = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_normal/mode_swap_normal_1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_normal/mode_swap_normal_1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_normal/mode_swap_normal_1_take3.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_normal/mode_swap_normal_2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_normal/mode_swap_normal_2_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_normal/mode_swap_normal_3_take1_rare.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_normal/mode_swap_normal_4_take3.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_normal/mode_swap_normal_5_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_normal/mode_swap_normal_6_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_normal/mode_swap_normal_7_take2.ogg'),
		),
		/obj/item/ammo_casing/energy/gauss/emp = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_emp/mode_swap/mode_swap_emp_1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_emp/mode_swap/mode_swap_emp_3_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_emp/mode_swap/mode_swap_emp_3_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_emp/mode_swap/mode_swap_emp_4_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_emp/mode_swap/mode_swap_emp_4_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_emp/mode_swap/mode_swap_emp_5_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_emp/mode_swap/mode_swap_emp_6_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_emp/mode_swap/mode_swap_emp_7_take1.ogg'),
		),
		/obj/item/ammo_casing/energy/gauss/gyro = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_gyre/mode_swap_gyre_1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_gyre/mode_swap_gyre_2_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_gyre/mode_swap_gyre_3_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_gyre/mode_swap_gyre_4_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_gyre/mode_swap_gyre_4_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_gyre/mode_swap_gyre_5_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_gyre/mode_swap_gyre_6_take3.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_gyre/mode_swap_gyre_7_take1.ogg'),
		),
		/obj/item/ammo_casing/energy/gauss/darkmatter = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/swap_to/mode_swap_dark1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/swap_to/mode_swap_dark2_take3.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/swap_to/mode_swap_dark3_take3_rare.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/swap_to/mode_swap_dark4_take2_rare.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/swap_to/mode_swap_dark5_take2.ogg'),
		),
		/obj/item/ammo_casing/energy/gauss/thermite = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_thermal/mode_swap/mode_swap_thermal_1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_thermal/mode_swap/mode_swap_thermal_3_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_thermal/mode_swap/mode_swap_thermal_3_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_thermal/mode_swap/mode_swap_thermal_4_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_thermal/mode_swap/mode_swap_thermal_4_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_thermal/mode_swap/mode_swap_thermal_5_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_thermal/mode_swap/mode_swap_thermal_6_take1.ogg'),
		),
	)

	unathorized_user = list(
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/unathorized_user/unauthorized_user_1_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/unathorized_user/unauthorized_user_2_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/unathorized_user/unauthorized_user_3_take2.ogg'),
	)

	unathorized_user_poisoned = list(
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/unathorized_user_poisoned/unauthorized_user_poison_1_take3.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/unathorized_user_poisoned/unauthorized_user_poison_2_take_stitched1.ogg'),
	)

	deconstruction = list( // Gun put through the deconstructor
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/oblivion/oblivion_2_take1_destroyed.ogg'),
	)

	overheated = list( // Plays line when the gun overheats
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/overheated/cooldown1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/overheated/cooldown1_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/overheated/cooldown2_take2.ogg'),
	)

	reloaded = list( // New cell inserted
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/reloaded/reloaded_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/reloaded/reloaded_2_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/reloaded/reloaded_3_take2.ogg'),
	)

	empty_mag = list( // Every time you try to shoot with an empty magazines, plays the lines in order. Small cooldown. Resets when you reload
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/empty_mag/empty_mag_1_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/empty_mag/empty_mag_2_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/empty_mag/empty_mag_3_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/empty_mag/empty_mag_4_take2.ogg'),
	)

	activation = list( // First time holding the gun, presumably you took it out of the box into your hands
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/activation/activation_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/activation/activation_2_take3.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/activation/activation_3_take3.ogg'),
	)

	box_take_out = list( // Taking the gun out of the suitcase
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/box_take_in_out/box_taken_out_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/box_take_in_out/box_taken_out_2_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/box_take_in_out/box_taken_out_3_take2.ogg'),
	)

	box_put_in = list( // Putting the gun into the suitcase
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/box_take_in_out/box_put_in_1_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/box_take_in_out/box_put_in_2_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/box_take_in_out/box_put_in_3_take3.ogg'),
	)

	gun_smack = list( // Melee-ing someone with the gun
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/gun_smack/gun_smack_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/gun_smack/gun_smack_2_take3.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/gun_smack/gun_smack_3_take1.ogg'),
	)

	user_shot = list( // Getting hit by any bullet
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_shot/user_shot_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_shot/user_shot_2_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_shot/user_shot_3_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_shot/user_shot_4_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_shot/user_shot_5_take1.ogg'),
	)

	user_died = list( // Contractor has died (while in view of the gun)
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_died/activated_bomb_implant_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_died/user_died_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_died/user_died_2_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_died/user_died_3_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/user_died/user_died_4_take2.ogg'),
	)

	scope_activated = list( // First time you ever scoped in. Only 1 of these lines will ever play (RNJesus decides)
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/scope_activated/scope_activated_1_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/scope_activated/scope_activated_2_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/scope_activated/scope_activated_3_take2.ogg'),
	)

	idle_on_floor = list( // Gun starts coping when you leave it alone. Follows order, resets when picked up.
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/idle_on_floor/idle_on_floor_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/idle_on_floor/idle_on_floor_2_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/idle_on_floor/idle_on_floor_3_take3.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/idle_on_floor/idle_on_floor_4_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/idle_on_floor/idle_on_floor_long_time_take2.ogg'),
	)

	nope = list( // Trying to fire a round when it's not off cooldown yet or if the mode is blocked
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/nope/mode_swap_dark_fail1_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/nope/mode_swap_dark_fail2_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/nope/mode_swap_dark_fail3_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/nope/mode_swap_dark_fail4_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/nope/mode_swap_dark_repeated.ogg'),
	)

	pointblank_shot = list( // When you land a shot on someone and they're 1-2 tiles away from you
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/pointblank_shot/pointblank_shot_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/pointblank_shot/pointblank_shot_2_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/pointblank_shot/pointblank_shot_3_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/pointblank_shot/pointblank_shot_3_take2.ogg'), // Died from the shot
	)

	pointblank_shot_scoped = list( // Same as above but scoped in
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/pointblank_shot_scoped/pointblank_shot_scoped_take2.ogg'),
	)

	// Plays a line when the round ends. Based on if the contractor succeded all objectives, or failed.
	greentext = list(
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/success_and_failure/success_1_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/success_and_failure/success_2_take2.ogg'),
	)
	redtext = list(
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/success_and_failure/failure_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/success_and_failure/failure_2_take2.ogg'),
	)

	darkmatter_hip_fire = list(
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/hip_fire_fail/darkmatter_misfire1_take1.ogg', priority = 1),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/hip_fire_fail/darkmatter_misfire2_take1.ogg', priority = 1),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/hip_fire_fail/darkmatter_misfire3_take1.ogg', priority = 1),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/hip_fire_fail/darkmatter_misfire4_take1.ogg', priority = 1),
	)
	darkmatter_refusal = list(
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/steve_has_had_enough_of_your_bs/darkmatter_stevesaysnope_take1.ogg', priority = 1),
	)
	darkmatter_nope = nope.Copy() // Copied because emit_sound_from_list eats lines out of nope when you shoot while overheated
	darkmatter_concession = list(
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/reluctant_concession/mode_swap_dark_allow_take2.ogg'),
	)
	darkmatter_disappointment = list(
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/disappointment/darkmatter_disappointment_take1.ogg', priority = 1),
	)
	charge_up_by_ammo_type = list(
		/obj/item/ammo_casing/energy/gauss/darkmatter = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/charging/charge_up1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/charging/charge_up2_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/charging/charge_up3_take3.ogg'),
		),
		/obj/item/ammo_casing/energy/gauss/gyro = list(
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_gyre/giga_drillu_breakaaaaaaaaaa/charge_up_gyre1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_gyre/giga_drillu_breakaaaaaaaaaa/charge_up_gyre2_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_gyre/giga_drillu_breakaaaaaaaaaa/charge_up_gyre3_take2.ogg'),
		),
	)
	darkmatter_singulo_conjured = list(
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/mode_swap_dark_matter/dark_matter_singulo_conjured/wtf_have_you_done.ogg', priority = 2),
	)

	bomb_activation = list( // Activate the bomb via the UI
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/bomb_activation/bomb_activation_1_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/bomb_activation/bomb_activation_2_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/bomb_activation/bomb_activation_3_take2.ogg'),
	)

	bomb_detonated = list( // Bomb went off
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/bomb_detonated/bomb_detonated_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/bomb_detonated/bomb_detonated_3_take3.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/bomb_detonated/bomb_detonated_knows1_take3.ogg'), // Gun met bomb
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/bomb_detonated/bomb_detonated_knows2_take3.ogg'), // Gun met bomb
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/bomb_detonated/bomb_detonated_knows3_take3.ogg'), // Gun met bomb
	)

	bomb_defused = list( // Bomb was disarmed (Not from the UI). NOTE: The gun doesnt give a fuck if the contractor disables the bomb
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/bomb_defused/bomb_defused_1_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/bomb_defused/bomb_defused_2_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/bomb_defused/bomb_defused_knows_take1.ogg'), // SPEFICIALLY Gun has met the bomb
	)

	apocalypse = list( // Ascensions, round-ending stuff, etc. BIIIIIIIG PROBLEMS
		//---- Ascenscions first:
		PATH_ASH = list(new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_ash_take3.ogg')), // Ash ascension
		PATH_BLADE = list(new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_blade_take4.ogg')), // Blade ascension
		PATH_COSMIC = list(new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_cosmic_take2.ogg')), // Cosmic ascension
		PATH_FLESH = list(new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_flesh_take2.ogg')), // Flesh ascension
		PATH_LOCK = list(new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_lock_take1.ogg')), // Lock ascension
		PATH_MOON = list(new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_moon_take5.ogg')), // Moon ascension
		PATH_RUST = list(new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_rust_take1.ogg')), // Rust ascension
		PATH_VOID = list(new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_void_take1.ogg')), // Void ascension

		COMSIG_GLOB_BLOB_CRITICAL_MASS = list(new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_blob_take1.ogg')), // Blob reaches critical mass
		/obj/singularity = list(new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_darkmatter_take1.ogg')), // Dark singularity announcement
		/obj/singularity/dark_matter = list(new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_singularity_take1.ogg')), // Singulo spawned


		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_blade_blocks_near_gun_take2.ogg'), // Bullet blocked by blade heretic knife
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_cosmic_stargazer_beam_take1.ogg'), // Witnessing a gazer laser
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_cosmic_stargazer_beam_take4.ogg'), // Witnessing a gazer laser
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_flesh_worm_spotted.ogg'), // First time you see the worm
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_narsie_ritual_take1.ogg'), // Cultists began the ritual
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_narsie_ritual_user_is_cultist_take1.ogg'), // Began the ritual as a cultist
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_narsie_take1.ogg'), // Narsie successfully summoned
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_nuclear_detonation_nanotrasen_rare_take1.ogg'), // Any Nuke going off
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_resonance_cascade_take1.ogg'), // Resonance cascade
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_revolution_take2.ogg'), // Revs winning
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/apocalypse/apocalypse_tesla_take1.ogg'), // Tesla spawned
	)

// XANTODO : Start implementing the lines

/*
	contractor_borg = list( // Cubie lines
		greetings = list( // Borg summoned
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/greetings/cube_greet1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/greetings/cube_greet2_take3.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/greetings/cube_greet3_take1.ogg'),
		),
		vore_contractor = list( // Borg ate the contractor
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/vore_contractor/cube_carries_contractor1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/vore_contractor/cube_carries_contractor2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/vore_contractor/cube_carries_contractor3_take2.ogg'),
		),
		vore_crew = list( // Borg ate non-contractor
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/vore_crew/cube_carries_victim1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/vore_crew/cube_carries_victim2_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/vore_crew/cube_carries_victim3_take1.ogg'),
		),
		vore_critical_contractor = list( // Cubie ate the contractor who's in crit
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/vore_critical_contractor/cube_carries_contractor_dying1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/vore_critical_contractor/cube_carries_contractor_dying2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/contractor_borg/vore_critical_contractor/cube_carries_contractor_dying3_take1.ogg'),
		),
	)

	fps_arrived = list( // IRS pirates have arrived. Not yet implemented so for now XANTODO ARTURTODO zzzzzzzzzzz
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/fps_arrived/fps_arrived_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/fps_arrived/fps_arrived_2_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/fps_arrived/fps_arrived_3_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/fps_arrived/fps_arrived_4_take1.ogg'),
	)

	moon_conversion = list( // While acting as a moonatic, all other lines are blocked. The only lines that can play are these ones:
		contractor_converted = list( // Converted to a moonatic. Either via their ascension event or hit by the amulet
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/contractor_converted/apocalypse_moon_afflicted_take1.ogg'),
		),
		moon_contractor_dies = list( // Dies as a moonatic, after this the lines go back to normal
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_contractor_dies/user_died_moon1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_contractor_dies/user_died_moon2_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_contractor_dies/user_died_moon3_take1.ogg'),
		),

		moon_darkmatter = list( // Swap sound
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_darkmatter/ammo_swap_darkmatter_moon_take1.ogg'),
		),
		moon_emp = list( // Swap sound
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_emp/ammo_swap_emp_moon_take2.ogg'),
		),
		moon_gyre = list( // Swap sound
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_gyre/ammo_swap_gyre_moon_take3.ogg'),
		),
		moon_thermite = list( // Swap sound
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_thermite/ammo_swap_thermal_moon_take3.ogg'),
		),
		moon_normal = list( // Swap sound
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_normal/ammo_swap_standard_moon_take2.ogg'),
		),

		moon_idle = list( // Bored on the floor
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_idle/idle_moon_take1.ogg'),
		),
		moon_out_of_ammo = list( // Randomized + Repeatable
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_out_of_ammo/empty_mag_moon1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_out_of_ammo/empty_mag_moon2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_out_of_ammo/empty_mag_moon3_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_out_of_ammo/empty_mag_moon4_take1.ogg'),
		),
		moon_pickup = list( // Equipping the gun
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_pickup/on_pickup_moon1_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_pickup/on_pickup_moon2_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_pickup/on_pickup_moon3_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_pickup/on_pickup_moon4_take1.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_pickup/on_pickup_moon5_take2.ogg'),
		),
		moon_reloaded = list( // Insert a new cell
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_reloaded/reloaded_moon1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_reloaded/reloaded_moon2_take1.ogg'),
		),
		moon_user_shot = list( // Getting shot by any bullet
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_user_shot/user_shot_moon1_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_user_shot/user_shot_moon2_take2.ogg'),
			new /datum/dialogue_sound('sound/items/weapons/contractor_gun/moon_conversion/moon_user_shot/user_shot_moon3_take2.ogg'),
		),
	)

	speaker = list( // Not yet implemented
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/speaker/speaker_off_1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/speaker/speaker_off_2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/speaker/speaker_off_3.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/speaker/speaker_off_4.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/speaker/speaker_on_1_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/speaker/speaker_on_2_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/speaker/speaker_on_3_take2.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/speaker/speaker_on_new_user_1_take1.ogg'),
		new /datum/dialogue_sound('sound/items/weapons/contractor_gun/speaker/speaker_on_new_user_2_take1.ogg'),
	)
*/









/datum/component/dialogue_system/contractor_gun/apply_dialogue_channel()
	. = ..()
	apply_channel_to_sound_pool_list(assoc_to_values(kidnapped_sounds_by_rank))
	apply_channel_to_sound_list(user_paid)
	apply_channel_to_sound_list(user_paid_first_time)
	apply_channel_to_sound_pool_list(assoc_to_values(mode_swap_sounds_by_ammo_type))
	apply_channel_to_sound_pool_list(assoc_to_values(mode_unlocked))
	apply_channel_to_sound_list(unathorized_user)
	apply_channel_to_sound_list(unathorized_user_poisoned)
	apply_channel_to_sound_list(deconstruction)
	apply_channel_to_sound_list(overheated)
	apply_channel_to_sound_list(reloaded)
	apply_channel_to_sound_list(empty_mag)
	apply_channel_to_sound_list(activation)
	apply_channel_to_sound_list(box_take_out)
	apply_channel_to_sound_list(box_put_in)
	apply_channel_to_sound_list(gun_smack)
	apply_channel_to_sound_list(user_shot)
	apply_channel_to_sound_list(user_died)
	apply_channel_to_sound_list(scope_activated)
	apply_channel_to_sound_list(idle_on_floor)
	apply_channel_to_sound_list(nope)
	apply_channel_to_sound_list(pointblank_shot)
	apply_channel_to_sound_list(pointblank_shot_scoped)
	apply_channel_to_sound_list(greentext)
	apply_channel_to_sound_list(redtext)
	apply_channel_to_sound_list(darkmatter_hip_fire)
	apply_channel_to_sound_list(darkmatter_refusal)
	apply_channel_to_sound_list(darkmatter_concession)
	apply_channel_to_sound_list(darkmatter_disappointment)
	apply_channel_to_sound_pool_list(assoc_to_values(charge_up_by_ammo_type))
	apply_channel_to_sound_list(darkmatter_singulo_conjured)
	apply_channel_to_sound_list(bomb_activation)
	apply_channel_to_sound_list(bomb_detonated)
	apply_channel_to_sound_list(bomb_defused)
	apply_channel_to_sound_pool_list(assoc_to_values(apocalypse))

/datum/component/dialogue_system/contractor_gun/RegisterWithParent()
	. = ..()
	RegisterSignal(parent, COMSIG_ITEM_PICKUP, PROC_REF(on_pickup))
	RegisterSignal(parent, COMSIG_ITEM_DROPPED, PROC_REF(on_dropped))
	RegisterSignal(parent, COMSIG_ITEM_EQUIPPED, PROC_REF(on_equipped))
	RegisterSignal(parent, COMSIG_ITEM_AFTERATTACK, PROC_REF(on_gun_smack))
	RegisterSignal(parent, COMSIG_CONTRACTOR_CASE_UNLOCKED, PROC_REF(on_removed_from_chargecase))
	RegisterSignal(parent, COMSIG_CONTRACTOR_CASE_LOCKED, PROC_REF(on_stored_in_chargecase))
	RegisterSignal(parent, COMSIG_GAUSS_RIFLE_MODE_CHANGED, PROC_REF(on_mode_changed))
	RegisterSignal(parent, COMSIG_GAUSS_RIFLE_AMMOTYPE_UNLOCKED, PROC_REF(on_mode_unlocked))
	RegisterSignal(parent, COMSIG_FIRING_PIN_AUTH_FAILED, PROC_REF(on_auth_failed))
	RegisterSignal(parent, COMSIG_DESTRUCTIVE_ANALYZER_DESTROY, PROC_REF(on_destructive_analysis))
	RegisterSignal(parent, COMSIG_GAUSS_RIFLE_OVERHEATED, PROC_REF(on_gun_overheat))
	RegisterSignal(parent, COMSIG_GAUSS_RIFLE_CELL_REFILLED, PROC_REF(on_cell_refilled))
	RegisterSignal(parent, COMSIG_GUN_FIRED_EMPTY_CHAMBER, PROC_REF(on_shoot_empty))
	RegisterSignal(parent, COMSIG_COMPONENT_SCOPE_ZOOMED, PROC_REF(on_scope))
	RegisterSignal(parent, COMSIG_GAUSS_RIFLE_IDLE_PROCESS, PROC_REF(play_idle))
	RegisterSignal(parent, COMSIG_GAUSS_RIFLE_OVERHEATED_TRYSHOOT, PROC_REF(try_shoot_overheated))
	RegisterSignal(parent, COMSIG_GAUSS_RIFLE_SCOPE_KICK, PROC_REF(on_point_blank))
	RegisterSignal(parent, COMSIG_GAUSS_RIFLE_DARKMATTER_TRIGGER, PROC_REF(on_darkmatter_trigger))
	RegisterSignal(parent, COMSIG_GAUSS_RIFLE_CHARGE_STARTED, PROC_REF(on_charge_started))
	RegisterSignal(parent, COMSIG_GAUSS_RIFLE_SINGULO_CONJURED, PROC_REF(on_singulo_conjured))
	RegisterSignal(SSdcs, COMSIG_GLOB_CONTRACTOR_BOMB_EXPLODING, PROC_REF(on_bomb_detonated))
	RegisterSignal(SSdcs, COMSIG_GLOB_CONTRACTOR_BOMB_DEFUSED, PROC_REF(on_bomb_defused))
	RegisterSignal(SSdcs, COMSIG_GLOB_HERETIC_ASCENDED, PROC_REF(on_heretic_ascension))
	RegisterSignal(SSdcs, COMSIG_GLOB_BLOB_CRITICAL_MASS, PROC_REF(on_blob_critical_mass))
	RegisterSignal(SSdcs, COMSIG_GLOB_SINGULO_CREATED, PROC_REF(on_singulo_creation))

/// Helper proc, plays a sound from a given sound pool.
/datum/component/dialogue_system/contractor_gun/proc/emit_sound_from_list(list/sound_list, repeatable = FALSE)
	if(!length(sound_list))
		return
	var/datum/dialogue_sound/sound = pick_available_sound(sound_list, parent, parent)
	if(isnull(sound))
		return
	if(!repeatable)
		sound_list -= sound
	sound.play(location = parent)
	var/line_duration = rustg_sound_length(sound.sound_path)
	SEND_SIGNAL(parent, COMSIG_DIALOGUE_SOUND_EMITTED, line_duration)

/datum/component/dialogue_system/contractor_gun/Initialize()
	. = ..()
	greentext_callback = CALLBACK(src, PROC_REF(check_antag_success))
	SSticker.OnRoundend(greentext_callback)

/datum/component/dialogue_system/contractor_gun/Destroy(force)
	LAZYREMOVE(SSticker.round_end_events, greentext_callback)
	greentext_callback = null
	_unregister_holder()
	return ..()

/datum/component/dialogue_system/contractor_gun/proc/_unregister_holder()
	var/mob/prev_holder = current_holder_ref?.resolve()
	if(prev_holder)
		UnregisterSignal(prev_holder, COMSIG_CONTRACTOR_KIDNAPPED)
	current_holder_ref = null

/datum/component/dialogue_system/contractor_gun/UnregisterFromParent()
	_unregister_holder()
	return ..()

/// Plays either a positive/negative line based on wether or not the contractor greentexted
/datum/component/dialogue_system/contractor_gun/proc/check_antag_success()
	if(!contractor_ref)
		return
	var/mob/living/carbon/human/contractor = contractor_ref.resolve()
	var/datum/mind/contractor_mind = contractor?.mind
	if(!contractor_mind)
		return
	var/datum/antagonist/traitor/traitor = contractor_mind.has_antag_datum(/datum/antagonist/traitor)
	var/datum/contractor_state/uplink = traitor?.uplink_handler?.contractor_state
	if(!uplink)
		return
	var/list/sound_pool = redtext
	if(uplink.contracts_completed > 1) // XANTODO ARTURTODO : Determine how they greentext
		sound_pool = greentext
	emit_sound_from_list(sound_pool)

/datum/component/dialogue_system/contractor_gun/proc/on_mode_unlocked(datum/source, obj/item/ammo_casing/energy/casing_path)
	SIGNAL_HANDLER
	emit_sound_from_list(mode_unlocked[casing_path])

/datum/component/dialogue_system/contractor_gun/proc/on_equipped(datum/source, mob/living/equipper, slot)
	SIGNAL_HANDLER
	if(!isliving(equipper))
		return
	if(!(slot & ITEM_SLOT_HANDS))
		return
	if(!contractor_ref)
		meet_my_hero(equipper) // Here is where we meet our hero for the first time (Assumedly)
	if(equipper != contractor_ref?.resolve())
		return
	if(!first_greeting)
		first_greeting = TRUE
		emit_sound_from_list(activation)
		return
	emit_sound_from_list(pickup_sounds)

/// Plays a line when you smack someone with the gun in melee range
/datum/component/dialogue_system/contractor_gun/proc/on_gun_smack(obj/item/axe, atom/target, mob/user, list/modifiers)
	SIGNAL_HANDLER
	emit_sound_from_list(gun_smack)

/// Plays a line when you take the gun out of the suitcase
/datum/component/dialogue_system/contractor_gun/proc/on_removed_from_chargecase(obj/item/source, mob/user)
	SIGNAL_HANDLER
	if(!first_greeting || !user)
		return
	emit_sound_from_list(box_take_out)

/// Plays a line when you lock the suitcase with the gun inside
/datum/component/dialogue_system/contractor_gun/proc/on_stored_in_chargecase(obj/item/source, mob/user)
	SIGNAL_HANDLER
	if(!first_greeting || !user)
		return
	emit_sound_from_list(box_put_in)

/datum/component/dialogue_system/contractor_gun/proc/on_pickup(obj/item/source, mob/living/taker)
	SIGNAL_HANDLER
	_unregister_holder()
	if(!isliving(taker))
		return
	if(!contractor_ref)
		meet_my_hero(taker) // Here is where we meet our hero for the first time (Assumedly)
	im_so_lonely = 0
	var/atom/atom_parent = parent
	if(!isturf(atom_parent.loc))
		return
	current_holder_ref = WEAKREF(taker)
	RegisterSignal(taker, COMSIG_CONTRACTOR_KIDNAPPED, PROC_REF(on_kidnapped))
	drop_line_timerid = addtimer(CALLBACK(src, PROC_REF(try_play_pickup_line), taker), 0.1 SECONDS, TIMER_STOPPABLE | TIMER_UNIQUE | TIMER_OVERRIDE)

/// Registers relevant stuff to the person who became the hero for the gun
/datum/component/dialogue_system/contractor_gun/proc/meet_my_hero(mob/living/hero_of_the_story)
	if(!HAS_TRAIT(hero_of_the_story, TRAIT_CONTRACTOR_IMPLANT))
		return
	contractor_ref = WEAKREF(hero_of_the_story)
	RegisterSignal(hero_of_the_story, COMSIG_LIVING_DEATH, PROC_REF(on_user_died))
	RegisterSignal(hero_of_the_story, COMSIG_ATOM_BULLET_ACT, PROC_REF(on_user_shot))
	RegisterSignal(hero_of_the_story, COMSIG_CONTRACTOR_UI_BOMB_ARMED, PROC_REF(on_bomb_ui_armed)) // Signal is sent to the UI person

/datum/component/dialogue_system/contractor_gun/proc/try_play_pickup_line(mob/living/taker)
	if(!isliving(taker))
		return
	if(!taker?.is_holding(parent))
		return
	var/list/sound_pool = pickup_sounds
	if(!HAS_TRAIT(taker, TRAIT_CONTRACTOR_IMPLANT)) // No implant found?
		sound_pool = unathorized_user
	emit_sound_from_list(sound_pool)

/datum/component/dialogue_system/contractor_gun/proc/on_dropped(obj/item/source, mob/living/user)
	SIGNAL_HANDLER
	_unregister_holder()
	if(!isliving(user))
		return
	COOLDOWN_START(src, im_so_lonely, rand(30 SECONDS, 90 SECONDS))
	var/atom/atom_parent = parent
	if(!isturf(atom_parent.loc))
		return
	if(!HAS_TRAIT(user, TRAIT_CONTRACTOR_IMPLANT)) // No implant found?
		return // Parent call plays a line "hey you forgot me"
	drop_line_timerid = addtimer(CALLBACK(src, PROC_REF(try_play_dropped_line), user), 5 SECONDS, TIMER_STOPPABLE | TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/component/dialogue_system/contractor_gun/proc/try_play_dropped_line(mob/user)
	drop_line_timerid = null
	var/atom/atom_parent = parent
	if(!isturf(atom_parent.loc))
		return

	var/datum/dialogue_sound/sound = pick_available_sound(dropped_sounds, user, atom_parent)
	sound?.play(user, atom_parent)

/// Called when the contractor successfully kidnaps a target.
/datum/component/dialogue_system/contractor_gun/proc/on_kidnapped(mob/source, mob/living/victim)
	SIGNAL_HANDLER

	var/victim_rank = get_special_rank(victim)
	var/list/sound_pool = user_paid
	var/list/sounds_for_rank = kidnapped_sounds_by_rank?[victim_rank]
	if(length(sounds_for_rank))
		sound_pool = sounds_for_rank

	if(first_kidnapping)
		first_kidnapping = FALSE
		if(victim.stat != DEAD) // If our first victim is dead, we will never hear this wonderful line
			sound_pool = user_paid_first_time

	var/datum/dialogue_sound/sound = pick_available_sound(sound_pool, victim, parent)
	sound?.delayed_play(victim, parent, 3 SECONDS)


/**
 * Gets the rank of our victim, will return a special rank if there is one based on priority of things we care about
 * Returns the victim's job if there's nothing else we look for
 */
/datum/component/dialogue_system/contractor_gun/proc/get_special_rank(mob/living/victim)
	if(!victim) // ?????
		return
	// Priority: Corpse -> Antagonist -> Head of staff
	if(IS_SPY(victim))
		if(victim.stat == DEAD) // Spy has a snowflake line for dead spies
			return "Dead Spy"
		return /datum/antagonist/spy

	if(IS_CHANGELING(victim))
		return /datum/antagonist/changeling

	if(victim.stat == DEAD)
		if(victim?.mind?.assigned_role?.job_flags & JOB_HEAD_OF_STAFF)
			return "DEAD HEAD"
		return "DEAD"
	var/datum/antagonist/heretic/heretic_antag = GET_HERETIC(victim)
	if(heretic_antag)
		if(heretic_antag.ascended)
			return "Ascended Heretic" // Lol, Lmao, even!
		return /datum/antagonist/heretic
	if(IS_TRAITOR(victim))
		return /datum/antagonist/traitor
	return victim?.mind?.assigned_role?.title

/datum/component/dialogue_system/contractor_gun/proc/on_mode_changed(obj/item/gun/energy/gauss_rifle/source, mob/living/user, obj/item/ammo_casing/energy/new_mode)
	SIGNAL_HANDLER

	var/list/sound_pool = mode_swap_sounds_by_ammo_type?[new_mode.type]
	var/datum/dialogue_sound/sound = pick_available_sound(sound_pool, user, parent)
	sound?.play(user, parent)

/// Called when the firing pin fails to auth the shooter
/datum/component/dialogue_system/contractor_gun/proc/on_auth_failed(datum/source, mob/user)
	SIGNAL_HANDLER
	emit_sound_from_list(unathorized_user_poisoned)

/// Plays when the bomb is killed by a deconstructive analyzer
/datum/component/dialogue_system/contractor_gun/proc/on_destructive_analysis()
	SIGNAL_HANDLER
	emit_sound_from_list(deconstruction)

/// Plays when the gun ends up overheating
/datum/component/dialogue_system/contractor_gun/proc/on_gun_overheat()
	SIGNAL_HANDLER
	emit_sound_from_list(overheated) //XANTODO: Make this a delayed play so that it has time for the bullet sound to end

/// Plays when the gun is given a cell that allows it to reach max battery
/datum/component/dialogue_system/contractor_gun/proc/on_cell_refilled()
	SIGNAL_HANDLER
	empty_mag_annoyance = 0
	emit_sound_from_list(reloaded)

/// Plays when the user tries to shoot the gun while the cell is completely empty. Goes through the list in order
/datum/component/dialogue_system/contractor_gun/proc/on_shoot_empty()
	SIGNAL_HANDLER
	if(!COOLDOWN_FINISHED(src, empty_mag_cooldown))
		return
	empty_mag_annoyance++
	if(empty_mag_annoyance > length(empty_mag)) // Ran out of lines, will reset the var to 0 when the gun is reloaded
		return
	var/datum/dialogue_sound/sound = empty_mag[empty_mag_annoyance]
	var/line_duration = rustg_sound_length(sound.sound_path)
	sound?.play(location = parent)
	COOLDOWN_START(src, empty_mag_cooldown, (5 SECONDS + line_duration))
// XANTODO: Make it where when you put the gun in the gun case it resets `empty_mag_annoyance` back to 0 as well (Since it recharges the gun)

/// Plays a line when the contractor dies within view of the gun
/datum/component/dialogue_system/contractor_gun/proc/on_user_died(mob/living/source)
	SIGNAL_HANDLER
	emit_sound_from_list(user_died) // XANTODO: Make sure the contractor dies within view of the gun

/// Plays a line when the contractor takes a projectile hit
/datum/component/dialogue_system/contractor_gun/proc/on_user_shot(datum/source, obj/projectile/shot)
	SIGNAL_HANDLER
	if(!COOLDOWN_FINISHED(src, shot_cooldown))
		return
	if(shot.damage <= 0)
		return
	COOLDOWN_START(src, shot_cooldown, 30 SECONDS)
	emit_sound_from_list(user_shot)

/datum/component/dialogue_system/contractor_gun/proc/on_scope(datum/source, mob/user)
	SIGNAL_HANDLER
	emit_sound_from_list(scope_activated)
	scope_activated = list() // Empty out the list after so it doesnt play any more lines

/// Plays an idle line whenever it's sitting on the floor for a while
/datum/component/dialogue_system/contractor_gun/proc/play_idle(datum/source)
	SIGNAL_HANDLER
	if(!COOLDOWN_FINISHED(src, im_so_lonely))
		return
	im_so_lonely++
	if(im_so_lonely > length(idle_on_floor))
		return
	var/datum/dialogue_sound/sound = idle_on_floor[im_so_lonely]
	var/line_duration = rustg_sound_length(sound.sound_path)
	sound?.play(location = parent)
	COOLDOWN_START(src, im_so_lonely, (25 SECONDS + line_duration))

/// Plays a line when you try to shoot the gun while it's overheated
/datum/component/dialogue_system/contractor_gun/proc/try_shoot_overheated(datum/source)
	SIGNAL_HANDLER
	emit_sound_from_list(nope)

/// Plays a line when you shoot someone in point-blank range
/datum/component/dialogue_system/contractor_gun/proc/on_point_blank(datum/source, mob/living/user, pointblank = FALSE)
	SIGNAL_HANDLER
	if(!pointblank) // We only care if we PB
		return
	var/list/sound_pool = pointblank_shot
	if(HAS_TRAIT(user, TRAIT_USER_SCOPED))
		sound_pool = pointblank_shot_scoped
	emit_sound_from_list(sound_pool)

/// Hip firing darkmatter gets the gun more and more fed up with you, until it refuses to fire it at all.
/// A hip shot only goes off if its line gets to play, so spamming while the gun is still talking does nothing
/datum/component/dialogue_system/contractor_gun/proc/on_darkmatter_trigger(datum/source, mob/living/user, hip_shot)
	SIGNAL_HANDLER
	switch(darkmatter_mood)
		if(DARKMATTER_STEVE_REFUSING)
			pester_about_darkmatter()
			return COMPONENT_DARKMATTER_REFUSED
		if(DARKMATTER_STEVE_RESIGNED)
			if(!hip_shot)
				return NONE
			var/datum/dialogue_sound/sound = darkmatter_disappointment[1]
			return sound.play(location = parent) ? NONE : COMPONENT_DARKMATTER_REFUSED
	if(!hip_shot)
		return NONE
	if(darkmatter_hip_fires >= length(darkmatter_hip_fire))
		var/datum/dialogue_sound/sound = darkmatter_refusal[1]
		if(sound.play(location = parent))
			darkmatter_mood = DARKMATTER_STEVE_REFUSING
		return COMPONENT_DARKMATTER_REFUSED
	var/datum/dialogue_sound/sound = darkmatter_hip_fire[darkmatter_hip_fires + 1]
	if(!sound.play(location = parent))
		return COMPONENT_DARKMATTER_REFUSED
	darkmatter_hip_fires++
	return NONE

/// Trying to fire darkmatter while the gun refuses. Only moves on when the line actually plays, so you have to sit through all of them
/datum/component/dialogue_system/contractor_gun/proc/pester_about_darkmatter()
	if(darkmatter_nags < length(darkmatter_nope))
		var/datum/dialogue_sound/sound = darkmatter_nope[darkmatter_nags + 1]
		if(sound.play(location = parent))
			darkmatter_nags++
		return
	var/datum/dialogue_sound/sound = darkmatter_concession[1]
	if(sound.play(location = parent))
		darkmatter_mood = DARKMATTER_STEVE_RESIGNED

/// Winding up an empowered shot
/datum/component/dialogue_system/contractor_gun/proc/on_charge_started(datum/source, obj/item/ammo_casing/energy/gauss/casing, mob/living/user)
	SIGNAL_HANDLER
	emit_sound_from_list(charge_up_by_ammo_type[casing.type], repeatable = TRUE)

/// Our darkmatter round just turned a singularity into a dark matter one
/datum/component/dialogue_system/contractor_gun/proc/on_singulo_conjured(datum/source)
	SIGNAL_HANDLER
	emit_sound_from_list(darkmatter_singulo_conjured)

/// Plays when the bomb is armed by the contractor via their UI
/datum/component/dialogue_system/contractor_gun/proc/on_bomb_ui_armed(datum/source)
	SIGNAL_HANDLER
	emit_sound_from_list(bomb_activation)

/// Plays when the bomb explodes
/datum/component/dialogue_system/contractor_gun/proc/on_bomb_detonated(datum/source)
	SIGNAL_HANDLER
	var/line_to_play = pick(1,2)
	emit_sound_from_list(bomb_detonated[line_to_play])

/// Plays when the bomb is defused by the crew
/datum/component/dialogue_system/contractor_gun/proc/on_bomb_defused(datum/source)
	SIGNAL_HANDLER
	var/line_to_play = pick(1,2)
	emit_sound_from_list(bomb_defused[line_to_play])

/// Plays a line when a heretic ascends
/datum/component/dialogue_system/contractor_gun/proc/on_heretic_ascension(datum/antagonist/heretic/heretic_datum)
	SIGNAL_HANDLER
	if(!heretic_datum?.heretic_path?.route)
		return
	var/datum/dialogue_sound/sound = pick_available_sound(apocalypse[heretic_datum.heretic_path.route], parent, parent)
	sound?.delayed_play(parent, parent, 3 SECONDS)

/// Plays a line when the blob reaches critical mass
/datum/component/dialogue_system/contractor_gun/proc/on_blob_critical_mass()
	SIGNAL_HANDLER
	var/datum/dialogue_sound/sound = pick_available_sound(apocalypse[COMSIG_GLOB_BLOB_CRITICAL_MASS], parent, parent)
	sound?.delayed_play(parent, parent, 5 SECONDS)

/// Plays a line when any singularity is initialized
/datum/component/dialogue_system/contractor_gun/proc/on_singulo_creation(type = /obj/singularity)
	SIGNAL_HANDLER
	var/datum/dialogue_sound/sound = pick_available_sound(apocalypse[type], parent, parent) // Type can be either normal or dark matter
	sound?.delayed_play(parent, parent, 3 SECONDS)



#undef DARKMATTER_STEVE_ANNOYED
#undef DARKMATTER_STEVE_REFUSING
#undef DARKMATTER_STEVE_RESIGNED
