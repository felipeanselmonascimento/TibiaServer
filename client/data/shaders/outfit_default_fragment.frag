uniform mat4 u_Color;
varying vec2 v_TexCoord;
uniform sampler2D u_Tex0;
void main()
{
    gl_FragColor = texture2D(u_Tex0, v_TexCoord);
    float rawAlpha = gl_FragColor.a * 255.0;
    float zone = mod(rawAlpha, 8.0);
    gl_FragColor.a = (rawAlpha - zone) / 255.0;
    if (zone > 0.5) {
        if (zone < 1.5)      gl_FragColor *= u_Color[0];
        else if (zone < 2.5) gl_FragColor *= u_Color[1];
        else if (zone < 3.5) gl_FragColor *= u_Color[2];
        else                 gl_FragColor *= u_Color[3];
    }
    if(gl_FragColor.a < 0.01) discard;
}
