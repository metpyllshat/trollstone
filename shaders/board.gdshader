shader_type canvas_item;
render_mode unshaded;

// R = высота слоя, G = пламя, B = жидкость.
uniform sampler2D relief : filter_linear, repeat_disable;
uniform vec2 pointer;
uniform float industrial : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 layer = texture(relief, UV).rgb;
	vec2 px = vec2(1920., 1080.);
	vec2 p = UV * px;
	float t = TIME;
	float flame = sin(p.y * .061 + t * 7.2 + sin(p.x * .051 + t * 2.7)) + .6 * sin(p.x * .12 - t * 4.7);
	vec2 flow = vec2(flame * 2.5, sin(p.x * .067 + 3.6 * t) * 2.7) * layer.g;
	flow += vec2(sin(t * 2.7 + p.y * .13), cos(t * 3.4 + p.x * .105)) * 1.6 * layer.b;
	vec2 uv = UV + (flow - pointer * (layer.r - .47) * 14.0) / px;
	vec3 albedo = texture(TEXTURE, clamp(uv, vec2(.0001), vec2(.9999))).rgb;
	float fire = 1.0 + .55 * sin(t * 4.) + .26 * sin(t * 8.7) + .15 * flame;
	albedo += vec3(1., .36, .055) * (.135 * layer.g * fire + .07 * exp(-length((p - vec2(392.,190.)) / 149.)) * fire);
	albedo += vec3(.35, 1., .08) * .13 * layer.b * (1.15 + sin(t * 2.3 + p.x * .02));
	float fissure = smoothstep(.08,.28,albedo.g - albedo.b) * (1.0 - smoothstep(1.,16.,abs(p.y - 540.)));
	albedo += vec3(.25,.93,.04) * fissure * (.25 + .23*sin(p.x*.013 - 2.*t));
	float light = max(0., 1. - length((p - vec2(938.,540.)) / vec2(625.,338.)));
	albedo = mix(albedo, albedo * vec3(.64,.77,1.02) + vec3(.06,.13,.18)*light, industrial);
	COLOR = vec4(albedo + vec3(.54,.76,.83)*flash*(.25+light), 1.);
}
