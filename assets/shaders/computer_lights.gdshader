shader_type spatial;
// A board of little red and amber lights that blink.
render_mode unshaded;
uniform float on=0.0;
uniform float time=0.0;
uniform float seed;
uniform vec2 grid=vec2(16.,7.);
float h(vec2 p){
	return fract(sin(dot(p,vec2(12.98,78.2))+seed)*43758.5);
}
void fragment(){
	vec2 g=UV*grid;
	vec2 i=floor(g);
	float d=length(fract(g)-.5);
	float lit=step(.52,h(i+floor(time*(3.+5.*h(i.yy))+h(i)*9.)));
	vec3 c=h(i.yy+3.)>.7?vec3(1.,.55,.15):vec3(1.,.09,.04);
	float k=smoothstep(.30,.2,d);
	ALBEDO=vec3(.012)+c*k*(.05+lit*on*3.)+c*exp(-d*5.)*lit*on*.35;
	}
