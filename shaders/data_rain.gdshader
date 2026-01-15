shader_type canvas_item;

// 数据流雨粒子着色器
// 模拟矩阵风格的数据流效果

uniform float speed : hint_range(0.1, 5.0) = 1.0;
uniform float density : hint_range(0.0, 1.0) = 0.3;
uniform float brightness : hint_range(0.0, 2.0) = 1.0;
uniform vec4 primary_color : source_color = vec4(0.0, 0.95, 1.0, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.0, 0.5, 0.55, 1.0);

// 伪随机函数
float random(vec2 st) {
    return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

// 噪声函数
float noise(vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);
    
    float a = random(i);
    float b = random(i + vec2(1.0, 0.0));
    float c = random(i + vec2(0.0, 1.0));
    float d = random(i + vec2(1.0, 1.0));
    
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

void fragment() {
    vec2 uv = UV;
    
    // 创建多层数据流
    float flow = 0.0;
    
    // 快速细流
    vec2 fast_uv = uv * vec2(50.0, 20.0);
    fast_uv.y += TIME * speed * 3.0;
    float fast_stream = step(1.0 - density * 0.3, random(floor(fast_uv)));
    fast_stream *= noise(fast_uv * 0.5);
    flow += fast_stream * 0.3;
    
    // 中速主流
    vec2 mid_uv = uv * vec2(30.0, 15.0);
    mid_uv.y += TIME * speed * 2.0;
    float mid_stream = step(1.0 - density * 0.5, random(floor(mid_uv)));
    mid_stream *= noise(mid_uv * 0.3);
    flow += mid_stream * 0.5;
    
    // 慢速背景流
    vec2 slow_uv = uv * vec2(20.0, 10.0);
    slow_uv.y += TIME * speed;
    float slow_stream = step(1.0 - density * 0.7, random(floor(slow_uv)));
    slow_stream *= noise(slow_uv * 0.2);
    flow += slow_stream * 0.2;
    
    // 颜色混合
    vec4 color = mix(secondary_color, primary_color, flow);
    color.a *= flow * brightness;
    
    // 边缘淡出
    float edge_fade = smoothstep(0.0, 0.1, uv.x) * smoothstep(1.0, 0.9, uv.x);
    edge_fade *= smoothstep(0.0, 0.05, uv.y) * smoothstep(1.0, 0.95, uv.y);
    color.a *= edge_fade * 0.6;
    
    COLOR = color;
}
