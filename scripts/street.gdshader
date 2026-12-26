shader_type spatial;
varying vec2 street;

void vertex() {
	street = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z) - .5;
}

float outline(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return max(d.x, d.y);
}

void fragment() {
	vec2 p = street;
	// Three connected stretches of asphalt follow the family and patrol routes.
	float edge = min(outline(p - vec2(5.5,-22.5), vec2(3.2,16.0)),
		min(outline(p - vec2(-2.9,-19.9), vec2(7.3,4.0)),
			outline(p - vec2(-8.7,-30.0), vec2(2.7,8.5))));
	edge = min(edge, outline(vec2(p.x-8.5, abs(p.y+22.5)-10.5), vec2(2.6,4.0)));
	float grit = grain(floor(p*95.0)) * (1.0-smoothstep(.01,.045,length(fwidth(p))));
	vec2 tile = p * vec2(1.5,2.0);
	tile.x += mod(floor(tile.y),2.0)*.5;
	vec2 seam = abs(fract(tile)-.5);
	float joint = smoothstep(.475,.5,max(seam.x,seam.y));
	vec3 color = vec3(.62,.565,.49) + .065*grain(floor(tile)) - .105*joint;
	if (edge < 0.0) {
		float tracks = min(abs(abs(p.x-5.5)-.82),abs(abs(p.y+19.0)-.82));
		color = vec3(.245,.252,.26) + .023*sin(p.x*3.1+sin(p.y)) - .027*(1.0-smoothstep(.1,.46,tracks));
		if (edge > -.19) {
			color = vec3(.155,.158,.155);
		}
		bool crossing = abs(p.y+25.0)<.86 && abs(p.x-5.5)<2.75 && fract((p.x-2.8)*1.45)<.58;
		bool stripe = abs(edge+.35)<.043;
		if (crossing || stripe) {
			color = mix(color,vec3(.84,.80,.68),.74+.35*grain(floor(p*19.)));
		}
	} else if (edge < .21) {
		color = mix(vec3(.18,.35,.315),vec3(.79,.77,.68),step(.5,fract((p.x+p.y)*.65)));
	}
	ALBEDO = color + .1*grit;
	ROUGHNESS = .91;
}
