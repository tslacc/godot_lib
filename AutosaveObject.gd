## Defines an object with a [member name] and [method getData] and [method setData] for arbitrary data.
## [br]Automatically registers itself with [SaveHandler] when initialized.
@abstract class_name AutosaveObject extends RefCounted

## Identifier. Should be unique.
var name : StringName = &"";
## Force name to be declared and register object.
func _init(n : StringName) -> void:
	print("initialized AutosaveObject %s (%s) %s"%[n, self, get_stack()])
	name = n;
	SaveHandler.registerObject(self);
## Controlled by abstract methods [method getData] and [method setData].
var data : Variant:
	get = getData,
	set = setData
## Overload these to declare what happens when data is read or written.
@abstract func getData() -> Variant;
@abstract func setData(newData : Variant) -> void;
