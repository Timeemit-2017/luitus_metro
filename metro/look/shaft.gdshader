shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color;
uniform float density = 0.11;
varying float along;
varying vec3 local_normal;

void vertex() {
	along=VERTEX.y+0.5;
	local_normal=NORMAL;
}
void fragment(){
	float lightpath=pow(clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),1.55);
	float rays=0.84+0.09*sin(UV.x*137.0)+0.07*sin(UV.x*71.0);
	ALBEDO=tint;
	ALPHA=density*rays*lightpath*smoothstep(0.0,0.68,along)*(0.72+along*0.28)*step(abs(local_normal.y),0.99);
}
