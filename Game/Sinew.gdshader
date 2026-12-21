shader_type spatial;
uniform vec3 pigment : source_color;
varying vec3 object_pos;
float hash(vec3 p){
    p=fract(p*vec3(.1031,.11369,.13787));
    p+=dot(p,p.yzx+19.19);
    return fract((p.x+p.y)*p.z);
}
float noise3(vec3 p) {
    vec3 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    vec2 k=vec2(0.,1.);
    return mix(mix(mix(hash(i),hash(i+k.yxx),f.x),mix(hash(i+k.xyx),hash(i+k.yyx),f.x),f.y),
        mix(mix(hash(i+k.xxy),hash(i+k.yxy),f.x),mix(hash(i+k.xyy),hash(i+k.yyy),f.x),f.y),f.z);
}
void vertex(){
    object_pos=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
}
void fragment(){
    vec3 p=object_pos*46.;
    float flesh=noise3(p*.56)+.37*noise3(p*2.7)+.23*noise3(p*9.);
    float fold=noise3(p*vec3(3.2,.43,3.2)+flesh*1.7);
    float vein=1.-smoothstep(.0,.052,abs(fold-.51));
    vec3 col=mix(vec3(.091,.009,.012),pigment,smoothstep(.35,.76,flesh));
    ALBEDO=col*max(.06,flesh*.91- .26*vein)*(.55+.55*fold);
    ROUGHNESS=.36+.42*flesh;
    NORMAL_MAP=vec3(.5+.18*(fold-.5),.5+.25*(flesh-.8),1.);
}
