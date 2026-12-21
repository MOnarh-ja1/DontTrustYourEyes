extends Node3D
# Local +Z points towards the victim. All limb lengths are in metres.
var skin := material("938b7c")
var bone := material("c1b399")
var dusk := material("524848")
var gum := material("41191a")
var socket := material("0c0609")
var enamel := material("e1cd9b")
var glint := material("ffd8a4")
var chest := Node3D.new()
var skull := Node3D.new()
var jaw := Node3D.new()
var legs := []
var arms := []
var clock := 0.0
var crawl := 0.0
var stride := 0.0
var fill := OmniLight3D.new()

func material(hex:String) -> Material:
    if hex in ["938b7c","c1b399","524848","e1cd9b"]:
        var skin_shader=ShaderMaterial.new()
        skin_shader.shader=preload("res://Game/Sinew.gdshader")
        skin_shader.set_shader_parameter("pigment",Color(hex))
        return skin_shader
    var m=StandardMaterial3D.new()
    m.albedo_color=Color(hex)
    m.roughness=0.61
    return m

func oval(parent,mat,p:Vector3,d:Vector3,angle=0.0):
    var node=MeshInstance3D.new()
    var surf=SphereMesh.new()
    surf.radial_segments=14
    surf.rings=9
    node.mesh=surf
    node.material_override=mat
    node.position=p
    node.scale=d
    node.rotation.z=angle
    parent.add_child(node)
    return node

func tendon(parent,mat,a:Vector3,b:Vector3,w:float):
    var n=oval(parent,mat,(a+b)*.5,Vector3(w,a.distance_to(b)+w*.5,w))
    n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
    return n

func tooth(parent,p:Vector3,h:float,down:bool,angle:float):
    var n=MeshInstance3D.new()
    var m=CylinderMesh.new()
    m.radial_segments=7
    m.top_radius=.011 if down else .001
    m.bottom_radius=.001 if down else .011
    m.height=h
    n.mesh=m
    n.material_override=enamel
    n.position=p
    n.rotation.z=angle
    parent.add_child(n)

func _ready():
    glint.emission_enabled=true
    glint.emission=Color("ffe2aa")
    glint.emission_energy_multiplier=2.2
    gum.roughness=.21
    socket.roughness=.86
    add_child(chest)
    chest.add_child(skull)
    skull.add_child(jaw)
    oval(chest,dusk,Vector3(0,.14,0),Vector3(.32,.54,.24))
    oval(chest,skin,Vector3(0,.52,-.035),Vector3(.44,.55,.31))
    oval(chest,dusk,Vector3(0,.75,-.10),Vector3(.38,.41,.30))
    tendon(chest,skin,Vector3(0,.63,.03),Vector3(0,1.015,.255),.179)
    tendon(chest,bone,Vector3(0,.23,.145),Vector3(0,.77,.14),.036)
    for i in 8:
        oval(chest,bone,Vector3(0,.24+i*.077,-.19),Vector3(.058,.071,.074))
    # Sunken temples, a split jaw and an arch of uneven teeth.
    oval(skull,skin,Vector3(0,.05,0),Vector3(.347,.422,.34))
    oval(skull,bone,Vector3(0,.073,.064),Vector3(.317,.322,.265))
    oval(skull,socket,Vector3(0,-.116,.123),Vector3(.269,.261,.115))
    oval(skull,gum,Vector3(0,-.039,.16),Vector3(.248,.062,.07))
    oval(jaw,skin,Vector3(0,-.217,.107),Vector3(.206,.087,.134))
    oval(jaw,gum,Vector3(0,-.198,.149),Vector3(.193,.058,.081))
    oval(skull,socket,Vector3(0,.007,.197),Vector3(.036,.054,.023))
    for j in range(-6,7):
        var f=j/6.0
        tooth(skull,Vector3(f*.114,-.084+.062*f*f,.197-f*f*.035),.047+.03*abs(sin(j*2.7)),true,f*.41)
        tooth(jaw,Vector3(f*.087,-.161+.026*f*f,.184-f*f*.018),.048+.025*cos(j*2.5),false,-f*.28)
    for a in [-1,1]:
        var u=float(a)
        for i in 7:
            var y=.664-i*.058
            var w=.225-.002*i*i
            tendon(chest,skin,Vector3(u*.009,y,.133),Vector3(u*w,y-.072,.041),.045)
        tendon(chest,bone,Vector3(0,.71,.122),Vector3(.34*u,.78,.024),.057)
        # Eye pits sit proud of the pallid facial plane. Lids shade the pin lights.
        oval(skull,dusk,Vector3(.075*u,.058,.163),Vector3(.133,.098,.061),-u*.34)
        oval(skull,socket,Vector3(.076*u,.055,.18),Vector3(.11,.072,.054),-u*.31)
        oval(skull,glint,Vector3(.071*u,.047,.208),Vector3(.007,.009,.007))
        tendon(skull,bone,Vector3(.146*u,.055,.16),Vector3(.016*u,.104,.18),.047)
        tendon(skull,skin,Vector3(.144*u,.021,.129),Vector3(.122*u,-.061,.12),.065)
        tendon(jaw,dusk,Vector3(.129*u,-.021,.067),Vector3(.078*u,-.218,.095),.052)
        for k in 5:
            var r=.107+.006*k
            tendon(jaw,gum,Vector3(r*u,-.02,.148-.012*k),Vector3(u*(r-.04),-.198+.015*k,.129-.013*k),.009)
        for k in 6:
            tendon(skull,dusk,Vector3((.054+.01*k)*u,.039,.193),Vector3((.07+.011*k)*u,-.046-.01*sin(k),.17),.006)
        for k in 9:
            var p=Vector3(u*(.119+.053*sin(k*1.35)),.167-.018*k,.132-.02*k)
            var q=p+Vector3(.045*u,-.235-.079*sin(k),-.043)
            tendon(skull,socket,p,q,.014)
            tendon(skull,socket,q,q+Vector3(-.018*u,-.15-.09*cos(k*2),.034),.008)
        # Long forearms, hooked fingers and double-jointed legs.
        for hand in [false,true]:
            var parent=chest if hand else self
            var upper=Node3D.new()
            var lower=Node3D.new()
            parent.add_child(upper)
            upper.add_child(lower)
            var l=.69 if hand else .553
            var width=.126 if hand else .185
            upper.position=Vector3(u*(.33 if hand else .113),.725 if hand else 1.073,0)
            upper.rotation.z=.16*u if hand else .095*u
            oval(upper,skin,Vector3.ZERO,Vector3.ONE*width*1.34)
            tendon(upper,skin,Vector3.ZERO,Vector3(0,-l,0),width)
            lower.position.y=-l
            oval(lower,dusk,Vector3.ZERO,Vector3.ONE*width*.85)
            tendon(lower,skin,Vector3.ZERO,Vector3(0,-l,0),width*.71)
            tendon(lower,bone,Vector3(.026*u,0,.012),Vector3(.036*u,-l,.01),.026)
            if hand:
                arms.append([upper,lower])
                oval(lower,skin,Vector3(0,-l-.061,0),Vector3(.129,.203,.07))
                for k in 5:
                    var x=(k-2)*.027
                    var b=Vector3(x*1.55,-l-.31+.017*abs(k-2),.036)
                    tendon(lower,skin,Vector3(x,-l-.103,0),b,.025)
                    tendon(lower,socket,b,b+Vector3(.012,-.093,.072),.018)
            else:
                legs.append([upper,lower])
                oval(lower,dusk,Vector3(0,-.516,.064),Vector3(.126,.112,.314))
    chest.add_child(fill)
    fill.position=Vector3(.23,1,.85)
    fill.light_color=Color("a7c7bd")
    fill.omni_range=1.69
    fill.light_energy=.78
    pose(0,0,false,false)

func pose(dt:float,speed:float,rush:bool,attack:bool):
    clock+=dt
    stride+=dt*speed*3.35
    crawl=move_toward(crawl,1.0 if rush else 0.0,dt*2.7)
    var swing=sin(stride)*minf(speed/2.5,1.0)
    var jerk=pow(maxf(0,sin(clock*4.85)),18)
    var breath=sin(clock*3.1)
    chest.position.y=1.043+.026*breath+.066*absf(swing)-.245*crawl
    chest.rotation.x=.14+.029*breath+.784*crawl
    chest.rotation.z=.046*breath+.097*swing
    skull.position=Vector3(.032*breath,1.004,.243)
    skull.rotation=Vector3(-chest.rotation.x+.045*breath,.16*jerk,.26*breath+.48*jerk)
    jaw.position.y=-.018*breath-(.063 if attack else 0.0)
    for i in 2:
        var side=1-i*2
        legs[i][0].position.y=chest.position.y
        legs[i][0].rotation.x=-.19+.57*swing*side-.46*crawl
        legs[i][1].rotation.x=.42+.31*maxf(0,swing*side)+.86*crawl
        arms[i][0].rotation.x=.24+.37*swing*side-.46*crawl
        arms[i][1].rotation.x=-.39-.16*jerk-.97*crawl
        if attack:
            arms[i][0].rotation.x=-1.24
            arms[i][1].rotation.x=-.51
