shader_type spatial;
// An old tube screen with red words that tear, jump and switch, and a bright line while it warms up.
render_mode unshaded;
uniform sampler2D words : filter_linear_mipmap;
uniform float on = 0.0;
uniform float time = 0.0;
uniform vec2 cell;
uniform float seed;
float h(float x){
	return fract(sin(x*91.7+seed*7.3)*4375.5);
}
void fragment(){
	vec2 u=UV;
	vec2 q=u*2.-1.;
	u+=q*dot(q,q)*.035;
	float T=floor(time*12.);
	float row=floor(u.y*22.);
	float tear=step(.86,h(row+T*3.1))*(h(row*2.+T)-.5)*.22;
	float big=step(.9,h(T*1.7));
	u.x+=tear*(1.+2.*big);
	u.y=fract(u.y+big*(h(T)-.5)*.4+step(on,.98)*time*3.);
	vec2 c=cell;
	if(h(floor(time*2.3)+4.)>.72) c=vec2(3.,0.);
	if(h(floor(time*3.1)+9.)>.86) c=vec2(2.,1.);
	float a=texture(words,(clamp(u,.01,.99)+c)/vec2(4.,2.)).r;
	float b=texture(words,(clamp(u+vec2(.012,0.),.01,.99)+c)/vec2(4.,2.)).r;
	float glow=textureLod(words,(clamp(u,.01,.99)+c)/vec2(4.,2.),4.).r;
	float scan=.72+.28*sin(UV.y*420.);
	vec3 col=vec3(1.,.05,.03)*a*3.2+vec3(.5,.0,.05)*b*.8+vec3(.75,.03,.02)*glow*.9+vec3(.055,.004,.004);
	float fl=.8+.2*h(T+2.);
	float edge=smoothstep(1.02,.86,max(abs(q.x),abs(q.y)));
	float line=exp(-abs(UV.y-.5)*mix(260.,2.,smoothstep(0.,.45,on)));
	float boot=on<.45?line*3.*step(.001,on):1.;
	vec3 white=vec3(1.,.75,.7)*line*3.*step(.001,on)*step(on,.45);
	ALBEDO=(on<.45?white:col*scan*fl*smoothstep(.4,.7,on))*edge+vec3(.004);
	}
