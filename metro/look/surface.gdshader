shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform vec3 paint : source_color = vec3(0.35,0.39,0.4);
uniform int finish = 0; // 0 metal, 1 concrete, 2 tiles, 3 vinyl, 4 track bed
uniform float wetness = 0.0;
uniform sampler2D reflection : filter_linear,repeat_disable;
varying vec3 world;
varying vec3 axis;
varying vec3 extent;
varying vec3 object_pos;

float grit(vec2 p) {
	vec3 h = fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	h += dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}

float noise2(vec2 p) {
	vec2 a=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.0-2.0*u);
	return mix(mix(grit(a),grit(a+vec2(1,0)),u.x),mix(grit(a+vec2(0,1)),grit(a+vec2(1,1)),u.x),u.y);
}

void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	axis=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	object_pos=VERTEX*extent;
}

void fragment() {
	vec2 plane = axis.y>0.6 ? world.xz : vec2(axis.x>0.6 ? world.z : world.x,world.y);
	vec2 p=(floor(plane*26.0)+0.5)/26.0;
	float grain=grit(floor(p*25.9));
	float stain=noise2(p*0.73)+noise2(p*3.27)*0.45+noise2(p*7.61)*0.23;
	float fine=grain-0.5;
	vec3 base=paint*(0.77+0.20*stain+fine*0.17);
	float gloss=0.0;
	float spec=0.23;
	if (finish>=2 && axis.y>0.6) {
		vec2 size=finish==2?vec2(2.0,1.85):vec2(1.04,2.15);
		if(finish==4){size=vec2(2.4,4.0);}
		vec2 st = p/size;
		vec2 f=fract(st);
		vec2 dist=min(f,1.0-f)*size;
		float seam=min(dist.x,dist.y);
		float salt=grit(floor(st));
		float breakup=noise2(p*vec2(0.38,0.58))+0.41*stain+grain*0.055;
		float puddle=smoothstep(0.91,1.02,breakup);
		float chip=step(0.945,grain)*step(0.86,stain);
		float wet=clamp(wetness*(puddle*0.88+0.16),0.0,1.0);
		base*=0.84+salt*0.28+chip*0.17;
		base=mix(base,base*vec3(0.53,0.61,0.64),wet);
		base+=vec3(0.15,0.082,0.036)*smoothstep(1.13,1.48,stain);
		base+=0.065*(1.0-smoothstep(0.02,0.07,seam));
		float groove=0.34+0.66*smoothstep(0.005,0.038,seam);
		base*=groove;
		// A reflected camera renders only geometry above the floor, in layer 2.
		if(wetness>0.0){
			vec2 uv=vec2(SCREEN_UV.x,1.0-SCREEN_UV.y);
			vec2 ripples=vec2(noise2(p*vec2(2.23,6.2))-0.5,fine);
			uv+=ripples*vec2(0.013,0.009)*(1.48-0.87*wet);
			vec3 ref=texture(reflection,uv).rgb;
			float glancing=1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
			EMISSION=ref*wet*groove*(0.37+glancing*0.42);
			NORMAL=normalize(NORMAL+vec3(ripples*0.072,0.0));
		}
		gloss=wet*0.69;
		spec=0.15+wet*0.14;
	} else {
		float grime=noise2(p*vec2(7.0,0.48));
		float oxidation=smoothstep(1.31,1.68,stain+grime*0.32);
		vec2 cell=fract(p/vec2(1.44,0.74));
		vec2 border=min(cell,1.0-cell);
		vec3 d=extent*0.5-abs(object_pos);
		float rim=max(min(d.x,d.y),max(min(d.x,d.z),min(d.y,d.z)));
		if (finish==0) {
			base=mix(base,vec3(0.38,0.18,0.09),oxidation*0.63);
			base+=vec3(0.12,0.12,0.10)*step(0.0,rim)*(1.0-smoothstep(0.012,0.046,rim))*(grain+0.25);
			gloss=0.48+0.2*grime;
		} else {
			base*=0.72+0.37*grime;
			base*=mix(0.54,1.0,smoothstep(0.0,0.025,min(border.x,border.y)));
			base=mix(base,vec3(0.29,0.15,0.08),oxidation*0.45);
		}
		base*=mix(0.46,1.0,smoothstep(0.0,0.57,world.y));
	}
	ALBEDO=base;
	ROUGHNESS=0.91-gloss*0.83;
	SPECULAR=spec;
}
