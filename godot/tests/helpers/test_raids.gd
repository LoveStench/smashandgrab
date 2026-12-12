class_name TestRaids
extends RefCounted
## Shortcuts for raid tests.


## Sets off life pod 0 with a short countdown and stands the player in it:
## extracts within 50 ticks.
static func leave(raid: RaidLevel) -> void:
	raid.raid_def.pod_seconds = 0.5
	raid.raid_def.pod_board_seconds = 0.2
	raid.player.position = raid.layout.pods[0]
	raid.run.start_pod(0)
