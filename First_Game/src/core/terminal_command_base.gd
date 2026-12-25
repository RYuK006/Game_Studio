@abstract
class_name TerminalCommandBase
extends RefCounted
## Base contract for fictional Loop 2 diegetic OS CLI commands
## (scan, ping, route, mask, hijack, trip, pull, scrub, abort).

@abstract func command_name() -> String
@abstract func execute(args: PackedStringArray, ctx: Dictionary) -> Dictionary
