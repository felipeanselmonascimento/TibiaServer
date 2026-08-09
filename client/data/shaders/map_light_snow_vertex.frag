varying vec2 v_TexCoord2;
varying vec2 v_TexCoord3;

uniform vec4 u_Color;
uniform sampler2D u_Tex1;
uniform sampler2D u_Tex2;
uniform vec4 u_Opacity;

void main()
{
    vec4 base;
    if (u_XbrEnabled > 0.5)
        base = xbrSample();
    else
        base = texture2D(u_Tex0, v_TexCoord);

    gl_FragColor = base * u_Color;
    gl_FragColor += texture2D(u_Tex1, v_TexCoord2) * u_Opacity;
    gl_FragColor += texture2D(u_Tex2, v_TexCoord3) * u_Opacity;
    if(gl_FragColor.a < 0.01)
        discard;
}
