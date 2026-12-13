shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform mat4 previous_view;
uniform float shutter = 0.0;
uniform float relapse = 0.0;
uniform float pain = 0.0;
uniform float clock_time = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
vec3 exposure(vec2 uv) { return textureLod(frame,clamp(uv,vec2(.001),vec2(.999)),0.0).rgb; }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - .5;
	float r = dot(d,d);
	uv += relapse * (d * (.34*r+.018*sin(52.0*r+clock_time*15.0)) + .005*sin(uv.yx*115.0+clock_time*7.0));
	vec3 col = exposure(uv);
	if(shutter>.001) {
		float z = textureLod(depth, SCREEN_UV, 0.0).r;
		vec4 world = INV_VIEW_MATRIX * INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1., z, 1.);
		vec4 old = PROJECTION_MATRIX*previous_view*world;
		vec2 velocity = old.xy / max(.0001, old.w)*.5+.5-SCREEN_UV;
		vec2 blur = clamp(velocity*shutter,vec2(-.024),vec2(.024));
		for(int i=1;i<=6;i++) {
			col+=exposure(uv+blur*float(i)/6.);
		}
		col/=7.;
	}
	if(relapse>.001) {
		col.r = exposure(uv+.036*d*relapse).r;
		col.b = exposure(uv-.036*d*relapse).b;
		col=mix(col,vec3(.62,.85,.98)*dot(col,vec3(.25,.65,.1)),relapse);
	}
	float edge=smoothstep(.03,.53,r);
	float luma=clamp(dot(col,vec3(.2126,.7152,.0722)),0.,1.);
	col *= mix(vec3(.94,1.008,1.058),vec3(1.038,1.005,.951),smoothstep(.06,.68,luma));
	col *= 1.-edge*.29;
	col = mix(col,vec3(.34,.006,.003),pain*edge*.86);
	ALBEDO = col;
	ALPHA = 1.;
}
