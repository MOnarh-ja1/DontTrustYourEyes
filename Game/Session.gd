extends Node

const UI = preload("res://Game/Display.gd")
const Walker = preload("res://Game/Walker.gd")
const Space = preload("res://Game/Space.gd")
const DOUBLE = preload("res://Assets/Characters/Double.glb")
const Night = preload("res://Game/Night.gd")
const STEPS = [
    preload("res://Assets/Audio/Step_Tile_1.wav"),preload("res://Assets/Audio/Step_Tile_2.wav"),
    preload("res://Assets/Audio/Step_Cast_1.wav"),preload("res://Assets/Audio/Step_Cast_3.wav"),
    preload("res://Assets/Audio/Step_Steel_1.wav"),preload("res://Assets/Audio/Step_Steel_3.wav")]
const SOUNDS = [
    preload("res://Assets/Audio/RadioSquelch.wav"),preload("res://Assets/Audio/Whisper_NoWords.wav"),
    preload("res://Assets/Audio/BehindWall.wav"),preload("res://Assets/Audio/Door_Creak_1.wav"),
    preload("res://Assets/Audio/Loop_Vents.wav"),preload("res://Assets/Audio/Loop_Sublevel.wav")]
const GOALS = [Vector3(-21.894,0.812,4.445),Vector3(1.682,-2.36,-4.837),
    Vector3(25,-5.88,6.833),Vector3(25,1.26,9.79)]
var mode:int = UI.MENU
var display := UI.new()
var player: Walker
var location: Space
var stage := 0
var map_level := 0
var help_time := 0.0
var message_time := 0.0
var message := ""
var muted := false
var use_shadows := not OS.has_feature("web")
var level_track: AudioStreamPlayer
var drone: AudioStreamPlayer
var foot: AudioStreamPlayer
var channel: AudioStreamPlayer
var sound_step := 0
var goal_light: OmniLight3D
var double_actor: Node3D
var night: Night
var last_room := -1
var last_map := -1
var mouse_held := false

func _ready():
    var ui_layer := CanvasLayer.new()
    add_child(ui_layer)
    display.s = self
    ui_layer.add_child(display)
    level_track = sound(-12)
    drone = sound(-9)
    foot = sound(-10)
    channel = sound(-6)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    print("DTYE menu ready")

func sound(db: float) -> AudioStreamPlayer:
    var node := AudioStreamPlayer.new()
    add_child(node)
    node.volume_db = db
    return node

func play_clip(index: int):
    channel.stream=SOUNDS[index]
    channel.play()

func begin():
    if mode!=UI.MENU: return
    mode=UI.LOADING
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if not level_track.playing:
        level_track.stream=SOUNDS[4]
        level_track.play()
        drone.stream=SOUNDS[5]
        drone.play()
    await get_tree().process_frame
    await get_tree().process_frame
    if not location:
        var packed:PackedScene=load("res://Maps/Complex.tscn")
        location=Space.new()
        add_child(location)
        location.shadows=use_shadows
        location.install(packed.instantiate())
        player=Walker.new()
        add_child(player)
        player.step.connect(footstep)
        goal_light = OmniLight3D.new()
        location.add_child(goal_light)
        goal_light.light_color=Color("ffb358")
        goal_light.omni_range=1.68
        goal_light.light_energy=0.73
        double_actor=DOUBLE.instantiate()
        location.add_child(double_actor)
        double_actor.position=Vector3(-2.01,-3.6,-6.32)
        double_actor.rotation.y=1.4
        double_actor.find_children("*","AnimationPlayer",true,false)[0].play("Watch")
        night=Night.new()
        location.add_child(night)
        night.install(self)
    else:
        player.reset()
        location.visible=true
    stage=0
    night.reset()
    goal_light.show()
    double_actor.hide()
    last_room=-1
    last_map=-1
    message_time=0
    display.fade=1
    help_time=9
    goal_light.position=goal()+Vector3.UP*0.25
    location.update_view(player.position,0,true)
    mode=UI.PLAY
    player.active=true
    print("DTYE floor 1 ready")

func footstep(steel: bool):
    sound_step=1-sound_step
    var i:=4 if steel else (0 if floor_index()==0 and player.position.z < -2 else 2)
    foot.stream=STEPS[i+sound_step]
    foot.pitch_scale=randf_range(0.94,1.08)
    foot.play()

func target() -> int:
    return night.target() if night.active() else UI.TARGET[stage]

func goal() -> Vector3:
    if night.active():return night.goal()
    return GOALS[stage]

func floor_index() -> int:
    if not player:return 0
    return clampi(roundi(-player.position.y/3.6),0,2)

func room_number() -> int:
    var p:=player.position
    if absf(p.x)>30 or absf(p.z)<=2 or p.z < -10:
        return 0
    return floor_index()*12+int((p.x+30)/10)+(1 if p.z<0 else 7)

func near_goal() -> bool:
    if night.active():return night.near()
    return room_number()==UI.TARGET[stage] and player.eye.global_position.distance_to(goal())<2.1

func goal_visible() -> bool:
    if night.active():
        return not night.locked() and floor_index()==2 and not player.eye.is_position_behind(goal())
    return room_number()==UI.TARGET[stage] and not player.eye.is_position_behind(goal())

func note(t: String, duration:float=3.0):
    message=t
    message_time=duration

func state(new_mode: int):
    mode=new_mode
    mouse_held=false
    if player:
        player.active=mode==UI.PLAY and not night.locked()
        player.velocity=Vector3.ZERO
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode==UI.PLAY else Input.MOUSE_MODE_VISIBLE
    if mode==UI.MENU and location:
        night.reset()
        location.hide()
        player.torch.hide()
        channel.stop()
        drone.stop()
        level_track.stop()

func interact():
    if night.active():
        night.interact()
        return
    if not near_goal():
        note("Подойдите к метке" if room_number()==UI.TARGET[stage] else "Цель — комната %02d. Нажмите M, чтобы открыть карту."%UI.TARGET[stage])
        return
    play_clip(stage)
    state(UI.RECORD if stage<3 else UI.END)
    print("DTYE clue ",stage+1)

func close_record():
    if mode==UI.END:
        state(UI.MENU)
        return
    stage+=1
    goal_light.position=goal()+Vector3.UP*.25
    help_time=6.5
    display.flash=.4
    message_time=0
    state(UI.PLAY)
    if stage==2:night.trip()

func open_map():
    map_level=floor_index()
    state(UI.MAP)

func toggle_mute():
    muted=not muted
    AudioServer.set_bus_mute(0,muted)
    if mode==UI.PLAY: note("Звук выключен" if muted else "Звук включён",1.3)

func click(p:Vector2):
    if mode==UI.PLAY:
        mouse_held=true
        if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
            Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    elif mode==UI.MAP:
        if p.y>136 and p.y<181 and p.x>80 and p.x<1195:
            map_level=clampi(int((p.x-80)/375),0,2)
        elif p.y<126:
            state(UI.PLAY)
    elif mode in [UI.END,UI.RECORD]:close_record()
    elif mode in [UI.MENU,UI.PAUSE,UI.GUIDE]:
        if UI.MUTE.has_point(p):toggle_mute()
        elif UI.ACTION.has_point(p):
            match mode:
                UI.MENU: begin()
                UI.PAUSE: state(UI.PLAY)
                UI.GUIDE: state(UI.MENU)
        elif UI.HELP.has_point(p):
            if mode==UI.MENU: state(UI.GUIDE)
            elif mode==UI.PAUSE: state(UI.MENU)
        elif UI.EXTRA.has_point(p) and mode==UI.MENU and not OS.has_feature("web"):
            get_tree().quit()

func _input(e):
    if e is InputEventMouseMotion:
        display.cursor=e.position
        if mode==UI.PLAY and player.active and (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or mouse_held):
            player.look(e.screen_relative)
    elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
        if e.pressed:click(e.position)
        else:mouse_held=false
    elif e is InputEventKey and e.pressed and not e.echo:
        var key:int=e.physical_keycode
        if key==0:key=e.keycode
        var enter:bool=key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
        if key==KEY_N:toggle_mute()
        if key==KEY_F11:
            var full:=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
            DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
        if key==KEY_G:
            use_shadows=not use_shadows
            if location:
                location.shadows=use_shadows
                location.update_view(player.position,floor_index(),true)
                note("Тени включены" if use_shadows else "Тени выключены",1.5)
        if player and key in [KEY_EQUAL, KEY_MINUS,KEY_KP_ADD,KEY_KP_SUBTRACT]:
            var up:bool=key==KEY_EQUAL or key==KEY_KP_ADD
            player.sensitivity=clampf(player.sensitivity*(1.15 if up else 1.0/1.15),0.0004,0.009)
            note("Чувствительность  %d%%"%roundi(100*player.sensitivity/0.00225),1.6)
        match mode:
            UI.MENU:
                if enter: begin()
            UI.GUIDE:
                if enter or key==KEY_ESCAPE:state(UI.MENU)
            UI.PAUSE:
                if enter or key in [KEY_ESCAPE,KEY_P]:state(UI.PLAY)
            UI.MAP:
                if key>=KEY_1 and key<=KEY_3: map_level=key-KEY_1
                elif key in [KEY_M,KEY_ESCAPE,KEY_TAB] or enter: state(UI.PLAY)
            UI.RECORD,UI.END:
                if key in [KEY_E,KEY_ESCAPE] or enter:close_record()
            UI.PLAY:
                if night.locked() and key not in [KEY_ESCAPE,KEY_P]:
                    if night.phase==Night.SWITCH and key in [KEY_1,KEY_2,KEY_3]:
                        night.set_switch(key-KEY_1+1)
                    elif key==KEY_E or enter:night.interact()
                    return
                match key:
                    KEY_ESCAPE,KEY_P:state(UI.PAUSE)
                    KEY_F:player.torch.visible=not player.torch.visible
                    KEY_M,KEY_TAB:open_map()
                    KEY_E:interact()
                    KEY_R:
                        if night.active():return
                        player.position=Vector3(-25,-3.6*floor_index()+0.05,0)
                        player.rotation.y=-PI/2
                        player.eye.rotation.x=0
                        player.velocity=Vector3.ZERO
                        display.fade=.74
                        note("Вы в начале коридора",2.4)

func _notification(what):
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode==UI.PLAY:
        state(UI.PAUSE)

func _process(dt):
    if mode!=UI.PLAY:return
    var pos:=player.position
    var level:=floor_index()
    var room:=room_number()
    location.update_view(pos,level)
    player.torch.shadow_enabled=use_shadows
    help_time=maxf(help_time-dt,0)
    message_time=maxf(message_time-dt,0)
    if room!=last_room or level!=last_map:
        last_room=room
        last_map=level
        if room==UI.TARGET[stage]:
            help_time=5
        if room==12 and stage<3:
            note("Замок не отвечает. Нужна запись сеанса.",3)
        double_actor.visible=(level==1 and room in [15,16] and stage==1)
    night.tick(dt)
    if night.active():help_time=0
