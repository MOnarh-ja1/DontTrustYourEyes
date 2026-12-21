shader_type canvas_item;
render_mode unshaded;
uniform float title : hint_range(0.0,1.0) = 1.0;
uniform float pulse = 0.0;
float grain(vec2 a) {
    vec3 b=fract(a.xyx*vec3(0.103,0.092,0.107));
    b+=dot(b,b.yzx+19.19);
    return fract((b.x+b.y)*b.z);
}
void fragment() {
    vec2 p=UV;
    float t=floor(TIME*24.);
    float n=grain(floor(p*vec2(1280.0,720.0))+t);
    float edge=smoothstep(.22,.74,distance(p,vec2(.54,.46)));
    float stripe=sin(p.y*1508.)*.017;
    if(title>0.5){
        float slip=step(.987,grain(vec2(t,14.0)))*step(.89,grain(vec2(t,floor(p.y*19.0))));
        vec2 st=(p-.5)*.972+.5+vec2(.005*sin(TIME*.32)+.009*slip,.004*sin(TIME*.51));
        vec3 c=texture(TEXTURE,st).rgb;
        c=mix(c,vec3(dot(c,vec3(.23,.66,.11))),.27)*vec3(.93,1.016,1.05);
        float mask=smoothstep(.09,.70,p.x)*.89;
        c=mix(vec3(.018,.034,.039),c,mask);
        c*=1.0-edge*.75;
        c+=stripe*mask+(.041+.36*slip)*(n-.5);
        COLOR=vec4(c,1.);
    }else{
        float a=edge*.48+max(stripe,0.)+n*.039+pulse*.36;
        COLOR=vec4(vec3(.012,.024,.027)+pulse*n,a);
    }
}
