extends SceneTree
func _init():
    var scn = load('res://scenes/player/Player.tscn').instantiate()
    var anim = scn.get_node('AnimationPlayer')
    print('anim count: ', anim.get_animation_list().size())
    for a in anim.get_animation_list():
        var an = anim.get_animation(a)
        print('Anim: ', a)
        for i in an.get_track_count():
            print('  Track: ', an.track_get_path(i))
    quit()
