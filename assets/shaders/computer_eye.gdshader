shader_type spatial;
// The red camera eye (added on top of the black glass).
render_mode unshaded, blend_add;
uniform float on=0.;
uniform float r=.2;
void fragment(){
	float d=length(UV-.5)*2.;
	float i=smoothstep(r,r*.55,d);
	float ring=smoothstep(.05,.0,abs(d-.62))*.5+smoothstep(.03,.0,abs(d-.83))*.25;
	float halo=exp(-d*3.6)*.8*smoothstep(1.,.55,d);
	ALBEDO=(vec3(1.,.72,.5)*smoothstep(r*.45,0.,d)*3.+vec3(1.,.03,.015)*(i*4.+ring*.45+halo*1.3))*on;
	}
