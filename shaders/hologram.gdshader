shader_type canvas_item;

// 全息投影效果着色器
// 用于特工面板和地图元素

uniform float glow_intensity : hint_range(0.0, 2.0) = 0.5;
uniform float pulse_speed : hint_range(0.0, 5.0) = 1.0;
uniform float noise_intensity : hint_range(0.0, 1.0) = 0.05;
uniform float edge_glow : hint_range(0.0, 1.0) = 0.3;
uniform vec4 hologram_color : source_color = vec4(0.0, 0.95, 1.0, 1.0);

// 简单噪声函数
float random(vec2 st) {
	return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	
	// 脉冲发光效果
	float pulse = sin(TIME * pulse_speed) * 0.5 + 0.5;
	float glow = glow_intensity * (0.8 + pulse * 0.2);
	
	// 噪声干扰
	float noise = random(UV + TIME * 0.1) * noise_intensity;
	
	// 边缘发光
	float edge = 1.0 - smoothstep(0.0, 0.1, UV.x) * smoothstep(0.0, 0.1, 1.0 - UV.x);
	edge *= 1.0 - smoothstep(0.0, 0.1, UV.y) * smoothstep(0.0, 0.1, 1.0 - UV.y);
	edge = 1.0 - edge;
	float edge_effect = edge * edge_glow;
	
	// 合成颜色
	vec3 final_color = tex_color.rgb * hologram_color.rgb * (1.0 + glow);
	final_color += hologram_color.rgb * edge_effect;
	final_color += vec3(noise);
	
	// 水平扫描线（全息效果）
	float scanline = sin(UV.y * 100.0 + TIME * 2.0) * 0.02 + 1.0;
	final_color *= scanline;
	
	COLOR = vec4(final_color, tex_color.a * hologram_color.a);
}
