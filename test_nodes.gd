extends SceneTree
func _init():
    var a = load('res://assets/player.gltf').instantiate()
    var p = a.get_path_to(a.get_node('right_arm'))
    print('path: ', p)
    for child in a.get_children():
        print(child.name)
    quit()
