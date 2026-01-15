shader_type canvas_item;

// 扫描线效果着色器
// 模拟 CRT/全息显示器的视觉效果

uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.1;
uniform float scanline_frequency : hint_range(50.0, 500.0) = 200.0;
uniform float flicker_speed : hint_range(0.0, 10.0) = 2.0;
uniform float chromatic_aberration : hint_range(0.0, 5.0) = 1.0;
uniform vec4 tint_color : source_color = vec4(0.0, 0.95, 1.0, 1.0);

void fragment() {
	vec2 uv = SCREEN_UV;
	
	// 色散效果 (Chromatic Aberration)
	float offset = chromatic_aberration * 0.001;
	vec4 col;
	col.r = texture(TEXTURE, uv + vec2(offset, 0.0)).r;
	col.g = texture(TEXTURE, uv).g;
	col.b = texture(TEXTURE, uv - vec2(offset, 0.0)).b;
	col.a = texture(TEXTURE, uv).a;
	
	// 扫描线效果
	float scanline = sin(uv.y * scanline_frequency + TIME * flicker_speed) * 0.5 + 0.5;
	scanline = mix(1.0, scanline, scanline_intensity);
	
	// 轻微闪烁
	float flicker = 1.0 - (sin(TIME * flicker_speed * 3.0) * 0.02);
	
	// 应用效果
	col.rgb *= scanline * flicker;
	col.rgb *= tint_color.rgb;
	
	COLOR = col;
}
