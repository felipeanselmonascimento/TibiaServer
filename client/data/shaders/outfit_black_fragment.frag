uniform mat4 u_Color;
varying vec2 v_TexCoord;
varying vec2 v_TexCoord3;
uniform sampler2D u_Tex0;
uniform sampler2D u_Tex1;
void main()
{
    gl_FragColor = texture2D(u_Tex0, v_TexCoord);
    float rawAlpha = gl_FragColor.a * 255.0;
    float zone = mod(rawAlpha, 8.0);
    gl_FragColor.a = (rawAlpha - zone) / 255.0;
    if(gl_FragColor.a < 0.01) discard;
    vec4 effectColor = texture2D(u_Tex1, v_TexCoord3);
    gl_FragColor *= effectColor;
}
