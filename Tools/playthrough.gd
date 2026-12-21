extends SceneTree
# Run with godot --headless --fixed-fps 60 -s Tools/playthrough.gd.
# Drive the actual capsule with simulated key events, including all four stair turns.
var session
var player

func _initialize():
    call_deferred("test_session")

func key(code, pressed):
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.keycode = code
    event.pressed = pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func press(code):
    key(code, true)
    key(code, false)
    await physics_frame

func walk(x, z):
    var target := Vector2(x, z)
    key(KEY_W, true)
    var limit := roundi(Vector2(player.position.x, player.position.z).distance_to(target) * 21) + 50
    for i in limit:
        var diff := target - Vector2(player.position.x, player.position.z)
        if diff.length() < 0.11:
            break
        player.rotation.y = atan2(-diff.x, -diff.y)
        await physics_frame
    key(KEY_W, false)
    for i in 10:
        await physics_frame
    if Vector2(player.position.x, player.position.z).distance_to(target) > 0.25:
        push_error("Could not reach %s from %s" % [target, player.position])
        quit(1)
        await tree_changed

func clue(index):
    await press(KEY_E)
    if session.stage != index or session.mode != (session.UI.END if index == 3 else session.UI.RECORD):
        push_error("Failed interaction %d at %s" % [index, player.position])
        quit(1)
        await tree_changed
    await press(KEY_ENTER)

func stairs(direction):
    await walk(29, direction)
    await walk(34, direction)
    await walk(34, -direction)
    await walk(29, -direction)
    await walk(29, 0)

func test_session():
    session = load("res://Game/Session.tscn").instantiate()
    root.add_child(session)
    await session.begin()
    player = session.player
    for i in 15:
        await physics_frame
    await walk(-25, -3)
    await walk(-25, 4.8)
    await walk(-23.45, 4.8)
    await clue(0)
    await walk(-25, 4.8)
    await walk(-25, 0)
    await walk(29, 0)
    await stairs(1)
    await walk(5, 0)
    await walk(5, -4.8)
    await walk(3.2, -4.8)
    await clue(1)
    await walk(5, -4.8)
    await walk(5, 0)
    await walk(29, 0)
    await stairs(1)
    await walk(25, 0)
    await walk(25, 5.4)
    await clue(2)
    await walk(25, 0)
    await walk(29, 0)
    await stairs(-1)
    await stairs(-1)
    await walk(25, 0)
    await walk(25, 8.4)
    await clue(3)
    if session.mode != session.UI.MENU:
        quit(1)
        return
    print("DTYE completed 4 interactions, back at menu")
    session.queue_free()
    await process_frame
    # Fixed-FPS tests run faster than the mixer thread. Wait for audio cleanup.
    OS.delay_msec(300)
    await create_timer(0.25).timeout
    quit()
