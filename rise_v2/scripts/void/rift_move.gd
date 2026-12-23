class_name RiftMove
extends RefCounted
## One enemy that Void has just moved. See RiftRules.moved.

var serial: int = -1
var from: Vector3
var to: Vector3
## True if it vanished here and appeared there. False if the floor folded.
var is_relocated: bool = false
