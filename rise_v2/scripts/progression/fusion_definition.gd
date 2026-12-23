class_name FusionDefinition
extends Resource
## What two schools make together. One .tres file per Fusion in
## resources/fusions/. See Fusions.

@export var id: StringName = &""
@export var display_name: String = ""
@export var schools: Array[Schools.School] = []
## The rule, in plain words. Shown in the status window.
@export_multiline var rule: String = ""
