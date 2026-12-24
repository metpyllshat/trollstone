shader_type canvas_item;
render_mode unshaded;
varying vec4 modulation;

void vertex() {
	modulation = COLOR;
}

void fragment(){
	vec2 p = UV - .5;
	float mask = 1. - smoothstep(.29,.5,length(p*vec2(.87,1.)));
	vec2 t = vec2(fract(UV.x*2.5),UV.y);
	vec4 city = texture(TEXTURE,t);
	float light = dot(city.rgb,vec3(.3,.6,.1));
	vec3 rgb = mix(vec3(.10,.09,.17),vec3(.98,.43,.25),light);
	rgb += smoothstep(.77,.95,light)*(.6+.4*sin(3.*TIME+floor(UV.x*61.)))*vec3(.67,.35,.14);
	COLOR = modulation * vec4(rgb,mask);
}
