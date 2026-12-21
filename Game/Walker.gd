extends CharacterBody3D

signal step(steel: bool)
var eye := Camera3D.new()
var torch := SpotLight3D.new()
var sensitivity := 0.00225
var active := false
var stamina := 1.0
var limited := false
var tired := false
var stride := 0.0
var sway := 0.0
var crouch := 0.0

func _ready() -> void:
    var hull := CollisionShape3D.new()
    hull.shape = CapsuleShape3D.new()
    hull.shape.radius = 0.284
    hull.shape.height = 1.76
    hull.position.y = 0.88
    add_child(hull)
    floor_snap_length = 0.42
    floor_max_angle = deg_to_rad(46.0)
    floor_constant_speed = true
    add_child(eye)
    eye.current = true
    eye.fov = 69
    eye.near = 0.04
    eye.far = 65
    eye.position.y = 1.615
    eye.add_child(torch)
    torch.position = Vector3(0.1,-0.085,-0.06)
    torch.light_color = Color("fff4d8")
    torch.light_energy = 4.6
    torch.spot_range = 12.5
    torch.spot_attenuation = 0.66
    torch.spot_angle = 24
    torch.spot_angle_attenuation = 2.1
    torch.visible = false
    reset()

func reset() -> void:
    position = Vector3(-24.44,0.07,-3.04)
    velocity = Vector3.ZERO
    rotation.y = 0.34
    eye.rotation.x = -0.07
    torch.visible = false
    stride = 0.0
    crouch = 0.0

func look(offset: Vector2) -> void:
    rotation.y -= offset.x * sensitivity
    eye.rotation.x = clampf(eye.rotation.x - offset.y*sensitivity,-1.44,1.44)

func held(key: int) -> float:
    return float(Input.is_physical_key_pressed(key))

func _physics_process(dt: float) -> void:
    if not active:
        return
    rotation.y += (held(KEY_LEFT) - held(KEY_RIGHT))*dt*2.15
    var walking := Vector2(held(KEY_D) - held(KEY_A),held(KEY_S)-held(KEY_W)+held(KEY_DOWN)-held(KEY_UP)).limit_length()
    var slow := held(KEY_C)>0 or held(KEY_CTRL)>0
    var run := held(KEY_SHIFT)>0 and not slow
    if limited:
        if stamina>=.29:tired=false
        run=run and not tired
        stamina=clampf(stamina+dt*(-.142 if run and walking.length()>.01 else .194),0,1)
        if stamina<=0:tired=true
        eye.rotation.z=lerpf(eye.rotation.z,.025*sin(sway*.54) if run else 0.0,dt*9)
    else:
        tired=false
    var speed := 1.6 if slow else (5.4 if run else 3.18)
    var direction := basis*Vector3(walking.x,0,walking.y)*speed
    velocity.x = move_toward(velocity.x,direction.x,dt*31)
    velocity.z = move_toward(velocity.z,direction.z,dt*31)
    if is_on_floor():
        velocity.y = 0
    else:
        velocity.y -= dt*16
    var old := position
    move_and_slide()
    var d := Vector2(position.x-old.x,position.z-old.z).length()
    if is_on_floor() and d>0.001:
        stride += d
        sway += d*3.92
        if stride > (1.41 if run else (0.77 if slow else 1.08)):
            stride = 0
            step.emit(position.x>30 or position.z<-10)
    crouch = move_toward(crouch,float(slow),dt*4.5)
    var bob := sin(sway)*minf(1.0,d/maxf(0.001,dt*2.0))*(0.031 if run else 0.018)
    eye.position.y = lerpf(eye.position.y,1.615-0.44*crouch+bob,1.0-exp(-dt*17))
    if position.y < -8.7:
        reset()
