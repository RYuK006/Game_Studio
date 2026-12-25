@abstract
class_name HeatResponderBase
extends CharacterBody3D
## Base contract unifying Local PD, Cyber Task Force, Syndicate Hit Squads,
## Joint Task Force, and Federal Raid NPC responders.

@abstract func get_heat_tier() -> int
@abstract func assign_squad_order(order: Dictionary) -> void
