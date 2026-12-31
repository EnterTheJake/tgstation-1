/datum/uplink_category/contractor
	name = "Contractor"
	weight = 10

/datum/uplink_item/bundles_tc/contract_kit
	name = "Cybersun Contract Kit"
	desc = "ANNETODO" // ANNETODO
	item = /obj/item/storage/box/syndicate/contract_kit
	category = /datum/uplink_category/contractor
	cost = 20
	purchasable_from = UPLINK_TRAITORS

/datum/uplink_item/bundles_tc/contract_kit/purchase(mob/user, datum/uplink_handler/uplink_handler, atom/movable/source)
	. = ..()
	if(uplink_handler.telecrystals > 0)
		uplink_handler.purchase_raw_tc(user, uplink_handler.telecrystals, source)
	SEND_SIGNAL(uplink_handler, COMSIG_UPLINK_HANDLER_BRICKED)

/datum/uplink_item/contractor
	restricted = TRUE
	category = /datum/uplink_category/contractor
	purchasable_from = UPLINK_CONTRACTOR

// XANTODO: All these costs are 0 for debug purposes

// TODO make this go down by 2 per succesfull abduction with a minimum of 6
/datum/uplink_item/contractor/drone
	name = "Contractor Retrieval Drone"
	desc = "" // ANNETODO
	item = /obj/item/antag_spawner/loadout/contractor/borg
	limited_stock = 1
	cost = 0//12

/datum/uplink_item/contractor/gauss_rifle
	name = "Raijin Horizon Gauss Rifle"
	desc = "A scoped, suppressed gauss weapon built for utility and subterfuge rather than protracted \
		firefights. Ships in a maintenance case alongside a spare nanite cell, chambered in 2mm FM and \
		loaded with the standard and gyre patterns. Scoping in and holding the shot empowers whatever \
		round is selected, at a steeper nanite cost." // ANNETODO
	item = /obj/item/storage/contractor_gun_case
	limited_stock = 1
	cost = 0//7

/datum/uplink_item/contractor/gauss_nanites
	name = "Raijin Horizon Nanite Cell"
	desc = "A spare twenty-five nanite power store for the Raijin Horizon. Applying it to the rifle tops \
		the magazine straight back up, no recharger or case required."// ANNETODO
	item = /obj/item/stock_parts/power_store/gauss_nanites
	cost = 0//2

/datum/uplink_item/contractor/gauss_emp
	name = "Raijin Horizon Smart EMP Magazine"
	desc = "Teaches the Raijin's fabricator the smart EMP pattern. Harmless to flesh, but the ionized \
		burst walks all over electronics, and it is specifically resonated to keep Area Power Controllers \
		down for minutes at a time. Empowered shots trade a light pulse for a heavy one."// ANNETODO
	item = /obj/item/ammo_box/magazine/gauss/emp
	limited_stock = 1
	cost = 0//1

/datum/uplink_item/contractor/gauss_red_sun
	name = "Raijin Horizon Red Sun Magazine"
	desc = "Teaches the Raijin's fabricator the red sun pattern. A microfusion cascade that sets its \
		target alight and lays thermite over whatever it lands on. Hold the scope longer and the round \
		flies faster, burns hotter, and is likelier to stay lodged in the wound."// ANNETODO
	item = /obj/item/ammo_box/magazine/gauss/thermite
	limited_stock = 1
	cost = 0//2

/datum/uplink_item/contractor/gauss_darkmatter
	name = "Raijin Horizon Dark Matter Magazine"
	desc = "Teaches the Raijin's fabricator the darkmatter pattern. A long channel roots you in place \
		before a translocated sliver destabilises along the whole firing line, dragging everything in it \
		together and tearing through walls, armour and bystanders alike. Empties the magazine per shot."// ANNETODO
	item = /obj/item/ammo_box/magazine/gauss/darkmatter
	limited_stock = 1
	cost = 0//5

/datum/uplink_item/contractor/dart_gun
	name = "Dart Gun Module"
	desc = "ANNETODO"// ANNETODO
	item = /obj/item/mod/module/dart_gun
	cost = 0


// The whole fucking category is TODO | XANTODO | JAKETODO | ANNETODO zzzzzzzzzzzz

/datum/uplink_item/contractor/XANTODO // Oh yeah I'm TODOING the type path :)

/datum/uplink_item/contractor/XANTODO/baton_cuffing
	name = "Baton cuffing upgrade"
	desc = "Gives your baton the ability to cuff victims" // ANNETODO
	cost = 0
	item = /obj/item/baton_upgrade/cuffing

/datum/uplink_item/contractor/XANTODO/baton_nodrop
	name = "Baton nodrop upgrade"
	desc = "After many years of advanced RND research, involving a ton of manpower from multiple scientists of all types of branches. \
			Turns out the best way to not lose a baton is by simply putting a strap on your wrist..."// ANNETODO
	cost = 0
	item = /obj/item/baton_upgrade/nodrop

/datum/uplink_item/contractor/XANTODO/laughing_gas
	name = "Itching gas module"
	desc = "ANNETODO"// ANNETODO
	cost = 0
	item = /obj/item/mod/module/laughing_gas

/datum/uplink_item/contractor/XANTODO/snatcher
	name = "snatcher module"
	desc = "ANNETODO"// ANNETODO
	cost = 0
	item = /obj/item/mod/module/energy_net/snatcher

/datum/uplink_item/contractor/XANTODO/scorpion_hook
	name = "Scorpion hook module"
	desc = "ANNETODO"// ANNETODO
	cost = 0
	item = /obj/item/mod/module/energy_net/scorpion_hook

/datum/uplink_item/contractor/XANTODO/contractor_emag
	name = "Cryptographic Sequencer++ Alpha Sigma Sigma" // ANNETODO
	desc = "ANNETODO"// ANNETODO
	cost = 0
	item = /obj/item/card/emag/doorjack/contractor
