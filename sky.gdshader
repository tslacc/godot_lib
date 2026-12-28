shader_type sky;
#include "libs/masks.gdshaderinc"
#include "libs/colordefs.gdshaderinc"
group_uniforms sun;
uniform vec3 sunColor : source_color = vec3(0.851,0.566,0.282);
uniform float sunAmplify : hint_range(1, 20, 1) = 10.0;
uniform float sunRadius : hint_range(0.00001,0.001,0.00001) = 0.0008;
uniform float sunRadiusWidth : hint_range(0.00001,0.003,0.00001) = 0.0002;
uniform vec3 sunHaloColor : source_color = vec3(0.851);
uniform float sunHaloAmplify : hint_range(0, 20, 0.5) = 1.0;
uniform float sunHaloFalloff : hint_range(128,4096,0.00001) = 2048;
group_uniforms moon;
uniform vec3 moonColor : source_color = vec3(1.0);
uniform float moonAmplify : hint_range(1, 20, 1) = 8.0;
uniform float moonRadius : hint_range(0.00001,0.0010,0.00001)= 0.00075;
uniform float moonRadiusWidth : hint_range(0.00001,0.001,0.00001) = 0.000375;
uniform vec3 moonHaloColor : source_color = vec3(0.851);
uniform float moonHaloFalloff :  hint_range(128,2048,0.00001) = 512;
uniform float moonHaloMult : hint_range(0,1,0.05) = 0.5;
group_uniforms horizon;
uniform float horizonThreshold : hint_range(0.05, 0.5, 0.01) = 0.2;
uniform float horizonFalloff : hint_range(1.0, 8.0, 0.05) = 4.0;
group_uniforms sky_colors;
uniform vec3 dayColor : source_color = vec3(0.3,0.59,0.79);
uniform vec3 nightColor : source_color = vec3(0.658,0.658,0.658);
uniform vec3 horizonColor : source_color = vec3(0.871, 0.456, 0.18);
group_uniforms rainbow;
uniform float rainbowRadius : hint_range(0.1, 0.35, 0.05) = 0.8;
uniform float rainbowWidth : hint_range(0.05, 0.1, 0.005) = 0.1;
uniform float rainbowSharpness : hint_range(1.0, 2048, 0.1) = 128;
uniform float rainbowAmplify : hint_range(0.0, 1.0, 0.1) = 0.2;

void sky() {
	if (!AT_CUBEMAP_PASS){
		COLOR = texture(RADIANCE, EYEDIR).rgb;
	} else if (AT_CUBEMAP_PASS){
		vec3 result = vec3(0.00);
		float sunCentralMask = 0.0;
		float moonCentralMask = 0.0;
		float sunPower = 0.0;
		float moonPower = 0.0;
		if(LIGHT0_ENABLED){
			sunPower+=smoothstep(-0.4, -0.05, LIGHT0_DIRECTION.y);
			//sunCentralMask = smoothstep(1.0-sunRadius-sunRadiusWidth/2.0, 1.0-sunRadius+sunRadiusWidth/2.0, dot(EYEDIR, LIGHT0_DIRECTION))*smoothstep(-.2, -.05, LIGHT0_DIRECTION.y);
			sunCentralMask = ATT(dot(EYEDIR, LIGHT0_DIRECTION)-(1.0-sunRadius), 4096.0)*smoothstep(-.2, -.05, LIGHT0_DIRECTION.y);
			
		}
		vec3 moonColorF = vec3(0.0);
		if (LIGHT1_ENABLED){
			moonPower = smoothstep(-.8, 0.0, dot(LIGHT0_DIRECTION, -LIGHT1_DIRECTION));
			moonColorF = moonColor*(dot(LIGHT0_DIRECTION, -LIGHT1_DIRECTION)/2.0+.5);
			moonCentralMask = smoothstep(1.0-moonRadius-moonRadiusWidth/2.0, 1.0-moonRadius+moonRadiusWidth/2.0, dot(EYEDIR, LIGHT1_DIRECTION))*smoothstep(-.4, -.3, LIGHT1_DIRECTION.y);
			moonCentralMask = ATT(dot(EYEDIR, LIGHT1_DIRECTION)-(1.0-moonRadius), 8196.0);
			//account for lunar eclipse. Let the earth's shadow be exactly moonRadius for now
			moonCentralMask = max(0, moonCentralMask-2.0*ATT(dot(EYEDIR, -LIGHT0_DIRECTION)-(1.0-moonRadius), 4096.0));
			
			sunPower+=-0.9*ATT(dot(LIGHT0_DIRECTION, LIGHT1_DIRECTION)-(1.0-moonRadius), 4096.0);			
		}

		result += max(0,(sunCentralMask-moonCentralMask))*sunColor*sunAmplify;
		result += moonCentralMask*moonColorF*moonAmplify*moonPower;
		result += dayColor*sunPower;
		//result += horizonColor*atanRingMask(LIGHT0_DIRECTION.y, 0, horizonThreshold, 32)*max(0,dot(LIGHT0_DIRECTION, EYEDIR)+0.5-EYEDIR.y)*sunPower;
		if(rainbowAmplify>0.0 || true){
			#define rainbowPos (dot(EYEDIR, vec3(-LIGHT0_DIRECTION.x, LIGHT0_DIRECTION.y, -LIGHT0_DIRECTION.z)))
			#define rainbowMask (ATT(rainbowPos-((1.0-rainbowRadius)-rainbowWidth), rainbowSharpness)-ATT(rainbowPos-(1.0-rainbowRadius), rainbowSharpness))
			result += rainbowAmplify*rainbowMask*rainbowColor(1.0-(1.0-rainbowRadius-rainbowPos)/rainbowWidth)*atanRingMask(LIGHT0_DIRECTION.y, 0, 0.1, 128.0);
			#undef rainbowPos
			#undef rainbowMask
		}
		COLOR = result;
	}
}	
