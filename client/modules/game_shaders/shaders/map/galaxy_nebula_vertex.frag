attribute vec2 a_TexCoord;
attribute vec2 a_Vertex;

varying vec2 v_TexCoord;
varying vec2 v_ScreenCoord;   // raw panel UV — stable across walking

uniform mat3 u_TextureMatrix;
uniform mat3 u_TransformMatrix;
uniform mat3 u_ProjectionMatrix;

void main() {
    gl_Position   = vec4((u_ProjectionMatrix * u_TransformMatrix * vec3(a_Vertex, 1.0)).xy, 1.0, 1.0);
    v_TexCoord    = (u_TextureMatrix * vec3(a_TexCoord, 1.0)).xy;
    v_ScreenCoord = a_TexCoord;   // NOT multiplied by u_TextureMatrix
}
