uniform mat4 u_Color;
varying vec2 v_TexCoord;
varying vec2 v_TexCoord3;
uniform sampler2D u_Tex0;
uniform sampler2D u_Tex1;

void main()
{
    vec4 baseColor = texture2D(u_Tex0, v_TexCoord);
    float rawAlpha = baseColor.a * 255.0;
    float zone = mod(rawAlpha, 8.0);
    baseColor.a = (rawAlpha - zone) / 255.0;
    if(baseColor.a < 0.01) discard;

    vec4 effectColor = texture2D(u_Tex1, v_TexCoord3);
    effectColor = max(effectColor, vec4(0.2, 0.2, 0.2, 1.0));

    baseColor *= effectColor;

    gl_FragColor = baseColor;
}
