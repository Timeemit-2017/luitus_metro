shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded, fog_disabled;
uniform vec3 tint : source_color;
varying float fade;

void vertex(){
	float n=float(INSTANCE_ID)*41.59;
	float drift=TIME*0.42+n;
	vec3 offset=vec3(0.37*sin(drift*1.11),0.28*cos(drift),0.31*sin(drift*0.61));
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz,0.0),vec4(INV_VIEW_MATRIX[1].xyz,0.0),vec4(INV_VIEW_MATRIX[2].xyz,0.0),MODEL_MATRIX[3]);
	VERTEX+=offset;
	fade=0.21+0.16*sin(drift*1.82);
}
void fragment(){
	ALBEDO=tint;
	ALPHA=fade*(1.0-smoothstep(0.21,0.5,length(UV-0.5)));
}
