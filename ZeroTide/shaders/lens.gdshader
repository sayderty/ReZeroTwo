shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform mat4 previous_view;
uniform float shutter = 0.0;
uniform float relapse = 0.0;
uniform float scan_tear = 0.0;
uniform float heartbeat = 0.0;
uniform float pain = 0.0;
uniform float clock_time = 0.0;

void vertex() { POSITION=vec4(VERTEX.xy,1.0,1.0); }
vec3 exposure(vec2 uv) { return textureLod(frame,clamp(uv,vec2(.001),vec2(.999)),0.0).rgb; }
float hash(vec2 p) { return fract(sin(dot(p,vec2(23.571,78.233)))*43758.545); }

void fragment() {
	vec2 uv=SCREEN_UV;
	vec2 d=uv-.5;
	float r=dot(d,d);
	if (relapse>0.0) {
		float row=floor(uv.y*63.);
		float phase=floor(clock_time*17.);
		float gate=hash(vec2(row,phase));
		float jump=(hash(vec2(phase,row))-.5)*step(.81,gate);
		uv.x+=jump*.143*scan_tear;
		uv+=d*(.117*r*relapse-.052*heartbeat)+.003*scan_tear*sin(vec2(87.,54.)*uv.yx+clock_time*12.);
	}
	vec3 col=exposure(uv);
	if(shutter>.001) {
		float z=textureLod(depth,SCREEN_UV,0.).r;
		vec4 world=INV_VIEW_MATRIX*INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
		vec4 old=PROJECTION_MATRIX*previous_view*world;
		vec2 velocity=old.xy/max(.0001,old.w)*.5+.5-SCREEN_UV;
		vec2 blur=clamp(velocity*shutter,vec2(-.024),vec2(.024));
		for(int i=1;i<=6;i++) { col+=exposure(uv+blur*float(i)/6.); }
		col/=7.;
	}
	float edge=smoothstep(.03,.53,r);
	float luma=clamp(dot(col,vec3(.2126,.7152,.0722)),0.,1.);
	col*=mix(vec3(.94,1.008,1.058),vec3(1.038,1.005,.951),smoothstep(.06,.68,luma));
	col*=1.-edge*.29;
	col=mix(col,vec3(.34,.006,.003),pain*edge*.86);
	if(relapse>.001) {
		vec2 split=d*(.024*relapse+.052*scan_tear)+vec2(.003*heartbeat,0.);
		col.r=exposure(uv+split).r;
		col.b=exposure(uv-split).b;
		vec3 red=vec3(.33+.84*luma+.075*heartbeat,.009+.067*luma,.019+.048*luma);
		col=mix(col,red,.82*relapse);
		float tunnel=smoothstep(.016,.36,sqrt(r)*(.64+.27*relapse));
		col*=1.-.985*tunnel*min(1.,relapse*1.36);
		col+=vec3(.045,.013,.011)*(hash(floor(FRAGCOORD.xy)+floor(clock_time*28.))-.5);
	}
	ALBEDO=max(col,vec3(0.));
	ALPHA=1.;
}
