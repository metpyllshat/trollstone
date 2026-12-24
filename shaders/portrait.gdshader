shader_type canvas_item;
render_mode unshaded;
uniform int shape = 0; // 0 — карта, 1 — круг, 2 — арка, 3 — существо
uniform vec2 crop = vec2(1.0);
uniform vec2 tilt;
uniform float frost;
uniform float stealth;
uniform float shine;
uniform float grey;
uniform vec4 rim : source_color = vec4(0.0);
varying vec4 modulation;

void vertex() {
	modulation = COLOR;
}

void fragment() {
	vec2 p = UV - .5;
	float dist = max(abs(p.x),abs(p.y)) - .5;
	if (shape == 1) {
		dist = length(p) - .495;
	} else if (shape == 2) {
		vec2 d = vec2(p.x, min(0., (UV.y - .455) * 1.10));
		dist = length(d) - .494;
	} else if (shape == 3) {
		vec2 v = abs(p) - vec2(.32, .34);
		dist = length(max(v, vec2(0.))) + min(max(v.x,v.y),0.) - .161;
	}
	float alpha = 1. - smoothstep(-.009,.001,dist);
	vec2 uv = clamp((p * .96 - tilt * .018) * crop + .5, vec2(0.), vec2(1.));
	vec4 art = texture(TEXTURE, uv);
	vec3 col = art.rgb;
	float inside = 1. - smoothstep(0., .135, -dist);
	col *= 1. - inside * .46;
	col = mix(col, vec3(dot(col, vec3(.30,.58,.12))), grey);
	if (frost > .0) {
		float edge = .5 + .5 * sin(p.y*101. + 3.*sin(20.*p.x));
		col = mix(col, vec3(.19,.65,1.) + .46*col, .59*frost);
		col += vec3(.49,.9,1.) * frost * (inside+.1) * (.55 + edge*.55);
	}
	if (stealth > .0) {
		float smoke = .5+.5*sin(p.y*19.+3.5*sin(p.x*7.+TIME)+TIME*1.7);
		col = mix(col, vec3(.28,.19,.52)+.3*col, .35+.55*smoke);
		alpha *= .74;
	}
	float band = (fract(TIME * .23) * 3.8 - 1.9) - p.x + .52 * p.y;
	col += vec3(1.,.92,.69) * shine * (1. - smoothstep(.0,.16,abs(band))) * .35;
	col += rim.rgb * rim.a * inside * (.70 + .21 * sin(3.4 * TIME));
	COLOR = modulation * vec4(col, alpha * art.a);
}
