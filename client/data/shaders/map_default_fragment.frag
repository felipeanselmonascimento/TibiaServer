uniform vec4 u_Color;

void main()
{
    vec4 base;
    if (u_XbrEnabled > 0.5)
        base = xbrSample();
    else
        base = texture2D(u_Tex0, v_TexCoord);

    gl_FragColor = base * u_Color;
    if(gl_FragColor.a < 0.01)
        discard;
}
