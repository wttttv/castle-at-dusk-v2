extends RefCounted

## Answer the actual choice cards. A bit per junction makes mixed runs
## reproducible without adding any test-only behavior to the campaign.
const CHOICE := "res://scripts/path_choice.gd"


static func install(tree: SceneTree, mask := 0) -> void:
	tree.node_added.connect(func(node: Node):
		if node is CanvasLayer and node.get_script() and node.get_script().resource_path == CHOICE:
			node.ready.connect(func():
				var index: int = (mask >> (node.fork - 2)) & 1
				node._buttons[index].call_deferred("emit_signal", "pressed")
			, CONNECT_ONE_SHOT)
	)
