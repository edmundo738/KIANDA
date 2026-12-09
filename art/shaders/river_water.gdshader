shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.055, 0.24, 0.25, 1.0);
uniform vec4 sun_color : source_color = vec4(0.65, 0.75, 0.58, 1.0);
uniform float wave_frequency = 26.0;
uniform float flow_speed = 0.42;
uniform float ripple_strength = 0.075;

void fragment() {
	float flow_a = sin(UV.x * wave_frequency + TIME * flow_speed + sin(UV.y * 8.0) * 0.8);
	float flow_b = sin(UV.x * wave_frequency * 0.43 - TIME * flow_speed * 0.63 + UV.y * 13.0);
	float ripple = smoothstep(0.62, 0.93, flow_a * 0.5 + flow_b * 0.35 + 0.5);
	ALBEDO = mix(deep_color.rgb, sun_color.rgb, ripple * ripple_strength + 0.025);
	ROUGHNESS = 0.28;
	METALLIC = 0.16;
	SPECULAR = 0.7;
	EMISSION = deep_color.rgb * 0.075;
}
