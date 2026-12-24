shader_type canvas_item;
render_mode unshaded, blend_add;
uniform vec4 tint : source_color;
uniform float age;
uniform float rays = 12.;
void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p);
	float a = atan(p.y, p.x + .00001);
	float ring = .10 + .76 * (1.0 - pow(1.0-age, 3.));
	float w = abs(r - ring - .025 * sin(7.*a - age * 7.) * cos(a*4. + age));
	float shock = .95 * exp(-w*69.) + .3 * exp(-w*16.);
	float spoke = pow(abs(cos(a*rays + r * 2. - age)), 18.) * (1. - smoothstep(.05,ring,r));
	float core = exp(-r*5.5) * 1.9;
	float intensity = (shock + spoke + core) * (1.-age) * (1.-smoothstep(.87,1.,r));
	COLOR = vec4(mix(tint.rgb,vec3(1.),core*.45),tint.a * intensity);
}
