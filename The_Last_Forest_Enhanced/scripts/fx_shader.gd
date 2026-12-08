extends RefCounted
# Shader kilat putih saat terkena serangan.

const CODE := "shader_type canvas_item;\nuniform float flash : hint_range(0.0, 1.0) = 0.0;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV) * COLOR;\n\tc.rgb = mix(c.rgb, vec3(1.0), flash * 0.75);\n\tCOLOR = c;\n}\n"


static func make() -> ShaderMaterial:
    var sh := Shader.new()
    sh.code = CODE
    var m := ShaderMaterial.new()
    m.shader = sh
    return m
