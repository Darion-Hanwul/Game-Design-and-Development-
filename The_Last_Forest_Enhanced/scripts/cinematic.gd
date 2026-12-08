extends RefCounted
# TAMPILAN SINEMATIK untuk game 2D:
#  - post-process layar: tonemapping ACES, bloom dari mipmap, color grading split-tone (bayangan dingin / sorotan hangat),
#    chromatic aberration di tepi, penajaman, kabur tepi (depth-of-field palsu), vinyet, dan film grain
#  - berkas cahaya volumetrik (god rays) + debu, kabut tanah, kolam cahaya aditif (LightBlob)
# Pakai: Cinematic.apply(self, "forest")  — panggil sebelum membuat HUD agar HUD tetap tajam di atas efeknya.
const LightBlob = preload("res://scripts/light_blob.gd")
const ENABLED := false   # efek sinematik dimatikan (ubah ke true untuk menyalakan lagi)

const GRADES := {
    "forest": {"shadow": Color(0.90, 0.98, 1.06), "high": Color(1.08, 1.02, 0.90), "sat": 1.12, "vig": 0.42, "ray": Color(1.0, 0.86, 0.55), "fog": Color(0.75, 0.92, 0.85), "light": Color(1.0, 0.82, 0.5)},
    "cave": {"shadow": Color(0.80, 0.95, 1.16), "high": Color(0.95, 1.05, 1.14), "sat": 1.10, "vig": 0.46, "ray": Color(0.5, 0.9, 1.0), "fog": Color(0.55, 0.8, 0.95), "light": Color(0.55, 0.92, 1.0)},
    "swamp": {"shadow": Color(1.02, 0.84, 1.12), "high": Color(1.10, 0.95, 1.0), "sat": 1.14, "vig": 0.46, "ray": Color(1.0, 0.5, 0.8), "fog": Color(0.82, 0.55, 0.85), "light": Color(1.0, 0.6, 0.85)},
    "ruins": {"shadow": Color(0.84, 0.92, 1.12), "high": Color(1.05, 1.02, 0.98), "sat": 1.06, "vig": 0.44, "ray": Color(0.7, 0.8, 1.0), "fog": Color(0.6, 0.7, 0.9), "light": Color(0.8, 0.88, 1.0)},
    "abyss": {"shadow": Color(0.90, 0.84, 1.22), "high": Color(0.95, 1.0, 1.10), "sat": 1.12, "vig": 0.5, "ray": Color(0.55, 1.0, 0.95), "fog": Color(0.5, 0.45, 0.85), "light": Color(0.6, 1.0, 0.95)},
    "prolog": {"shadow": Color(1.0, 0.88, 1.06), "high": Color(1.12, 0.95, 0.88), "sat": 1.12, "vig": 0.46, "ray": Color(1.0, 0.45, 0.32), "fog": Color(0.88, 0.56, 0.62), "light": Color(1.0, 0.75, 0.5)},
    "menu": {"shadow": Color(0.92, 0.96, 1.05), "high": Color(1.06, 1.02, 0.94), "sat": 1.08, "vig": 0.34, "ray": Color(1.0, 0.86, 0.55), "fog": Color(0.8, 0.8, 0.8), "light": Color(1.0, 0.8, 0.5)},
}

const POST_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float bloom_amount = 0.22;
uniform float bloom_threshold = 0.6;
uniform float ca_amount = 0.0018;
uniform float vignette = 0.42;
uniform float grain = 0.03;
uniform float exposure = 1.18;
uniform float tone_mix = 0.5;
uniform float saturation = 1.12;
uniform float contrast = 1.06;
uniform float sharpen = 0.3;
uniform float dof = 0.55;
uniform vec3 tint_shadows = vec3(0.9, 0.98, 1.06);
uniform vec3 tint_highlights = vec3(1.08, 1.02, 0.9);

vec3 aces(vec3 x) {
	float a = 2.51;
	float b = 0.03;
	float c = 2.43;
	float d = 0.59;
	float e = 0.14;
	return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - vec2(0.5);
	float dist = length(d);
	vec2 off = d * ca_amount * (0.5 + dist * 5.0);
	vec3 col;
	col.r = textureLod(screen_tex, uv + off, 0.0).r;
	col.g = textureLod(screen_tex, uv, 0.0).g;
	col.b = textureLod(screen_tex, uv - off, 0.0).b;
	vec3 soft = textureLod(screen_tex, uv, 1.5).rgb;
	col += (col - soft) * sharpen;
	vec3 bl = max(textureLod(screen_tex, uv, 3.0).rgb - vec3(bloom_threshold), vec3(0.0));
	bl += max(textureLod(screen_tex, uv, 4.5).rgb - vec3(bloom_threshold), vec3(0.0)) * 1.2;
	bl += max(textureLod(screen_tex, uv, 6.0).rgb - vec3(bloom_threshold), vec3(0.0)) * 1.5;
	col += bl * bloom_amount;
	// goresan cahaya horizontal ala lensa anamorfik pada sorotan terang
	vec3 streak = vec3(0.0);
	for (int i = -6; i <= 6; i++) {
		float w = 1.0 - abs(float(i)) / 7.0;
		streak += max(textureLod(screen_tex, uv + vec2(float(i) * 0.011, 0.0), 3.5).rgb - vec3(0.8), vec3(0.0)) * w;
	}
	col += streak * vec3(0.55, 0.75, 1.0) * 0.045;
	float edge = smoothstep(0.30, 0.78, dist * 1.45);
	col = mix(col, textureLod(screen_tex, uv, 2.2).rgb, edge * dof);
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col *= mix(tint_shadows, tint_highlights, smoothstep(0.08, 0.75, lum));
	vec3 mapped = aces(col * exposure);
	col = mix(col, mapped, tone_mix);
	float l2 = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l2), col, saturation);
	col = (col - vec3(0.5)) * contrast + vec3(0.5);
	col *= 1.0 - vignette * smoothstep(0.22, 0.95, dist * 1.5);
	float n = fract(sin(dot(uv * vec2(1280.0, 720.0) + vec2(fract(TIME) * 37.0, fract(TIME * 1.3) * 91.0), vec2(12.9898, 78.233))) * 43758.5453);
	col += vec3((n - 0.5) * grain);
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
"""


# full=false -> hanya post-process (menu / pilih stage). full=true -> + god rays + kabut.
static func apply(parent: Node, theme: String = "forest", full: bool = true) -> void:
    if not ENABLED:
        return
    var cfg: Dictionary = GRADES.get(theme, GRADES["forest"])
    if full:
        var rl := CanvasLayer.new()
        rl.layer = -8
        parent.add_child(rl)
        var rays := Node2D.new()
        rays.set_script(load("res://scripts/god_rays.gd"))
        rays.set("color", cfg["ray"])
        rl.add_child(rays)
    var fl := CanvasLayer.new()
    fl.layer = 1
    parent.add_child(fl)
    if full:
        var fog := Node2D.new()
        fog.set_script(load("res://scripts/mist_layer.gd"))
        fog.set("color", cfg["fog"])
        fl.add_child(fog)
        var fg := Node2D.new()
        fg.set_script(load("res://scripts/foreground_fx.gd"))
        fg.set("theme", theme)
        fl.add_child(fg)
    var rect := ColorRect.new()
    rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var sh := Shader.new()
    sh.code = POST_SHADER
    var mat := ShaderMaterial.new()
    mat.shader = sh
    var shadow: Color = cfg["shadow"]
    var high: Color = cfg["high"]
    mat.set_shader_parameter("tint_shadows", Vector3(shadow.r, shadow.g, shadow.b))
    mat.set_shader_parameter("tint_highlights", Vector3(high.r, high.g, high.b))
    mat.set_shader_parameter("saturation", float(cfg["sat"]))
    mat.set_shader_parameter("vignette", float(cfg["vig"]))
    if not full:
        mat.set_shader_parameter("dof", 0.2)
        mat.set_shader_parameter("ca_amount", 0.001)
        mat.set_shader_parameter("grain", 0.02)
    rect.material = mat
    fl.add_child(rect)


static func blob(parent: Node, pos: Vector2, color: Color, radius: float, energy: float, flicker: float = 0.0, pulse: float = 0.0) -> Node2D:
    var b := Node2D.new()
    if not ENABLED:
        return b
    b.set_script(LightBlob)
    b.set("color", color)
    b.set("radius", radius)
    b.set("energy", energy)
    b.set("flicker", flicker)
    b.set("pulse", pulse)
    b.position = pos
    parent.add_child(b)
    return b


# Cahaya lembut yang mengikuti pemain (kristal tongkat) — membuat pemain "menyala" di tengah gelap.
static func player_light(player: Node, theme: String) -> void:
    var cfg: Dictionary = GRADES.get(theme, GRADES["forest"])
    var c: Color = cfg["light"]
    blob(player, Vector2(0.0, -26.0), c, 230.0, 0.34, 0.0, 0.08)
