// Both the lit sprite and the occlusion pass use the same binary pixel mask.
// gait.xy selects the legs cel, gait.z shifts the upper body with the pelvis.
uniform sampler2D steps : source_color, filter_nearest, repeat_disable;
uniform vec3 gait = vec3(-1.0,0.0,0.0);
// Three 88 x 44 patches per frame, below the belt. The near arm stays
// in front and the far arm and legs are revealed as the cloth swings.
uniform sampler2D hem_layers : source_color, filter_nearest, repeat_disable;
uniform vec2 hem_origin = vec2(0.0);
uniform vec4 hem_bend = vec4(0.0);

vec4 hem_texel(ivec2 p) {
	ivec2 origin = ivec2(hem_origin);
	vec4 front = texelFetch(hem_layers,origin + ivec2(176,0) + p,0);
	if (front.a > 0.5) return front;
	// Interpolate from a pinned waist through the middle joint to the tip.
	// Sampling only whole texels keeps the two sprite passes pixel aligned.
	float t = clamp((float(p.y)-3.0)/23.0,0.0,1.0);
	vec2 drag = mix(hem_bend.xy,hem_bend.zw,t)*t;
	ivec2 q = p - ivec2(round(drag));
	if (all(greaterThanEqual(q,ivec2(0))) && all(lessThan(q,ivec2(88,44)))) {
		vec4 cloth = texelFetch(hem_layers,origin + ivec2(88,0) + q,0);
		if (cloth.a > 0.5) return cloth;
	}
	return texelFetch(hem_layers,origin + p,0);
}

vec4 actor_texel(sampler2D sheet, vec2 uv) {
	bool moving_hem = any(notEqual(hem_bend,vec4(0.0)));
	if (gait.x < 0.0 && !moving_hem) return texture(sheet,uv);
	ivec2 pixel = ivec2(floor(uv*vec2(textureSize(sheet,0))));
	ivec2 size = ivec2(176,144);
	ivec2 local = pixel%size;
	int y = local.y-int(gait.z);
	if(y>=0 && y<size.y) {
		vec4 top;
		if (moving_hem && local.x>=44 && local.x<132 && y>=72 && y<116) {
			top = hem_texel(ivec2(local.x-44,y-72));
		} else {
			top = texelFetch(sheet,pixel-ivec2(0,int(gait.z)),0);
		}
		if(gait.x<0.0 || top.a>0.5) return top;
	}
	return texelFetch(steps,ivec2(gait.xy)*size+local,0);
}
