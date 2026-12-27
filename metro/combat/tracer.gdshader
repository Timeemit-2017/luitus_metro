shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform bool head;
uniform vec3 core : source_color = vec3(0.965, 0.929, 0.871);

void fragment() {
	// Opaque surfaces write real depth, including the white-hot center.
	float facing = max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	if (head) {
		ALBEDO = mix(COLOR.rgb, core, smoothstep(0.78, 0.91, facing));
	} else {
		ALBEDO = COLOR.rgb * mix(0.45, 1.0, 1.0 - UV.y);
	}
}
