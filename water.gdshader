shader_type spatial;
render_mode cull_disabled;
group_uniforms color;
uniform vec3 water_color : source_color;
group_uniforms constants;
uniform float metallic : hint_range(0,1,0.05) = 0.0;
uniform float roughness : hint_range(0,1,0.05) = 0.01;
uniform float rimlight : hint_range(0,1,0.05) = 0.2;
uniform float alpha : hint_range(0,1,0.05) = 0.8;
uniform float wavePropagationSpeed : hint_range(0.1,500,0.05)=343.0;
uniform float wavePeriod : hint_range(0.1,500,0.05)=3.0;
uniform float waveDecaySpeed : hint_range(0.0,500,0.05)=1.0;
// define as https://en.wikipedia.org/wiki/Distance_from_a_point_to_a_line#Line_defined_by_an_equation
// let vec2 line be (a, b, c) where ax+by+c=0
float distanceOfPointToLine(vec2 point, vec3 line){
	return abs(line.x*point.x+line.y*point.y+line.z)/dot(line.xy, line.xy);
}
float height_wave_distance(float delta, float time, float decay){
	return cos(2.0*PI/(wavePropagationSpeed*wavePeriod)*(delta-wavePropagationSpeed*time))/(decay*delta+1.0);
}
float height_wave_line(vec3 lineWave, vec2 samplePoint, float time, float decay){
	float deltaPos = distanceOfPointToLine(samplePoint, lineWave);
	return height_wave_distance(deltaPos, time, decay);
}

// height of wave originating from point
float height_wave_point(vec2 waveOrigin, vec2 endpoint, float time, float decay){
	float deltaPos = sqrt(dot(endpoint-waveOrigin, endpoint-waveOrigin));
	return height_wave_distance(deltaPos, time, decay);
}
float height(vec2 pos, float time){
	return 0.5*height_wave_line(vec3(1.0, 1.0, 2500.0), pos, time*0.5, 0.0)
	+ 0.2*height_wave_line(vec3(0.0, 1.0, 1500.0), pos, time, 0.0)
	+ 4.0*height_wave_point(vec2(0.0, 0.0), pos, time, 0.1);
}
void vertex() {
	vec2 pos = VERTEX.xz;
	VERTEX.y = height(VERTEX.xz, TIME);
	NORMAL = normalize(vec3(height(pos+vec2(0.1,0), TIME)-VERTEX.y, 1.0, height(pos+vec2(0.0,0.1), TIME))-VERTEX.y);
}

void fragment() {
	float fresnel = sqrt(1.0 - dot(NORMAL, VIEW));
	ALBEDO = water_color+0.01*fresnel;
	METALLIC = metallic;
	ROUGHNESS = roughness*(1.0-fresnel*0.2);
	RIM = rimlight;
	ALPHA = alpha;
}
