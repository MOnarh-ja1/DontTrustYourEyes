extends Node3D
# Each section keeps its collision bodies. Only drawable objects are culled.
var floors: Array[Node3D] = []
var rooms: Array[Node3D] = []
var lamps: Array[Light3D] = []
var shadows := not OS.has_feature("web")
var last_position := Vector3.INF
var active_floor := -1

func install(map: Node3D) -> void:
    add_child(map)
    for branch in map.get_children():
        if not branch is Node3D:
            continue
        floors.append(branch)
        for group in branch.get_children():
            if group.name.begins_with("R") and group.name.substr(1,2).is_valid_int():
                rooms.append(group)
                # The corridor walls must stay visible when distant interiors are hidden.
                for part in group.get_children():
                    if part is Node3D and absf(part.global_position.z)<2.18:
                        part.reparent(branch)
        for light in branch.find_children("*","Light3D",true,false):
            if light.shadow_enabled:
                lamps.append(light)
                light.shadow_enabled = false
        for stair in branch.find_children("ReturnStair_*","Node3D",true,false):
            for shape in stair.find_children("*","CollisionShape3D",true,false):
                shape.disabled = true
    # Match the 18 cm steps with continuous collision ramps for the capsule.
    for i in [1,2]:
        var y: float = -3.6*i
        wall(Vector3(31.5,y+0.9,-1),Vector3(sqrt(12.24),0.12,1.98),atan(0.6))
        wall(Vector3(31.5,y+2.7,1),Vector3(sqrt(12.24),0.12,1.98),-atan(0.6))
    wall(Vector3(31.515,2.4,0),Vector3(3.03,10.8,0.205))
    # Guard the lift while its doors are stationary.
    wall(Vector3(-30.16,2.4,0),Vector3(0.13,11.0,4))
    # A short lip at the blocked end prevents stepping round the handrail.
    wall(Vector3(30.025,0.75,-1),Vector3(0.12,1.5,1.98))
    wall(Vector3(30.025,-6.45,1),Vector3(0.12,1.5,1.98))

func wall(top: Vector3, size: Vector3, tilt: float=0.0) -> void:
    var body := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    collision.shape = BoxShape3D.new()
    collision.shape.size = size
    body.position = top-Vector3.UP*size.y*0.5/cos(tilt)
    body.rotation.z = tilt
    body.add_child(collision)
    add_child(body)

func update_view(pos: Vector3, level: int, force := false) -> void:
    if not force and active_floor==level and last_position.distance_squared_to(pos)<0.42:
        return
    last_position = pos
    active_floor = level
    for i in floors.size():
        floors[i].visible = i==level or (pos.x>23.0 and absf(pos.y+3.6*i)<4.0)
    for room in rooms:
        var center := room.global_position
        var near_corridor := absf(pos.z)<2.65
        room.visible = absf(center.x-pos.x)<(21.0 if near_corridor else 16.0)
    for light in lamps:
        var delta := light.global_position-pos-Vector3.UP*1.6
        light.shadow_enabled = shadows and delta.length_squared()<40 and absf(delta.y)<2.5
