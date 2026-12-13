shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
// R = collected rain, G = silt, B = exposed stone above the mortar.
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color;
uniform float repetition = .3;
uniform bool road = false;
uniform float rain = .89;
varying vec3 world_p;
varying vec3 world_n;

void vertex() {
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 p=world_p;
	vec3 n=abs(world_n);
	bool horizontal=n.y>.65;
	vec2 wall=(n.z>n.x) ? vec2(p.x*sign(world_n.z),-p.y) : vec2(-p.z*sign(world_n.x),-p.y);
	vec2 plane=horizontal ? p.xz : wall;
	vec2 uv=plane*repetition;
	vec3 patches=texture(deposits,uv).rgb;
	vec3 flood=texture(deposits,plane*vec2(.078,.095)+.384).rgb;
	float dirt=patches.g;
	float wet;
	if(road){
		float wash=smoothstep(.22,.85,flood.r+.21*patches.r-.1*patches.b);
		float district=smoothstep(12.,60.,-p.z);
		dirt=clamp(dirt*.53+flood.g*.36+district*.12,0.,1.);
		wet=clamp(rain*(wash+.25*district+.33*(1.-patches.b)),0.,1.);
	} else {
		float drips=texture(deposits,plane*vec2(.27,.042)).g;
		float splash=1.-smoothstep(.07,1.35+flood.r*1.52,p.y);
		dirt=clamp(.24*dirt+.42*drips+.69*splash*(.4+flood.g),0.,1.);
		wet=rain*splash*.57;
	}
	vec3 base=tint.rgb*texture(stone,uv).rgb;
	base=mix(base,base*vec3(.31,.245,.164),dirt);
	ALBEDO=base*mix(1.,.59,wet);
	ROUGHNESS=mix(clamp(texture(grain,uv).r+.13*dirt,.39,.97),.108,wet);
	SPECULAR=.48+.31*wet;
	NORMAL_MAP=texture(relief,uv).rgb;
	NORMAL_MAP_DEPTH=(road ? .87 : .44)*(1.-wet*.57);
	AO=clamp(.77+.24*patches.b-.17*dirt,0.,1.);
}
