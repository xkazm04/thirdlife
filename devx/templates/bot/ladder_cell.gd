extends "support/pilot.gd"
## The ladder cell {{level}} x {{hand}} of {{name}} (written by `tl new ladder`): the house pilot at level {{level}} through
## the {{hand}} hand. tl ladder runs it over N seeds; it is found on disk and is not listed in pack.json.


func _init() -> void:
	level = {{index}}
	level_name = "{{level}}"
	hand_profile = "{{hand}}"
