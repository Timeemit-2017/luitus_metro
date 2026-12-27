shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, specular_disabled;
#include "res://actors/stride.gdshaderinc"

// The Sprite3D UV already selects the current cel. Use the painted silhouette
// and the folds inside it as a height field, without modifying the artwork.
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform bool signal_armor = false;
uniform bool waxed_coat = false;
uniform bool portrait = false;
uniform float impact = 0.0;
varying vec3 right_axis;
varying vec3 up_axis;
varying vec3 toward;
varying float edge;
varying float contour;

void vertex() {
	right_axis = normalize(MODELVIEW_MATRIX[0].xyz);
	up_axis = normalize(MODELVIEW_MATRIX[1].xyz);
	toward = normalize(MODELVIEW_MATRIX[2].xyz);
}

float relief(vec2 uv) {
	vec4 c = actor_texel(atlas,uv);
	return c.a * (0.74 + 0.26 * dot(c.rgb, vec3(0.32, 0.53, 0.15)));
}

vec2 slope(vec2 uv, vec2 step_uv) {
	vec2 h = vec2(step_uv.x, 0.0);
	vec2 v = vec2(0.0, step_uv.y);
	return vec2(relief(uv-h)-relief(uv+h), relief(uv+v)-relief(uv-v));
}

void fragment() {
	vec4 texel = actor_texel(atlas,UV) * COLOR;
	if (texel.a < 0.005) discard;
	vec2 px = 1.0/vec2(textureSize(atlas, 0));
	vec2 fine = slope(UV,px);
	vec2 normal_xy = fine*1.1 + slope(UV,px*3.0)*0.90 + slope(UV,px*7.0)*0.65;
	// A narrow catchlight on the outermost texels. Use the composited pose
	// here too, so the junction between the legs and the coat stays dark.
	contour = smoothstep(0.43,0.74,length(fine));
	edge = smoothstep(0.40,1.7,length(normal_xy));
	NORMAL = normalize(toward + normal_xy.x*right_axis + (normal_xy.y+0.47)*up_axis);
	float hot = signal_armor ? smoothstep(0.62,0.95,texel.r)*smoothstep(0.12,0.45,texel.r-texel.g) : 0.0;
	float glow = max(hot,impact);
	ALBEDO = texel.rgb*(1.0-0.87*glow);
	EMISSION = texel.rgb*mix(waxed_coat ? 0.64 : 0.51,1.0,glow);
	// Menu close-ups only. A warm kicker on the train side of the silhouette.
	// Follow each frame's normals, leaving the hem and boots in shadow.
	if (portrait && waxed_coat) {
		float facing = smoothstep(0.38,1.62,dot(normal_xy,vec2(0.76,0.65)));
		float height = 1.0-smoothstep(0.24,0.82,fract(UV.y*8.0));
		EMISSION += vec3(1.0,0.57,0.23)*facing*(0.09+0.43*contour)*height;
	}
	ALPHA = texel.a;
}

void light() {
	// Wrap overhead light around the body. Side lights pick out folds and rims.
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp(0.62*ndl + 0.38, 0.0, 1.0);
	float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),1.35)*max(ndl,0.0);
	// Grazing light from a passing train catches the outer contour.
	float behind = max(-dot(toward,LIGHT),0.0);
	rim += edge*behind*smoothstep(-0.83,0.23,ndl)*0.74;
	vec3 incident = ATTENUATION*LIGHT_COLOR;
	// Keep the original hue when a lamp is very close.
	float peak = max(max(incident.r, incident.g), incident.b);
	incident /= 1.0 + 0.28 * max(0.0, peak-0.85);
	if (waxed_coat) {
		// Backlight from the station lamps catches a raised collar and the
		// top of each fold. Do not paint a constant outline in shadow.
		float grazing = smoothstep(-0.42,0.75,ndl);
		float facing = max(dot(toward,LIGHT),0.0);
		rim += contour*grazing*(0.82+1.6*behind)*(1.0-0.82*facing);
		rim += 0.10*edge*grazing;
		wrap *= 1.18;
	}
	// A wide highlight on the signal's dark armour keeps the direction
	// of passing lights readable even where its paint reflects very little.
	float glint = 0.0;
	if (signal_armor) {
		float ndh = max(dot(NORMAL,normalize(VIEW+LIGHT)),0.0);
		glint = 0.135*pow(ndh,10.0)*max(ndl,0.0)*(1.0-impact);
	}
	DIFFUSE_LIGHT += (ALBEDO*wrap*0.55 + vec3(rim*0.31+glint))*incident;
}
