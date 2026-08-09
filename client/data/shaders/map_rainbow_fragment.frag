varying vec2 v_TexCoord2;

uniform vec4 u_Color;
uniform sampler2D u_Tex1;

void main()
{
    vec4 base;
    if (u_XbrEnabled > 0.5)
        base = xbrSample();
    else
        base = texture2D(u_Tex0, v_TexCoord);

    gl_FragColor = base * u_Color;
    gl_FragColor += texture2D(u_Tex1, v_TexCoord2);
    if(gl_FragColor.a < 0.01)
        discard;
}
