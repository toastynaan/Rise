class_name PlayerTraits
extends Node
## The rule changes the player currently has, as a set of names.
##
## Add as a child of Player, named "Traits".
##
## A trait comes from a passive card (its ability id) or from a class (the
## names in ClassDefinition.traits). Systems ask has() before applying a
## rule, for example `traits.has(&"bleeding_edge")`.
##
## Trait names in use:
##   front_line, second_wind, double_cast, lingering, Common classes. See
##   first_cut, light_feet, brace, hold_ground,       CommonRules
##   rage, bloodied, grave_call, pack_leader
##   ruin                                             Herald of Ruin. CommonRules
##   the trait_names in passive_upgrades.tres         the better version of a
##                                                    passive. See TraitRule.grade
##   bleeding_edge, aftershock, momentum, whetstone,  passives
##   stumbling_block
##   wildfire, shatter, conductor, unravel,           passives that change
##   pressure_points                                  a status. See StatusTraits
##   soul_feast                                       passive. See Souls
##   clean_cut, weak_seams, standing_dead,            Severer
##   falling_timber, verdict, nothing_is_whole
##   through_the_gap, carried_on_the_wind,            Bladedancer. BladeRules
##   untouched, parting_gift, second_pass,            says where each Blade
##   unseen_edge                                      trait is handled
##   open_wounds, red_footprints, blood_debt         Blood passives
##   bloodthirst, thin_blood, ripe, red_shell,       Blood Reaper. BloodRules
##   blood_returned, red_harvest                     says where each is handled
##   red_haze, blood_price, cornered,                Bloodrager
##   nothing_to_lose, paid_in_full,
##   too_angry_to_die
##   pile_up                                          passive. See ForceTraits
##   living_shot                                     Kineticist. See also
##                                                   ForceTraits
##   sword_dominion                                   Fusion. See FlightCuts,
##                                                   BodyImpacts, blade_orbit.gd
##   second_flock, sword_throne                       Sword Emperor. See
##                                                   ten_thousand_swords.gd
##   fusion_skill_haste                               every Fusion class. See
##                                                   ManualSkill
##   dead_weight, grave_walk, worthy_dead             passives. See army/rites
##   master_of_the_dead, stolen_curses, encircle,
##   no_rest, from_below, arise                       Necromancer
##   gravedigger, tainted_ground, grasping_hands,
##   iron_grip, one_body, endless_graveyard           Gravekeeper
##   bone_rain, fusion_skill_haste, the_grave_tide    Grave Warlord. See
##                                                   hurl_the_host.gd
##   grave_tide, deathblade                           the rules of Fusions, on
##                                                   for everyone who holds one
##   flashpoint, ashes                                passives. See FireRules
##   combustion, open_flame, critical_mass,
##   second_dawn, meteor_shower, undying_flame        Pyromancer. See FireRules
##   heat, smother, backblaze, phoenix,
##   scorched_earth, heart_of_the_volcano             Ashwalker. See FireRules
##   black_ice, cold_skin                             passives. See FrostRules
##   one_block, preserved, glass_floor, archon_of_ice,
##   frozen_domain, winters_dominion                  Cryomancer. See FrostRules
##   breaker, scattered, downhill, head_on, iceberg,
##   moving_glacier                                   Icebreaker. See FrostRules
##   slip_through, last_spark                         passives. See LightningRules
##   long_arc, conduction, lightning_rod, three_rods,
##   forked_spear, no_distance                        Stormcaller. LightningRules
##   thunder_at_your_heels, two_places_at_once,
##   too_fast_to_touch, ahead_of_the_thunder,
##   lit_path, become_the_storm                       Stormrunner. LightningRules
##   lost, tears                                      passives. See VoidRules
##   displacement, carrier, left_open, no_vacancy,
##   white_hole, no_walls                             Riftwalker. See VoidRules
##   borrowed_ground, overlap, no_room, dead_star,
##   short_distance, the_long_yard                    Voidheart. See VoidRules
##   restless_souls, death_knell                      passives. See SoulRules
##   the_toll, weary_flesh, full_harvest,
##   nothing_wasted, the_pale_reaper, deaths_due      Soulreaper. See SoulRules
##   divided_soul, borrowed_curse, crossfire,
##   the_way_back, beside_yourself, two_bodies        Twinsoul. See SoulRules
##   follow_through, open_ground                      passives. See RuptureRules
##   step_in, through_the_body, one_at_a_time,        Monk. KiRules says where
##   broken_rhythm, dragon_returns,                   each is handled
##   every_breath_a_blow
##   slip, half_a_beat_late, never_stand_still,       Shadowboxer. See KiRules
##   crossed_blows, eight_shadows,
##   space_between_blows
##   friendly_fire, first_blow, out_through_the_gap   passives. See AegisRules
##   count_of_five, shared_verdict, stand_fast,       Bulwark. AegisRules says
##   still_standing, three_times_over, human_shield   where each is handled
##   bowl_over, fresh_guard, headlong, no_way_around,
##   shield_bearers, the_long_charge                  Vanguard. See AegisRules
##   answering_cut, thousand_silent_blades            Deathblade. See As One
##   bloodbound                                       Fusion. See BloodboundRule
##                                                   and ArmyRecruiter
##   woven_flesh, red_host                            Bloodbinder. See ClosedRanks
##   crimson_edge                                     the rule of a Fusion. See
##                                                   CrimsonEdgeRule
##   standing_blood, red_severance                    Crimson Edge line. See
##                                                   red_draw.gd
##   bloodgrip                                        the rule of a Fusion. See
##                                                   BloodgripRule
##   encore, tyrant_of_flesh                          Bloodgrip line. See
##                                                   curtain_call.gd
##   kinetic_inferno                                  the rule of a Fusion. See
##                                                   KineticInfernoRule
##   rolling_fire, world_annihilator                  Kinetic Inferno line. See
##                                                   firelift.gd
##   infernal_legion                                  the rule of a Fusion. See
##                                                   InfernalLegionRule
##   ranks_of_ash, emperor_of_ash                     Infernal Legion line. See
##                                                   tower_of_the_damned.gd
##   hellfire                                         the rule of a Fusion. See
##                                                   HellfireRule
##   blood_downpour, sovereign_flame                  Hellfire line. See
##                                                   hellmouth.gd, HellfireRule
##   searing_edge, cinder_lines, suns_edge            Fusion and its class line.
##                                                   See SearingEdgeRule
##   thermal_shock, long_breath,                      Fusion and its class line.
##   elemental_cataclysm                              See ThermalShockRule,
##                                                   pressure_jet.gd
##   cold_steel, white_silence, the_last_winter       Fusion and its class line.
##                                                   See ColdSteelRule,
##                                                   the_long_silence.gd
##   frozen_legion                                    the rule of a Fusion. See
##                                                   FrozenLegionRule
##   winter_muster, iron_winter                       Frozen Legion line. See
##                                                   ColdPair, FrozenLegionRule
##   red_ice                                          the rule of a Fusion. See
##                                                   RedIceRule
##   flying_stakes, red_winter                        Red Ice line. See
##                                                   impalers_row.gd
##   glacial_cataclysm                                the rule of a Fusion. See
##                                                   GlacialCataclysmRule
##   cold_collision, great_avalanche                  Glacial Cataclysm line. See
##                                                   sheer_ice.gd
##   storm_edge, heavens_verdict, edge_of_the_storm   Fusion and its class line.
##                                                   See StormEdgeRule,
##                                                   follow_the_blade.gd
##   skyhold, storm_emperor, the_sky_itself           Fusion and its class line.
##                                                   See SkyholdRule,
##                                                   throne_of_storms.gd
##   plasma, plasma_overlord, the_captive_star        Fusion and its class line.
##                                                   See PlasmaRule,
##                                                   grounding_rod.gd
##   absolute_storm, back_down_the_line,              Fusion and its class line.
##   the_absolute_storm                               See AbsoluteStormRule,
##                                                   white_thread.gd
##   live_blood, live_wire, the_living_current       Fusion and its class line.
##                                                   See LiveBloodRule,
##                                                   bloodstream.gd
##   storm_legion, passed_along,                     Fusion and its class line.
##   the_storm_that_wakes                            See StormLegionRule,
##                                                   Galvanized,
##                                                   breath_of_life.gd
##   open_vein, both_ends_open, wound_in_the_world   Fusion and its class line.
##                                                   See OpenVeinRule,
##                                                   exit_wound.gd
##   dimensional_storm, the_ring_closes,             Fusion and its class line.
##   thunder_without_a_sky                           See DimensionalStormRule,
##                                                   banishing_thunder.gd
##   world_cut, crumbling_edge, edge_of_the_world     Fusion and its class line.
##                                                   See WorldCutRule,
##                                                   room_gap.gd
##   terminal_velocity, endless_fall,                 Fusion and its class line.
##   point_of_no_return                              See TerminalVelocityRule,
##                                                   the_bottom_falls_out.gd
##   rift_legion, hollow_roads, every_grave           Fusion and its class line.
##                                                   See RiftLegionRule,
##                                                   down_together.gd
##   riftfire, rift_pyrarch,                          Fusion and its class line.
##   lord_of_the_burning_door                         See RiftfireRule,
##                                                   trapdoor.gd
##   frozen_dimension,                                Fusion and its class line.
##   keeper_of_the_frozen_dimension,                  See FrozenDimensionRule,
##   the_still_world                                  step_outside.gd
##   soul_reaver, ebb, bottomless_cup                Fusion and its class line.
##                                                   See SoulReaverRule,
##                                                   the_spilled_cup.gd
##   soulflame, kept_flame, last_light               Fusion and its class line.
##                                                   See SoulflameRule, vigil.gd
##   spirit_of_winter, white_pack, long_night        Fusion and its class line.
##                                                   See SpiritWolf, winter_ride.gd
##   spirit_storm, open_line,                        Fusion and its class line.
##   voice_of_the_silent_sky                         See SpiritStormRule,
##                                                   last_march.gd
##   devouring_abyss, lead_the_pit,                  Fusion and its class line.
##   what_the_pit_gives_back                         See AbyssRule,
##                                                   by_the_fingertips.gd
##   death_warrant, two_necks, above_every_neck      Fusion and its class line.
##                                                   See DeathWarrantRule
##   out_of_body, no_one_home, the_hollowing         Fusion and its class line.
##                                                   See OutOfBodyRule
##   empty_sword, there_and_back, the_way_you_came    Fusion and its class line.
##                 See EmptySwordRule
##   rebound, it_comes_to_you, moves_mountains        Fusion and its class line.
##                 See ReboundRule
##   hollow_fist, morning_drill, passing_the_fist     Fusion and its class line.
##                 See HollowFistRule
##   death_dominion, fed_by_the_fallen, unburied_court   Fusion and its class
##   shatterguard, fallen_arms, the_last_word            Fusion and its class
##   recoil, battering_body, immovable_object            Fusion and its class
##   deathwatch, shield_bash, last_relief                Fusion and its class
##                                                   line. See DeathDominionRule
##   galvanic_fist, passed_along_the_line,           Fusion and its class line.
##   thousand_fisted_storm                           See GalvanicFistRule,
##                                                   one_inch_punch.gd
##   vanishing_blow, left_standing,                  Fusion and its class line.
##   blow_from_nowhere                               See VanishingBlowRule,
##                                                   shattered_air.gd
##   borrowed_strength, row_of_ghosts,               Fusion and its class line.
##   the_borrowed_god                                See BorrowedStrengthRule,
##                                                   wear_the_beast.gd
##   heartbeat, passed_on, last_heartbeat            Fusion and its class line.
##                                                   See HeartbeatRule,
##                                                   second_heart.gd
##   dragon_fist, dragon_turns, sun_dragon           Fusion and its class line.
##                                                   See DragonFistRule,
##                                                   dragon_rush.gd
##   white_crane, never_down, white_road             Fusion and its class line.
##                                                   See WhiteCraneRule,
##                                                   falling_crane.gd
##   misdirection, second_front, hand_from_nowhere   Fusion and its class line.
##                                                   See MisdirectionRule
##   afterlife, sworn_twice, outlives_death          Fusion and its class line.
##                                                   See AfterlifeRule
##   broken_guard, there_and_back, unbroken_fist     Fusion and its class line.
##                                                   See BrokenGuardRule
##   martyr, hurled_back, hedge_of_thorns            Fusion and its class line.
##                                                   See MartyrRule,
##                                                   crown_of_thorns.gd
##   divine_flame, walking_sun, every_brand_burns    Fusion and its class line.
##                                                   See DivineFlameRule,
##                                                   white_heat.gd
##   hollow_ice, flying_splinters, the_empty_king    Fusion and its class line.
##                                                   See HollowIceRule,
##                                                   shell_game.gd
##   countercurrent, struck_in_passing,              Fusion and its class line.
##   shield_of_storms                                See CountercurrentRule,
##                                                   take_the_bolt.gd

signal changed

var _traits: Dictionary = {}


func add(trait_name: StringName) -> void:
	_traits[trait_name] = true
	changed.emit()


## For the training menu. A run never takes a trait away.
func remove(trait_name: StringName) -> void:
	if _traits.erase(trait_name):
		changed.emit()


func has(trait_name: StringName) -> bool:
	return _traits.has(trait_name)


func get_all() -> Array:
	return _traits.keys()
