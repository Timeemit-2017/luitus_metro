shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://actors/stride.gdshaderinc"
uniform sampler2D occluders : hint_depth_texture, repeat_disable, filter_nearest;

uniform sampler2D silhouette : repeat_disable, filter_nearest;

void fragment(){
	if(actor_texel(silhouette,UV).a < 0.5) discard;
	float raw=textureLod(occluders,SCREEN_UV,0.0).r;
	// Compatibility renderer uses the OpenGL depth range, including reversed Z.
	vec3 clip=vec3(SCREEN_UV,raw)*2.0-1.0;
	vec4 hit=INV_PROJECTION_MATRIX*vec4(clip,1.0);
	if(hit.z/hit.w - VERTEX.z < 1.0) discard;
	ALBEDO=vec3(1.0,0.64,0.21);
	ALPHA=0.72;
}
