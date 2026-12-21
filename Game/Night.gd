extends Node3D
const Beast = preload("res://Game/Hollow.gd")
const Locker = preload("res://Assets/Furniture/StaffLocker.tscn")
const SFX = [preload("res://Game/Rasp.wav"),preload("res://Game/Bite.wav"),preload("res://Assets/Audio/Pulse.wav"),preload("res://Assets/Audio/Impact_2.wav"),preload("res://Assets/Audio/Drop_1.wav"),preload("res://Assets/Audio/Breathing.wav"),preload("res://Assets/Audio/Door_Creak_3.wav"),preload("res://Assets/Audio/Whisper_NoWords.wav"),preload("res://Assets/Audio/Loop_Diesel.wav")]
enum {OFF,TRIP,FUSES,PANEL,SWITCH,START,WAKE,RUN,HIDE,SAFE,CAUGHT,DEAD}
const Y=-7.2
const ROOMS=[30,28,27,26,25,32,34]
const POINTS=[Vector3(25,Y,-6.8),Vector3(5,Y,-6.8),Vector3(-5,Y,-6.8),Vector3(-15,Y,-7.2),Vector3(-25,Y,-6.8),Vector3(-15,Y,7.63),Vector3(5,Y,7.63)]
const ORDER=[2,3,1]
var s
var p
var beast=Beast.new()
var phase=OFF
var count=0
var timer=0.0
var age=0.0
var step=0
var stop=5
var last_known=Vector3.ZERO
var props=[]
var lights=[]
var strips=[]
var emergency=Node3D.new()
var env
var sounds=[]
var bed
var breath
var grid=AStarGrid2D.new()
var route=PackedVector3Array()
var replan=0.0
var sighted=false
var witnessed=false
var search=0.0
var air=0.0
var hide_at=Vector3.ZERO
var torch_on=false
var scare=0.0
var next=0.0
var strobe=0.0
var beat=0.0
var growl=0.0
var gate=StaticBody3D.new()
var opened=false
var handles=[]
var dark=false
var look_time=0.0
var haunting=false
var lunge=0.0
var haunt_time=0.0
var chosen=1
var dropped=Node3D.new()
var fall=1.0

func install(session):
    s=session
    p=s.player
    add_child(beast)
    add_child(dropped)
    box(dropped,Vector3.ZERO,Vector3(.34,.035,.038),"8c958c")
    box(dropped,Vector3(.14,0,0),Vector3(.06,.069,.17),"767d73")
    add_child(emergency)
    env=s.location.floors[0].get_parent().get_child(0).environment.duplicate()
    s.location.floors[0].get_parent().get_child(0).environment=env
    for floor_node in s.location.floors:
        for lamp in floor_node.find_children("*","Light3D",true,false):
            lights.append(lamp)
        strips.append_array(floor_node.find_children("StripLight_*","Node3D",true,false))
        var base=floor_node.global_position.y
        for x in [-26,-15,-5,5,15,25,33]:
            var lamp=OmniLight3D.new()
            emergency.add_child(lamp)
            lamp.position=Vector3(x,base+2.35,0)
            lamp.light_color=Color("ff2115")
            lamp.light_energy=1.24
            lamp.omni_range=5.8
            lamp.omni_attenuation=1.65
    for i in 4:
        var channel=AudioStreamPlayer3D.new()
        add_child(channel)
        channel.unit_size=3.0
        channel.max_distance=38
        sounds.append(channel)
    bed=s.sound(-11)
    breath=s.sound(-8)
    for i in POINTS.size():
        setup_prop(i)
    add_child(gate)
    gate.position=Vector3(-25,Y,-2)
    box(gate,Vector3(0,1.17,0),Vector3(1.86,2.34,.12),"314442")
    for j in 10:box(gate,Vector3(0,.14+.23*j,.074),Vector3(1.84,.032,.03),"142121")
    box(gate,Vector3(0,1.46,.094),Vector3(.58,.064,.03),"ff662d",true)
    solid(gate,Vector3(0,1.18,0),Vector3(1.86,2.36,.14))
    reset()

func solid(node,center,extent):
    var shape=CollisionShape3D.new()
    shape.shape=BoxShape3D.new()
    shape.shape.size=extent
    shape.position=center
    node.add_child(shape)

func box(parent,pos,size,hex,glow=false):
    var n=MeshInstance3D.new()
    n.mesh=BoxMesh.new()
    n.mesh.size=size
    n.material_override=StandardMaterial3D.new()
    n.material_override.albedo_color=Color(hex)
    if glow:
        n.material_override.emission_enabled=true
        n.material_override.emission=Color(hex)
    parent.add_child(n)
    n.position=pos
    return n

func setup_prop(i):
    var n=StaticBody3D.new()
    add_child(n)
    props.append(n)
    n.position=POINTS[i]
    if i>=5:
        var locker=Locker.instantiate()
        n.add_child(locker)
        locker.rotation.y=PI
        locker.scale=Vector3(1.65,1.15,1.35)
        box(n,Vector3(0,2.02,-.433),Vector3(.56,.038,.03),"58ffc3",true)
        return
    var tint="ffa245" if i<3 else "ff5028"
    box(n,Vector3(0,.44,0),Vector3(.48,.88,.48),"233333")
    box(n,Vector3(0,.9,0),Vector3(.59,.065,.58),"817463")
    for j in 4:box(n,Vector3(0,.12+j*.078,.25),Vector3(.3,.036,.027),"070f14")
    solid(n,Vector3(0,.47,0),Vector3(.56,.94,.56))
    if i<3:
        var fuse=Node3D.new()
        n.add_child(fuse)
        fuse.name="Fuse"
        box(fuse,Vector3(0,1.015,0),Vector3(.241,.096,.096),tint,true)
        for side in [-1,1]:
            box(fuse,Vector3(side*.131,1.015,0),Vector3(.057,.134,.134),"bc9a58")
    else:
        box(n,Vector3(0,1.19,-.09),Vector3(.72,.56,.27),"465354")
        box(n,Vector3(0,1.19,.058),Vector3(.65,.48,.034),"111a1f")
        for j in 3:
            var x=(j-1)*.19
            box(n,Vector3(x,1.34,.084),Vector3(.108,.043,.018),tint,true)
            var lever=box(n,Vector3(x,1.15,.127),Vector3(.101,.078,.147),"ad3b1b")
            lever.rotation.x=.65
            if i==3:handles.append(lever)
    var l=OmniLight3D.new()
    n.add_child(l)
    l.position=Vector3(0,1.46,.33)
    l.light_color=Color(tint)
    l.light_energy=.78
    l.omni_range=1.3

func play(id,at,slot=0,volume=-4.0):
    var a=sounds[slot]
    a.global_position=at
    a.stream=SFX[id]
    a.volume_db=volume
    a.pitch_scale=randf_range(.85,1.01)
    a.play()

func power(on:bool):
    dark=not on
    for l in lights:l.visible=on
    for strip in strips:strip.visible=on
    emergency.visible=not on
    env.ambient_light_energy=.29 if on else .043
    env.fog_light_energy=.51 if on else .091
    env.background_color=Color("0c1317") if on else Color("010203")
    if s.level_track:s.level_track.volume_db=-12 if on else -38

func reset():
    phase=OFF
    count=0
    age=0
    chosen=randi_range(1,2)
    haunting=false
    lunge=0
    dropped.hide()
    fall=1
    step=0
    stop=5
    opened=false
    gate.show()
    gate.get_child(-1).disabled=false
    beast.hide()
    emergency.hide()
    for i in 3:props[i].get_node("Fuse").show()
    for h in handles:h.rotation.x=.65
    for a in sounds:a.stop()
    bed.stop()
    breath.stop()
    power(true)
    p.torch.light_energy=4.6
    p.stamina=1.0
    p.eye.fov=69
    p.limited=false
    p.eye.rotation=Vector3(p.eye.rotation.x,0,0)

func active():
    return phase!=OFF

func locked():
    return phase in [TRIP,SWITCH,WAKE,HIDE,SAFE,CAUGHT,DEAD]

func index():
    if phase<=FUSES:return mini(count,2)
    if phase<=SWITCH:return 3
    if phase<=WAKE:return 4
    return stop

func target():
    return ROOMS[index()]

func goal():
    if phase==START and not opened:return Vector3(-25,Y+1.4,-1.84)
    return POINTS[index()]+Vector3.UP*(1.55 if index()>=5 else 1.18)

func near():
    if locked():return false
    if phase==RUN:
        for i in [5,6]:
            if p.position.distance_to(POINTS[i])<1.83:
                stop=i
                return true
        return false
    if phase==START and not opened:return p.position.distance_to(gate.position)<2.35
    return s.room_number()==target() and p.eye.global_position.distance_to(goal())<1.99

func objective():
    match phase:
        TRIP,FUSES:return "Б03   •   Предохранители  %d / 3    —    комната %02d"%[count,target()]
        PANEL,SWITCH:return "Щиток 26   •   Вставьте предохранители"
        START:return "Откройте генераторную 25" if not opened else "Запустите генератор в комнате 25"
        WAKE,RUN:return "БЕГИ   •   Спрячьтесь в шкафу 32 или 34"
        HIDE:return "Тише. Он рядом."
        SAFE:return "Можно выходить"
    return ""

func verb():
    match phase:
        FUSES:return "Забрать предохранитель"
        PANEL:return "Вставить предохранители"
        START:return "Пуск генератора" if opened else "Поднять дверь"
        RUN:return "Спрятаться в шкафу"
    return ""

func change(value):
    phase=value
    timer=0
    s.message_time=0
    s.help_time=0
    s.goal_light.hide()
    if value!=HIDE:breath.stop()
    p.active=not locked()
    if not p.active:p.velocity=Vector3.ZERO
    p.limited=phase==RUN
    p.eye.rotation.z=0
    print("DTYE night ",phase)

func trip():
    change(TRIP)
    play(3,p.eye.global_position,1)
    p.torch.hide()
    age=0
    scare=0
    next=5
    strobe=0
    p.rotation.y=PI
    p.eye.rotation.x=0
    reveal(Vector3(5,-3.6,-.15))

func reveal(where):
    beast.position=where
    face(p.position)
    beast.show()
    play(0,where+Vector3.UP*1.65)

func face(where):
    var d=where-beast.position
    if absf(d.x)+absf(d.z)>.001:beast.rotation.y=atan2(d.x,d.z)

func set_switch(k):
    if k!=ORDER[step]:
        step=0
        play(3,goal())
        for h in handles:h.rotation.x=.65
        s.display.flash=.42
        return
    handles[k-1].rotation.x=-.69
    play(4,goal())
    step+=1
    if step==3:
        change(START)
        s.note("Питание щита есть. Запустите дизель в 25-й.",3)

func interact():
    if phase==SAFE:
        p.position=hide_at
        p.eye.position=Vector3(0,1.615,0)
        p.eye.rotation.x=0
        p.torch.visible=torch_on
        beast.hide()
        change(OFF)
        s.goal_light.position=s.goal()+Vector3.UP*.25
        s.goal_light.show()
        s.help_time=7
        s.note("Он ушёл. Найдите кресло в комнате 36.")
        play(6,p.position)
        return
    if phase==DEAD:
        p.position=Vector3(-25,Y+.05,-4.45)
        p.eye.position=Vector3(0,1.615,0)
        p.eye.rotation.x=-.1
        p.rotation.y=0
        p.torch.show()
        beast.hide()
        power(false)
        change(START)
        s.display.fade=1
        s.note("Контрольная точка   •   генераторная",1.6)
        return
    if locked():return
    if not near():
        s.note(objective(),1.7)
        return
    match phase:
        FUSES:
            props[count].get_node("Fuse").hide()
            count+=1
            play(4,p.eye.global_position,1)
            scare=0
            next=4.5
            if count==chosen or count==3:
                haunting=true
                haunt_time=0
                lunge=0
                reveal(Vector3(POINTS[count-1].x,Y,-1.62))
                play(7,p.eye.global_position+p.basis.z*.75,3)
            else:
                dropped.position=Vector3(POINTS[count-1].x+.49,Y+2.55,-6.29)
                dropped.show()
                fall=0
            strobe=.47
            if count==3:change(PANEL)
            s.note("Предохранитель   %d / 3"%count,1.15)
        PANEL:
            haunting=false
            play(3,goal())
            beast.hide()
            change(SWITCH)
        START:
            if not opened:
                opened=true
                play(6,gate.position)
                gate.get_child(-1).disabled=true
                gate.hide()
                s.note("После запуска ищите шкаф в 32-й. На бегу держите Shift.",3.5)
            else:
                change(WAKE)
                bake()
                play(3,goal(),1)
                p.torch.hide()
                p.rotation.y=0
                p.eye.rotation.x=0
                p.stamina=1
                beast.hide()
                beast.crawl=0
                stop=5
                p.torch.light_energy=4.6
                look_time=0
                sighted=false
                bed.stream=SFX[8]
                bed.play()
        RUN:
            witnessed=can_see() and beast.position.distance_to(p.position)<11
            hide_at=p.position
            torch_on=p.torch.visible
            p.torch.hide()
            change(HIDE)
            p.position=POINTS[stop]-Vector3(0,0,.53)
            p.eye.position=Vector3(0,1.51,0)
            p.rotation.y=0
            p.eye.rotation.x=0
            search=0
            air=0
            replan=0
            play(6,p.eye.global_position,1)
            s.display.fade=.84

func cell(pos):
    return Vector2i(roundi(pos.x*4),roundi(pos.z*4))

func bake():
    if grid.region.size!=Vector2i.ZERO:return
    grid.region=Rect2i(-118,-39,237,79)
    grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    grid.update()
    # Rasterise the actual third-floor box colliders, including rotated furniture.
    for shape in s.location.find_children("*","CollisionShape3D",true,false):
        if shape.disabled or not shape.shape is BoxShape3D or shape.get_parent() is Area3D:continue
        var half=shape.shape.size*.5
        var tf=shape.global_transform
        var b=tf*AABB(-half,half*2)
        if b.end.y<Y+.13 or b.position.y>Y+1.81:continue
        var inv=tf.affine_inverse()
        var pad=Vector3(.23,0,.23)/tf.basis.get_scale().abs()
        for x in range(maxi(-118,floori(b.position.x*4)-1),mini(119,ceili(b.end.x*4)+2)):
            for z in range(maxi(-39,floori(b.position.z*4)-1),mini(40,ceili(b.end.z*4)+2)):
                var d=(inv*Vector3(x*.25,b.get_center().y,z*.25)).abs()
                if d.x<=half.x+pad.x and d.z<=half.z+pad.z:grid.set_point_solid(Vector2i(x,z))

func nearest(pos):
    var pt=cell(pos)
    for radius in 6:
        for x in range(-radius,radius+1):
            for z in range(-radius,radius+1):
                var candidate=pt+Vector2i(x,z)
                if grid.is_in_boundsv(candidate) and not grid.is_point_solid(candidate):return candidate
    return Vector2i(-100,0)

func can_see():
    var eye=beast.position+Vector3.UP*1.39
    var ray=PhysicsRayQueryParameters3D.create(eye,p.eye.global_position,0xffffffff,[p.get_rid()])
    return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func hunt(dt):
    var hiding=phase==HIDE
    var distance=beast.position.distance_to(p.position)
    var sees=not hiding and can_see()
    sighted=sees
    if hiding:last_known=POINTS[stop]-Vector3(0,0,2.15) if search<4.4 else Vector3(POINTS[stop].x,Y,0)
    elif sees or (p.velocity.length()>1.8 and distance<15):
        last_known=p.position
        look_time=0
    else:
        look_time+=dt
        if look_time>2.2:
            last_known=Vector3(clampf(snappedf(p.position.x-5,10)+5,-25,25),Y,0)
    if not hiding and ((distance<1.77 and sees) or p.position.x>29.6):
        caught()
        return
    var running=not hiding and distance>2.5
    var speed=3.79 if running else 3.04
    if not hiding and timer<2.21:speed=.47
    if hiding and distance<2.1 and search<4.4:speed=1.05
    replan-=dt
    if replan<=0:
        replan=.21
        route.clear()
        var path=grid.get_id_path(nearest(beast.position),nearest(last_known),true)
        for i in range(1,path.size()):
            route.append(Vector3(path[i].x*.25,Y,path[i].y*.25))
    var budget=dt*speed
    var moving=route.size()>0
    while budget>0 and route.size():
        var dest=route[0]
        face(dest)
        var cost=beast.position.distance_to(dest)
        beast.position=beast.position.move_toward(dest,budget)
        budget-=cost
        if budget>=0:route.remove_at(0)
    if not moving or distance<2.1:face(p.position)
    beast.pose(dt,speed if moving else 0,running,false)
    beat-=dt
    growl-=dt
    if growl<=0:
        play(0,beast.position+Vector3.UP,0)
        growl=2.61
    sounds[0].position=beast.position+Vector3.UP
    if beat<=0:
        play(2,p.eye.global_position,2,-9)
        beat=.59 if distance<6 else .83
        if moving:play(3,beast.position,3,-13)
    if hiding:
        if Input.is_physical_key_pressed(KEY_SPACE):breath.stop()
        elif not breath.playing:
            breath.stream=SFX[5]
            breath.play()
        if search>0 or distance<2.55 or timer>11:
            search+=dt
            if search<=dt:play(6,p.position,1,-7)
            if search>1.3 and search<4.4:
                if not Input.is_physical_key_pressed(KEY_SPACE):air+=dt
                if air>.76 or witnessed:
                    caught()
                    return
            if search>=4.4:
                if search<4.4+dt:play(7,p.position,1)
                last_known=Vector3(POINTS[stop].x,Y,0)
                face(last_known)
            if search>6.4:
                beast.hide()
                sounds[0].stop()
                change(SAFE)

func caught():
    change(CAUGHT)
    p.torch.hide()
    p.eye.position=Vector3(0,1.61,0)
    p.eye.rotation.x=0
    beast.show()
    s.display.fade=0
    beast.crawl=0
    beast.scale=Vector3.ONE
    play(1,p.eye.global_position,1,-2)
    s.display.flash=.61

func tick(dt):
    if phase==OFF:return
    age+=dt
    timer+=dt
    match phase:
        TRIP:
            if timer<1.16:
                for l in lights:l.visible=sin(timer*17+l.global_position.x*.28)>.35
                beast.visible=timer>.46
                beast.pose(dt,0,false,false)
            elif timer<2.38:
                if not dark:
                    power(false)
                    emergency.hide()
                    beast.hide()
                    play(3,p.position,1)
            else:
                emergency.show()
                p.torch.show()
                change(FUSES)
                s.note("Свет погас. Найдите три предохранителя на Б03.   [M] Карта",4.2)
        FUSES,PANEL,START:
            if fall<1:
                fall+=dt
                dropped.rotate_z(dt*12)
                dropped.position.y=maxf(Y+.054,Y+2.55-6.1*fall*fall)
                if dropped.position.y<=Y+.055:
                    dropped.rotation.z=0
                    play(4,dropped.position,3)
                    fall=1
            if haunting:
                haunt_time+=dt
                var dist=beast.position.distance_to(p.position)
                face(p.position)
                if lunge==0 and (not p.eye.is_position_behind(beast.position+Vector3.UP*1.6) or dist<2.6):
                    lunge=.001
                    play(0,beast.position+Vector3.UP)
                if lunge>0:
                    lunge+=dt
                    if lunge>.49:
                        beast.position=beast.position.move_toward(Vector3(p.position.x,Y,p.position.z),dt*6.2)
                beast.pose(dt,4.0 if lunge>.5 else 0,false,false)
                if dist<1.38 or lunge>1.3 or haunt_time>10:
                    beast.hide()
                    haunting=false
                    strobe=.42
                    s.display.flash=.29
                    play(3,beast.position,1,-7)
                return
            next-=dt
            scare-=dt
            strobe-=dt
            if next<=0:
                next=randf_range(6,11)
                var spot=p.position+p.basis.z*1.7+Vector3.UP
                play([4,6,7,0].pick_random(),spot)
                strobe=randf_range(.24,.58)
                if absf(p.position.z)<1.84 and p.position.x<29:
                    var sign_x=-1 if p.position.x>20 else (1 if p.position.x< -20 else [-1,1].pick_random())
                    reveal(Vector3(p.position.x+sign_x*7,-s.floor_index()*3.6,0))
                    scare=1.67
            if scare>0:
                beast.pose(dt,1.0,false,false)
                beast.position=beast.position.move_toward(Vector3(p.position.x,beast.position.y,0),dt*2.35)
            else:beast.hide()
            p.torch.light_energy=.1 if strobe>0 and sin(age*41)<0 else 4.6
        WAKE:
            if timer>=.54 and dark:
                power(true)
                reveal(Vector3(-25,Y,-9.0))
                s.display.flash=.47
            if timer>.54:
                beast.pose(dt,0,false,false)
                p.eye.look_at(beast.skull.global_position)
                p.eye.fov=lerpf(69.0,45.0,smoothstep(.72,2.52,timer))
            if timer>=2.74:
                change(RUN)
                p.eye.fov=69
                p.rotation.y=PI
                p.eye.rotation=Vector3(0,0,0)
                last_known=p.position
                replan=0
                beat=0
                growl=1
                play(1,beast.position+Vector3.UP,0,-3)
        RUN,HIDE:
            if phase==RUN and p.position.x>0:stop=6
            elif phase==RUN:stop=5
            hunt(dt)
        CAUGHT:
            beast.position=p.eye.global_position-p.basis.z*(1.72-minf(.78,timer*2.4))-Vector3.UP*2.03
            face(p.position)
            beast.pose(dt,0,false,true)
            p.eye.rotation.z=sin(timer*48)*.06
            if timer>1.24:
                change(DEAD)
                beast.hide()
                bed.stop()
