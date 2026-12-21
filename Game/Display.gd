extends Control
# UI coordinates use the 1280 × 720 reference viewport in project.godot.
const BOLD = preload("res://Game/DejaVuSansCondensed-Bold.ttf")
const MONO = preload("res://Game/DejaVuSansMono.ttf")
const COVER = preload("res://Game/Corridor.jpg")
const WHITE = Color("f0eee3")
const FAINT = Color("a6b8b8")
const RED = Color("ff674c")
const DARK = Color("081012")
const CYAN = Color("a3e4de")
const TAB = Color(0.026,0.045,0.05,0.944)
const CORNERS = [Vector2(36,34),Vector2(1244,34),Vector2(36,686),Vector2(1244,686)]
const ACTION = Rect2(96,462,306,60)
const HELP = Rect2(96,539,200,40)
const MUTE = Rect2(994,622,206,46)
const EXTRA = Rect2(318,539,164,40)
const PLAY = 2
const MENU = 0
const LOADING = 1
const PAUSE = 3
const RECORD = 4
const MAP = 5
const GUIDE = 6
const END = 7
const AREA = ["МЕДБЛОК","НАБЛЮДЕНИЕ","ИЗОЛЯТОР"]
const ROOM = [
    "Пробуждение","Приёмный покой","Операционная","Палата 06","Палата 07","Душевые",
    "Охрана","Регистратура","Вестибюль","Столовая","Жилой блок","Аварийный выход",
    "Биохимия","Криолаборатория","Опыт 09","Наблюдение","Стимуляция","Рентген",
    "Дежурный","Видеоконтроль","Серверная","Спецархив","Директор","Хранилище",
    "Генераторная","Подстанция","Насосная","Мастерская","Сектор ноль","Карантин",
    "Резервный склад","Теплоузел","Секретный блок","Капсульная","Комната повтора","Последний сеанс"]
const TARGET = [7,16,36,12]
const STORY = [
    ["КАССЕТА  /  ПОСТ ОХРАНЫ","Лента № 09",
     "На экране я вхожу в комплекс. Время — 03:17.\nЧерез минуту на записи появляется второй я.\nОхранник пропускает его без проверки.\n\nНа коробке карандашом выведено «Смотреть из комнаты 16»."],
    ["ПУЛЬТ  /  НАБЛЮДЕНИЕ","За стеклом",
     "В кресле по ту сторону стекла кто-то сидит.\nЯ поднимаю руку. Он поднимает свою чуть раньше.\n\nВ журнале одна строка с моей подписью.\n«Если он повторит движение первым, спустись в 36-ю»."],
    ["КРЕСЛО  /  СЕАНС 09","Последняя запись",
     "Из динамика доносится мой голос.\n«Ты здесь уже девятый раз. Это я прошу тебя выйти.\nЕсли ты останешься, нам обоим придётся начать сначала».\n\nНа пульте гаснет замок. Дверь 12 открыта."],
    ["ВЫХОД  /  Б01","Сеанс завершён",
     "Я выхожу. Дверь за спиной закрывается.\n\nИз палаты 01 снова слышен мой голос.\nОн просит показать ему выход."]]
var s
var mono_big := FontVariation.new()
var heavy := FontVariation.new()
var film := TextureRect.new()
var noise := ShaderMaterial.new()
var time := 0.0
var cursor := Vector2(-1,-1)
var flash := 0.0
var fade := 0.0
var last_mode := -1

func _ready() -> void:
    size = Vector2(1280,720)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    heavy.base_font = BOLD
    heavy.spacing_glyph = -4
    mono_big.base_font = MONO
    mono_big.spacing_glyph = 2
    film.texture = COVER
    film.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    film.size = size
    film.mouse_filter = Control.MOUSE_FILTER_IGNORE
    noise.shader = preload("res://Game/Tape.gdshader")
    film.material = noise
    add_child(film)
    film.show_behind_parent = true

func _process(dt):
    time += dt
    flash = maxf(0,flash-dt*1.6)
    fade = maxf(0,fade-dt*1.36)
    noise.set_shader_parameter("title",float(s.mode in [MENU,LOADING,GUIDE,END]))
    noise.set_shader_parameter("pulse",flash)
    if last_mode!=s.mode:
        last_mode=s.mode
        cursor=Vector2(-1,-1)
    queue_redraw()

func txt(t: String, x: float,y: float,sz: int=17,col: Color=WHITE,face: Font=MONO,align=0):
    if align!=0:
        x -= face.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x * (0.5 if align==1 else 1.0)
    draw_string(face,Vector2(roundf(x),roundf(y)),t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func line(x,y,x2,y2,c=FAINT,w=1.0):
    draw_line(Vector2(x,y),Vector2(x2,y2),c,w,true)

func mark(x,y):
    # Split iris emblem
    var upper=PackedVector2Array()
    var lower=PackedVector2Array()
    for i in 25:
        var dx=i*2-24
        var dy=sin(i*PI/24.0)*12
        upper.append(Vector2(x+dx,y+dy))
        lower.append(Vector2(x+dx,y-dy))
    draw_polyline(upper,WHITE,2,true)
    draw_polyline(lower,WHITE,2,true)
    draw_arc(Vector2(x,y),7,0,TAU,32,WHITE,2,true)
    line(x-12,y+18,x+12,y-18,RED,2.4)

func frame():
    for pt in CORNERS:
        line(pt.x,pt.y,pt.x+(23 if pt.x<600 else -23),pt.y,Color(WHITE,0.48))
        line(pt.x,pt.y,pt.x,pt.y+(23 if pt.y<340 else -23),Color(WHITE,0.48))
    mark(116,78)
    txt("КОНТУР     /     09",157,84,15,WHITE,mono_big)
    draw_circle(Vector2(1027,78),4,Color(RED,0.52+sin(time*4)*0.46))
    txt("REC   Б03   03:17:%02d" % (int(time+9)%60),1200,83,14,WHITE,MONO,2)

func button_main(t:String):
    var lit=ACTION.has_point(cursor)
    draw_rect(ACTION,RED if lit else WHITE)
    txt(t,117,500,21,DARK,BOLD)
    var x:=363+(4 if lit else 0)
    line(x-9,492,x+12,492,DARK,2)
    line(x+4,484,x+12,492,DARK,2)
    line(x+4,500,x+12,492,DARK,2)

func bottom_controls():
    txt("ДЕМО    /    02",96,651,14,FAINT,mono_big)
    txt("ЗВУК   " + ("ВЫКЛ" if s.muted else "ВКЛ") + "   [N]",1199,651,14,RED if MUTE.has_point(cursor) else WHITE,MONO,2)

func menu():
    frame()
    txt("П С И Х О Л О Г И Ч Е С К И Й   Х О Р Р О Р",97,190,14,RED)
    for i in 2:
        var title = "DON'T TRUST" if i==0 else "YOUR EYES"
        var y=288+i*96
        txt(title,94,y+1,101,Color(0.65,0.075,0.04,0.58),heavy)
        txt(title,90,y,101,WHITE,heavy)
    if s.mode==LOADING:
        line(96,468,414,468,Color(WHITE,.28),2)
        line(96,468,96+318*fmod(time,1.0),468,RED,2)
        txt("ЗАГРУЗКА КОМПЛЕКСА…",97,507,16,WHITE,mono_big)
    else:
        button_main("Начать сеанс")
        txt("Управление",97,566,19,RED if HELP.has_point(cursor) else WHITE,BOLD)
        if not OS.has_feature("web"):
            txt("Выход",336,566,19,RED if EXTRA.has_point(cursor) else FAINT,BOLD)
        bottom_controls()

func help_page():
    draw_rect(Rect2(0,0,1280,720),Color(DARK,0.86 if s.mode==GUIDE else .8))
    frame()
    txt("Управление" if s.mode==GUIDE else "Пауза",93,226,73,WHITE,heavy)
    line(96,260,1166,260,Color(FAINT,0.36))
    var settings=[
        ["W A S D","Движение"],["Мышь","Осмотреться"],["Shift  /  C","Бег  /  пригнуться"],["E","Взаимодействие"],
        ["F","Фонарик"],["M  /  Tab","Карта и цель"],["N","Звук"],["Esc  /  P","Пауза"],
        ["+  /  −","Чувствительность"],["G","Тени  ·  "+("вкл" if s.use_shadows else "выкл")],["R","Вернуться к входу"],["F11","Полный экран"]]
    for i in settings.size():
        var x:int = 96+int(i/4)*363
        var y:int = 302+(i%4)*39
        txt(settings[i][0],x,y,16,RED)
        txt(settings[i][1],x+130,y,16,WHITE,BOLD)
    button_main("Назад" if s.mode==GUIDE else "Продолжить")
    if s.mode==PAUSE:
        txt("В главное меню",97,566,19,RED if HELP.has_point(cursor) else WHITE,BOLD)
    txt("Без захвата мыши зажмите левую кнопку и тяните. В шкафу зажмите пробел, чтобы не дышать.",97,607,15,FAINT)
    bottom_controls()

func marker(pos:Vector2):
    var c=Color(1.0,.73,.39,0.83+0.14*sin(time*4))
    var poly=PackedVector2Array([pos+Vector2(-8,0),pos+Vector2(0,-8),pos+Vector2(8,0),pos+Vector2(0,8),pos+Vector2(-8,0)])
    draw_polyline(poly,Color(0,0,0,.7),4,true)
    draw_polyline(poly,c,1.8,true)
    draw_circle(pos,2.4,c)

func objective() -> String:
    if s.night.active():return s.night.objective()
    return ["Заберите кассету в охране","Включите пульт наблюдения","Осмотрите кресло","Подойдите к аварийному выходу"][s.stage]

func hud():
    var room:int=s.room_number()
    var floor_id:int=s.floor_index()
    var place:String=ROOM[room-1] if room>0 else ("Лестница" if s.player.position.x>=30 else ("Тоннель" if s.player.position.z<-10 else "Коридор"))
    draw_rect(Rect2(30,26,304,42),Color(DARK,.66))
    draw_rect(Rect2(30,26,3,42),RED)
    txt("Б0%d" % (floor_id+1),47,53,16,WHITE)
    txt(("%02d   "%room if room>0 else "")+place,101,53,17,WHITE,BOLD)
    draw_rect(Rect2(980,26,267,42),Color(DARK,.66))
    txt("ЦЕЛЬ   %02d    /    M   КАРТА" % s.target(),1114,53,14,WHITE,MONO,1)
    if s.help_time>0:
        draw_rect(Rect2(205,641,870,47),Color(DARK,.84))
        txt("WASD   идти     Shift   бег     E   действие     F   фонарик     M   карта     Esc   пауза",640,670,15,WHITE,MONO,1)
    if s.help_time>2.0:
        var hint:String = objective()
        if room==1 and s.stage==0:
            hint="Охрана — напротив палаты. Развернитесь и возьмите кассету."
        txt(hint,641,109,20,DARK,BOLD,1)
        txt(hint,640,108,20,WHITE,BOLD,1)
    if s.near_goal():
        draw_rect(Rect2(418,560,444,47),Color(DARK,.9))
        var verb=s.night.verb() if s.night.active() else ["Взять кассету","Включить пульт","Осмотреть кресло","Открыть дверь"][s.stage]
        txt("[ E ]   "+verb,640,590,19,WHITE,BOLD,1)
    elif s.goal_visible():
        var pos:Vector2=s.player.eye.unproject_position(s.goal())
        if Rect2(20,25,1240,670).has_point(pos):
            marker(pos)
    if s.message_time>0:
        var width=MONO.get_string_size(s.message,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+46
        draw_rect(Rect2(640-width/2,485,width,45),Color(DARK,.84))
        txt(s.message,640,514,16,WHITE,MONO,1)
    draw_circle(Vector2(640,360),3,Color(0,0,0,.6))
    draw_circle(Vector2(640,360),1.8,WHITE)
    if s.night.active():night_hud(s.night)

func show_map():
    draw_rect(Rect2(0,0,1280,720),TAB)
    var level:int=s.map_level
    txt("План комплекса",78,102,42,WHITE,BOLD)
    txt("[ M ]   Закрыть",1198,94,17,FAINT,MONO,2)
    for i in 3:
        var tab:=Rect2(80+375*i,136,365,45)
        draw_rect(tab,Color("d9e3dc") if i==level else Color("203034"))
        txt("%d    Б0%d   /   "%[i+1,i+1]+AREA[i],tab.position.x+20,165,16,DARK if i==level else WHITE)
    for i in 12:
        var idx:=level*12+i
        var goal_room:bool=s.target()==idx+1 or (s.night.phase==s.Night.RUN and idx+1 in [32,34])
        var box:=Rect2(145+(i%6)*165,233 if i<6 else 430,160,119)
        var x:=box.position.x
        var y:=box.position.y
        draw_rect(box,Color("773527") if goal_room else Color("1d2b2f"))
        draw_rect(box,RED if goal_room else Color("496165"),false,1)
        txt("%02d"%(idx+1),x+12,y+32,22,WHITE,BOLD)
        txt(ROOM[idx],x+11,y+74,13,WHITE,BOLD)
        if goal_room:marker(Vector2(x+133,y+24))
        draw_rect(Rect2(x+64,y+(115 if i<6 else -1),32,6),Color("99afac"))
    draw_rect(Rect2(145,359,986,64),Color("26383b"))
    draw_rect(Rect2(1137,359,74,64),Color("354c50"))
    txt("СТУПЕНИ",1174,396,12,WHITE,MONO,1)
    txt("ЛИФТ",104,396,13,FAINT,MONO,1)
    var sx:=Vector2(1,1) if level==0 else Vector2(0,1)
    var gal_start:float=225.0+165.0*sx.x
    var gal_end:float=225.0+165.0*(3 if level==2 else 4)
    line(gal_start,234,gal_start,209,FAINT,2)
    line(gal_start,209,gal_end,209,FAINT,2)
    line(gal_end,209,gal_end,234,FAINT,2)
    if level==s.floor_index():
        var p:Vector3=s.player.position
        var point=Vector2(640+p.x*16.5,391+p.z*15.65)
        var forward=Vector2(-sin(s.player.rotation.y),-cos(s.player.rotation.y))
        draw_circle(point,13,Color(DARK,0.78))
        draw_circle(point,7,CYAN)
        line(point.x,point.y,point.x+forward.x*20,point.y+forward.y*20,CYAN,3)
    marker(Vector2(91,606))
    txt("Б0%d   •   %02d   /   "%[int((s.target()-1)/12)+1,s.target()]+objective(),115,613,21,WHITE,BOLD)
    txt("Ваш этаж   Б0%d    ·    1 / 2 / 3   сменить план    ·    Лестница справа, за комнатами 06, 18 и 30."%(s.floor_index()+1),80,661,15,FAINT)

func record():
    var story=STORY[s.stage]
    draw_rect(Rect2(0,0,1280,720),Color(DARK,.78))
    var card=Rect2(230,110,820,500)
    draw_rect(card,Color("121c1e"))
    draw_rect(Rect2(230,110,5,500),RED)
    txt(story[0],285,174,16,RED,mono_big)
    txt("%02d   /   04"%(s.stage+1),990,174,15,FAINT,MONO,2)
    txt(story[1],283,247,43,WHITE,BOLD)
    line(285,276,985,276,Color(FAINT,.28))
    var lines=story[2].split("\n")
    for j in lines.size(): txt(lines[j],285,322+j*36,19,WHITE,MONO)
    txt("ENTER   /   "+("В главное меню" if s.stage==3 else "Продолжить"),986,557,17,CYAN,MONO,2)

func _draw():
    match s.mode:
        MENU,LOADING: menu()
        PAUSE,GUIDE: help_page()
        PLAY: hud()
        RECORD,END: record()
        MAP: show_map()
    if fade>0:
        draw_rect(Rect2(0,0,1280,720),Color(0,0,0,fade))

func banner(t:String,y:float,col=WHITE,sz=20):
    var w=BOLD.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x+54
    draw_rect(Rect2(640-w*.5,y-30,w,46),Color(.018,.021,.023,.88))
    txt(t,640,y,sz,col,BOLD,1)

func night_hud(n):
    match n.phase:
        n.TRIP:
            if n.timer>1.17:draw_rect(Rect2(0,0,1280,720),Color(0,0,0,.98))
        n.FUSES,n.PANEL,n.START:
            banner(n.objective(),106,WHITE,17)
            if n.phase==n.FUSES and n.timer<9:banner("F   Фонарик      M   Карта      Спуск по лестнице в конце коридора",665,FAINT,16)
        n.SWITCH:
            draw_rect(Rect2(0,0,1280,720),Color(DARK,.75))
            draw_rect(Rect2(335,121,610,478),Color("101b1c"))
            draw_rect(Rect2(335,121,6,478),RED)
            txt("ПОДСТАНЦИЯ     /     26",391,182,16,RED,mono_big)
            txt("Резервная линия",388,239,36,WHITE,BOLD)
            txt("Схема пуска     II   →   III   →   I",391,294,19,CYAN)
            for i in 3:
                var on=n.ORDER.find(i+1)<n.step
                var x=392+170*i
                draw_rect(Rect2(x,327,145,145),Color("253030"))
                draw_rect(Rect2(x+56,345,33,83),DARK)
                draw_rect(Rect2(x+40,348 if on else 396,65,28),CYAN if on else RED)
                txt("[ %d ]"%(i+1),x+72,456,18,WHITE,MONO,1)
            txt("Нажмите 1, 2 и 3 в порядке, указанном на схеме.",391,536,17,WHITE)
        n.WAKE:
            if n.timer<.54:draw_rect(Rect2(0,0,1280,720),Color.BLACK)
        n.RUN:
            if n.timer<1.38:banner("Б Е Г И",199,RED,34)
            banner("Шкаф 32 или 34   •   Shift — бег    E — спрятаться",106,WHITE,18)
            if s.room_number()==25 or (n.timer<4.3 and s.room_number()==0):banner("Из генераторной налево, затем направо в 32-ю",648,CYAN,16)
            elif n.sighted:banner("Он вас видит. Зайдите за угол!",648,RED,17)
            draw_rect(Rect2(452,689,376,5),DARK)
            draw_rect(Rect2(452,689,376*s.player.stamina,5),WHITE if s.player.stamina>.28 else RED)
        n.HIDE,n.SAFE:
            for i in 6:
                var y=166+i*76
                draw_rect(Rect2(0,y,1280,41),Color("050809"))
                line(0,y,1280,y,Color("263236"),2)
            draw_rect(Rect2(0,0,1280,166),Color("050809"))
            draw_rect(Rect2(0,588,1280,132),Color("050809"))
            for x in [0,1040]:draw_rect(Rect2(x,0,240,720),Color("050809"))
            if n.phase==n.SAFE:
                banner("Шаги стихли.   [ E ]   Выйти из шкафа",644,CYAN)
            else:
                var danger=n.search>0 and n.search<4.4
                var held=Input.is_physical_key_pressed(KEY_SPACE)
                if n.witnessed:banner("Он видел, куда вы спрятались.",106,RED)
                elif n.search>=4.4:banner("Подождите, пока он уйдёт…",644,FAINT)
                else:
                    banner("Не дышите   •   держите ПРОБЕЛ" if not held else "Дыхание задержано",644,RED if danger and not held else CYAN)
                    if danger:draw_rect(Rect2(486,674,308*(1-n.search/4.4),3),RED)
        n.CAUGHT:
            if n.timer>.93:draw_rect(Rect2(0,0,1280,720),Color.BLACK)
        n.DEAD:
            draw_rect(Rect2(0,0,1280,720),Color("060909"))
            txt("СЕАНС   /   09",640,239,17,RED,mono_big,1)
            txt("Он вас нашёл",640,334,57,WHITE,BOLD,1)
            txt("Сверните в 32-ю, войдите в шкаф и зажмите пробел.",640,390,19,FAINT,MONO,1)
            banner("[ Enter ]    Повторить с генератора",495,CYAN)
