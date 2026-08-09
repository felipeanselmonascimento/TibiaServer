if not Shaders then
	Shaders = {
		shader = "map_default",
		positions = {
			{
				useFade = true,
				shader = "map_galaxy_nebula",
				fromPos = {
					z = 5,
					y = 32229,
					x = 32356
				},
				toPos = {
					z = 5,
					y = 32250,
					x = 32385
				}
			},
			{
				useFade = true,
				shader = "map_galaxy_nebula",
				fromPos = {
					z = 3,
					y = 33505,
					x = 32862
				},
				toPos = {
					z = 3,
					y = 33573,
					x = 32962
				}
			},
			{
				useFade = true,
				shader = "map_galaxy_nebula",
				fromPos = {
					z = 4,
					y = 33500,
					x = 32858
				},
				toPos = {
					z = 4,
					y = 33555,
					x = 32966
				}
			},
			{
				useFade = true,
				shader = "map_galaxy_nebula",
				fromPos = {
					z = 5,
					y = 33502,
					x = 32848
				},
				toPos = {
					z = 5,
					y = 33554,
					x = 32967
				}
			},
			{
				useFade = true,
				shader = "map_galaxy_nebula",
				fromPos = {
					z = 6,
					y = 33535,
					x = 32874
				},
				toPos = {
					z = 6,
					y = 33567,
					x = 32954
				}
			},
			{
				useFade = true,
				shader = "map_galaxy_nebula",
				fromPos = {
					z = 12,
					y = 33515,
					x = 32768
				},
				toPos = {
					z = 12,
					y = 33577,
					x = 32964
				}
			}
		}
	}
end

local var_0_0 = "uniform sampler2D u_Tex0;\nuniform float u_XbrEnabled;\nuniform vec2 u_TextureSize;\nvarying vec2 v_TexCoord;\n\nfloat xbrReduce(vec3 color) { return dot(color, vec3(65536.0, 256.0, 1.0)); }\nfloat xbrDist(vec3 pixA, vec3 pixB) {\n    const vec3 w = vec3(0.2627, 0.6780, 0.0593);\n    const float scaleB = 0.5 / (1.0 - w.b);\n    const float scaleR = 0.5 / (1.0 - w.r);\n    vec3 diff = pixA - pixB;\n    float Y = dot(diff, w);\n    float Cb = scaleB * (diff.b - Y);\n    float Cr = scaleR * (diff.r - Y);\n    return sqrt(Y * Y + Cb * Cb + Cr * Cr);\n}\nbool xbrEq(vec3 pixA, vec3 pixB) { return xbrDist(pixA, pixB) < 15.0/255.0; }\n\nvec4 xbrSampleAt(vec2 uv) {\n    vec2 ps = 1.0 / u_TextureSize;\n    float dx = ps.x, dy = ps.y;\n    vec2 f = fract(uv * u_TextureSize);\n    vec3 src[25];\n    src[6]=texture2D(u_Tex0,uv+vec2(-dx,-dy)).rgb;\n    src[7]=texture2D(u_Tex0,uv+vec2(0,-dy)).rgb;\n    src[8]=texture2D(u_Tex0,uv+vec2(dx,-dy)).rgb;\n    src[5]=texture2D(u_Tex0,uv+vec2(-dx,0)).rgb;\n    src[0]=texture2D(u_Tex0,uv).rgb;\n    src[1]=texture2D(u_Tex0,uv+vec2(dx,0)).rgb;\n    src[4]=texture2D(u_Tex0,uv+vec2(-dx,dy)).rgb;\n    src[3]=texture2D(u_Tex0,uv+vec2(0,dy)).rgb;\n    src[2]=texture2D(u_Tex0,uv+vec2(dx,dy)).rgb;\n    src[21]=src[6];src[22]=src[7];src[23]=src[8];\n    src[15]=src[4];src[14]=src[3];src[13]=src[2];\n    src[19]=src[6];src[18]=src[5];src[17]=src[4];\n    src[9]=src[8];src[10]=src[1];src[11]=src[2];\n    float v[9];\n    v[0]=xbrReduce(src[0]);v[1]=xbrReduce(src[1]);v[2]=xbrReduce(src[2]);\n    v[3]=xbrReduce(src[3]);v[4]=xbrReduce(src[4]);v[5]=xbrReduce(src[5]);\n    v[6]=xbrReduce(src[6]);v[7]=xbrReduce(src[7]);v[8]=xbrReduce(src[8]);\n    ivec4 blendResult = ivec4(0);\n    if(((v[0]==v[1]&&v[3]==v[2])||(v[0]==v[3]&&v[1]==v[2]))==false){float d1=xbrDist(src[4],src[0])+xbrDist(src[0],src[8])+xbrDist(src[14],src[2])+xbrDist(src[2],src[10])+(4.0*xbrDist(src[3],src[1]));float d2=xbrDist(src[5],src[3])+xbrDist(src[3],src[13])+xbrDist(src[7],src[1])+xbrDist(src[1],src[11])+(4.0*xbrDist(src[0],src[2]));bool dom=(3.6*d1)<d2;blendResult[2]=((d1<d2)&&(v[0]!=v[1])&&(v[0]!=v[3]))?((dom)?2:1):0;}\n    if(((v[5]==v[0]&&v[4]==v[3])||(v[5]==v[4]&&v[0]==v[3]))==false){float d1=xbrDist(src[17],src[5])+xbrDist(src[5],src[7])+xbrDist(src[15],src[3])+xbrDist(src[3],src[1])+(4.0*xbrDist(src[4],src[0]));float d2=xbrDist(src[18],src[4])+xbrDist(src[4],src[14])+xbrDist(src[6],src[0])+xbrDist(src[0],src[2])+(4.0*xbrDist(src[5],src[3]));bool dom=(3.6*d2)<d1;blendResult[3]=((d1>d2)&&(v[0]!=v[5])&&(v[0]!=v[3]))?((dom)?2:1):0;}\n    if(((v[7]==v[8]&&v[0]==v[1])||(v[7]==v[0]&&v[8]==v[1]))==false){float d1=xbrDist(src[5],src[7])+xbrDist(src[7],src[23])+xbrDist(src[3],src[1])+xbrDist(src[1],src[9])+(4.0*xbrDist(src[0],src[8]));float d2=xbrDist(src[6],src[0])+xbrDist(src[0],src[2])+xbrDist(src[22],src[8])+xbrDist(src[8],src[10])+(4.0*xbrDist(src[7],src[1]));bool dom=(3.6*d2)<d1;blendResult[1]=((d1>d2)&&(v[0]!=v[7])&&(v[0]!=v[1]))?((dom)?2:1):0;}\n    if(((v[6]==v[7]&&v[5]==v[0])||(v[6]==v[5]&&v[7]==v[0]))==false){float d1=xbrDist(src[18],src[6])+xbrDist(src[6],src[22])+xbrDist(src[4],src[0])+xbrDist(src[0],src[8])+(4.0*xbrDist(src[5],src[7]));float d2=xbrDist(src[19],src[5])+xbrDist(src[5],src[3])+xbrDist(src[21],src[7])+xbrDist(src[7],src[1])+(4.0*xbrDist(src[6],src[0]));bool dom=(3.6*d1)<d2;blendResult[0]=((d1<d2)&&(v[0]!=v[5])&&(v[0]!=v[7]))?((dom)?2:1):0;}\n    vec3 dst[16];\n    for(int i=0;i<16;i++) dst[i]=src[0];\n    if(blendResult[0]!=0||blendResult[1]!=0||blendResult[2]!=0||blendResult[3]!=0){\n        float dist_01_04=xbrDist(src[1],src[4]);float dist_03_08=xbrDist(src[3],src[8]);\n        bool haveShallowLine=(2.2*dist_01_04<=dist_03_08)&&(v[0]!=v[4])&&(v[5]!=v[4]);\n        bool haveSteepLine=(2.2*dist_03_08<=dist_01_04)&&(v[0]!=v[8])&&(v[7]!=v[8]);\n        bool needBlend=(blendResult[2]!=0);\n        bool doLineBlend=(blendResult[2]>=2||((blendResult[1]!=0&&!xbrEq(src[0],src[4]))||(blendResult[3]!=0&&!xbrEq(src[0],src[8]))||(xbrEq(src[4],src[3])&&xbrEq(src[3],src[2])&&xbrEq(src[2],src[1])&&xbrEq(src[1],src[8])&&xbrEq(src[0],src[2])==false))==false);\n        vec3 blendPix=(xbrDist(src[0],src[1])<=xbrDist(src[0],src[3]))?src[1]:src[3];\n        dst[2]=mix(dst[2],blendPix,(needBlend&&doLineBlend)?((haveShallowLine)?((haveSteepLine)?1.0/3.0:0.25):((haveSteepLine)?0.25:0.0)):0.0);\n        dst[9]=mix(dst[9],blendPix,(needBlend&&doLineBlend&&haveSteepLine)?0.25:0.0);\n        dst[10]=mix(dst[10],blendPix,(needBlend&&doLineBlend&&haveSteepLine)?0.75:0.0);\n        dst[11]=mix(dst[11],blendPix,(needBlend)?((doLineBlend)?((haveSteepLine)?1.0:((haveShallowLine)?0.75:0.50)):0.08677704501):0.0);\n        dst[12]=mix(dst[12],blendPix,(needBlend)?((doLineBlend)?1.0:0.6848532563):0.0);\n        dst[13]=mix(dst[13],blendPix,(needBlend)?((doLineBlend)?((haveShallowLine)?1.0:((haveSteepLine)?0.75:0.50)):0.08677704501):0.0);\n        dst[14]=mix(dst[14],blendPix,(needBlend&&doLineBlend&&haveShallowLine)?0.75:0.0);\n        dst[15]=mix(dst[15],blendPix,(needBlend&&doLineBlend&&haveShallowLine)?0.25:0.0);\n        dist_01_04=xbrDist(src[7],src[2]);dist_03_08=xbrDist(src[1],src[6]);\n        haveShallowLine=(2.2*dist_01_04<=dist_03_08)&&(v[0]!=v[2])&&(v[3]!=v[2]);\n        haveSteepLine=(2.2*dist_03_08<=dist_01_04)&&(v[0]!=v[6])&&(v[5]!=v[6]);\n        needBlend=(blendResult[1]!=0);\n        doLineBlend=(blendResult[1]>=2||!((blendResult[0]!=0&&!xbrEq(src[0],src[2]))||(blendResult[2]!=0&&!xbrEq(src[0],src[6]))||(xbrEq(src[2],src[1])&&xbrEq(src[1],src[8])&&xbrEq(src[8],src[7])&&xbrEq(src[7],src[6])&&!xbrEq(src[0],src[8]))));\n        blendPix=(xbrDist(src[0],src[7])<=xbrDist(src[0],src[1]))?src[7]:src[1];\n        dst[1]=mix(dst[1],blendPix,(needBlend&&doLineBlend)?((haveShallowLine)?((haveSteepLine)?1.0/3.0:0.25):((haveSteepLine)?0.25:0.0)):0.0);\n        dst[6]=mix(dst[6],blendPix,(needBlend&&doLineBlend&&haveSteepLine)?0.25:0.0);\n        dst[7]=mix(dst[7],blendPix,(needBlend&&doLineBlend&&haveSteepLine)?0.75:0.0);\n        dst[8]=mix(dst[8],blendPix,(needBlend)?((doLineBlend)?((haveSteepLine)?1.0:((haveShallowLine)?0.75:0.50)):0.08677704501):0.0);\n        dst[9]=mix(dst[9],blendPix,(needBlend)?((doLineBlend)?1.0:0.6848532563):0.0);\n        dst[10]=mix(dst[10],blendPix,(needBlend)?((doLineBlend)?((haveShallowLine)?1.0:((haveSteepLine)?0.75:0.50)):0.08677704501):0.0);\n        dst[11]=mix(dst[11],blendPix,(needBlend&&doLineBlend&&haveShallowLine)?0.75:0.0);\n        dst[12]=mix(dst[12],blendPix,(needBlend&&doLineBlend&&haveShallowLine)?0.25:0.0);\n        dist_01_04=xbrDist(src[5],src[8]);dist_03_08=xbrDist(src[7],src[4]);\n        haveShallowLine=(2.2*dist_01_04<=dist_03_08)&&(v[0]!=v[8])&&(v[1]!=v[8]);\n        haveSteepLine=(2.2*dist_03_08<=dist_01_04)&&(v[0]!=v[4])&&(v[3]!=v[4]);\n        needBlend=(blendResult[0]!=0);\n        doLineBlend=(blendResult[0]>=2||!((blendResult[3]!=0&&!xbrEq(src[0],src[8]))||(blendResult[1]!=0&&!xbrEq(src[0],src[4]))||(xbrEq(src[8],src[7])&&xbrEq(src[7],src[6])&&xbrEq(src[6],src[5])&&xbrEq(src[5],src[4])&&!xbrEq(src[0],src[6]))));\n        blendPix=(xbrDist(src[0],src[5])<=xbrDist(src[0],src[7]))?src[5]:src[7];\n        dst[0]=mix(dst[0],blendPix,(needBlend&&doLineBlend)?((haveShallowLine)?((haveSteepLine)?1.0/3.0:0.25):((haveSteepLine)?0.25:0.0)):0.0);\n        dst[15]=mix(dst[15],blendPix,(needBlend&&doLineBlend&&haveSteepLine)?0.25:0.0);\n        dst[4]=mix(dst[4],blendPix,(needBlend&&doLineBlend&&haveSteepLine)?0.75:0.0);\n        dst[5]=mix(dst[5],blendPix,(needBlend)?((doLineBlend)?((haveSteepLine)?1.0:((haveShallowLine)?0.75:0.50)):0.08677704501):0.0);\n        dst[6]=mix(dst[6],blendPix,(needBlend)?((doLineBlend)?1.0:0.6848532563):0.0);\n        dst[7]=mix(dst[7],blendPix,(needBlend)?((doLineBlend)?((haveShallowLine)?1.0:((haveSteepLine)?0.75:0.50)):0.08677704501):0.0);\n        dst[8]=mix(dst[8],blendPix,(needBlend&&doLineBlend&&haveShallowLine)?0.75:0.0);\n        dst[9]=mix(dst[9],blendPix,(needBlend&&doLineBlend&&haveShallowLine)?0.25:0.0);\n        dist_01_04=xbrDist(src[3],src[6]);dist_03_08=xbrDist(src[5],src[2]);\n        haveShallowLine=(2.2*dist_01_04<=dist_03_08)&&(v[0]!=v[6])&&(v[7]!=v[6]);\n        haveSteepLine=(2.2*dist_03_08<=dist_01_04)&&(v[0]!=v[2])&&(v[1]!=v[2]);\n        needBlend=(blendResult[3]!=0);\n        doLineBlend=(blendResult[3]>=2||!((blendResult[2]!=0&&!xbrEq(src[0],src[6]))||(blendResult[0]!=0&&!xbrEq(src[0],src[2]))||(xbrEq(src[6],src[5])&&xbrEq(src[5],src[4])&&xbrEq(src[4],src[3])&&xbrEq(src[3],src[2])&&!xbrEq(src[0],src[4]))));\n        blendPix=(xbrDist(src[0],src[3])<=xbrDist(src[0],src[5]))?src[3]:src[5];\n        dst[3]=mix(dst[3],blendPix,(needBlend&&doLineBlend)?((haveShallowLine)?((haveSteepLine)?1.0/3.0:0.25):((haveSteepLine)?0.25:0.0)):0.0);\n        dst[12]=mix(dst[12],blendPix,(needBlend&&doLineBlend&&haveSteepLine)?0.25:0.0);\n        dst[13]=mix(dst[13],blendPix,(needBlend&&doLineBlend&&haveSteepLine)?0.75:0.0);\n        dst[14]=mix(dst[14],blendPix,(needBlend)?((doLineBlend)?((haveSteepLine)?1.0:((haveShallowLine)?0.75:0.50)):0.08677704501):0.0);\n        dst[15]=mix(dst[15],blendPix,(needBlend)?((doLineBlend)?1.0:0.6848532563):0.0);\n        dst[4]=mix(dst[4],blendPix,(needBlend)?((doLineBlend)?((haveShallowLine)?1.0:((haveSteepLine)?0.75:0.50)):0.08677704501):0.0);\n        dst[5]=mix(dst[5],blendPix,(needBlend&&doLineBlend&&haveShallowLine)?0.75:0.0);\n        dst[6]=mix(dst[6],blendPix,(needBlend&&doLineBlend&&haveShallowLine)?0.25:0.0);\n    }\n    vec3 res=mix(mix(mix(mix(dst[6],dst[7],step(0.25,f.x)),mix(dst[8],dst[9],step(0.75,f.x)),step(0.50,f.x)),mix(mix(dst[5],dst[0],step(0.25,f.x)),mix(dst[1],dst[10],step(0.75,f.x)),step(0.50,f.x)),step(0.25,f.y)),mix(mix(mix(dst[4],dst[3],step(0.25,f.x)),mix(dst[2],dst[11],step(0.75,f.x)),step(0.50,f.x)),mix(mix(dst[15],dst[14],step(0.25,f.x)),mix(dst[13],dst[12],step(0.75,f.x)),step(0.50,f.x)),step(0.75,f.y)),step(0.50,f.y));\n    return vec4(res, 1.0);\n}\nvec4 xbrSample() { return xbrSampleAt(v_TexCoord); }\n"
local var_0_1 = "uniform sampler2D u_Tex0;\nuniform float u_XbrEnabled;\nuniform vec2 u_TextureSize;\nvarying vec2 v_TexCoord;\n\nvec4 xbrSampleAt(vec2 uv) { return texture2D(u_Tex0, uv); }\nvec4 xbrSample() { return texture2D(u_Tex0, v_TexCoord); }\n"

local function var_0_2(arg_1_0, arg_1_1, arg_1_2)
	local var_1_0 = g_shaders.isXbrSupported() and var_0_0 or var_0_1

	g_shaders.createShaderWithHeader(arg_1_0, arg_1_1, arg_1_2, var_1_0)
end

function init()
	g_shaders.createShader("image_black_white", "/shaders/image_black-white_vertex", "/shaders/image_black-white_fragment")
	g_shaders.createShader("image_disabled", "/shaders/image_black-white_vertex", "/shaders/image-disabled")
	g_shaders.createShader("outfit_disable", "/shaders/outfit-disable_vertex", "/shaders/outfit-disable_fragment")
	var_0_2("map_default", "/shaders/map_default_vertex", "/shaders/map_default_fragment")
	g_shaders.setupMapShader("map_default")
	var_0_2("map_rainbow", "/shaders/map_rainbow_vertex", "/shaders/map_rainbow_fragment")
	g_shaders.addTexture("map_rainbow", "/images/shaders/rainbow.png")
	g_shaders.setupMapShader("map_rainbow")
	g_shaders.createOutfitShader("outfit_default", "/shaders/outfit_default_vertex", "/shaders/outfit_default_fragment")
	g_shaders.setupOutfitShader("outfit_default")
	g_shaders.createOutfitShader("outfit_rainbow", "/shaders/outfit_rainbow_vertex", "/shaders/outfit_rainbow_fragment")
	g_shaders.addTexture("outfit_rainbow", "/images/shaders/rainbow.png")
	g_shaders.setupOutfitShader("outfit_rainbow")
	g_shaders.createOutfitShader("outfit_black", "/shaders/outfit_black_vertex", "/shaders/outfit_black_fragment")
	g_shaders.addTexture("outfit_black", "/images/shaders/black.png")
	g_shaders.setupOutfitShader("outfit_black")
	g_shaders.createOutfitShader("outfit_frozen", "/shaders/outfit_frozen_vertex", "/shaders/outfit_frozen_fragment")
	g_shaders.setupOutfitShader("outfit_frozen")
	g_shaders.createShader("item_black", "/shaders/image_black-white_vertex", "/shaders/image_black_fragment")
	g_shaders.createShader("item_red", "/shaders/image_black-white_vertex", "/shaders/image_red_fragment")
	g_shaders.createShader("item_green", "/shaders/image_black-white_vertex", "/shaders/image_green_fragment")
	g_shaders.createShader("item_black_white", "/shaders/image_black-white_vertex", "/shaders/image_black_white_fragment")
	g_shaders.createShader("item_print_white", "/shaders/image_black-white_vertex", "/shaders/item_print_fragment")
	g_shaders.createShader("item_print_print_black_white", "/shaders/image_black-white_vertex", "/shaders/item_print_black_white_fragment.frag")
	g_shaders.createShader("text_golden_shadow_bold", "/shaders/text_golden_shadow_bold_vertex", "/shaders/text_golden_shadow_bold_fragment")
	g_shaders.createShader("text_golden_shadow_solid", "/shaders/text_golden_shadow_solid_vertex", "/shaders/text_golden_shadow_solid_fragment")
	g_shaders.createShader("text_staff", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_staff", "/images/shaders/gold-monochrome.png")
	g_shaders.createShader("text_blue", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_blue", "/images/shaders/blue-monochrome.png")
	g_shaders.createShader("text_coming", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_coming", "/images/shaders/gold-monochrome.png")
	g_shaders.createShader("text_green", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_green", "/images/shaders/green-monochrome.png")
	g_shaders.createShader("text_light_red", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_light_red", "/images/shaders/midred-monochrome.png")
	g_shaders.createShader("text_newbie", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_newbie", "/images/shaders/newbie-monochrome.png")
	g_shaders.createShader("text_wooden", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_wooden", "/images/shaders/wooden-monochrome.png")
	g_shaders.createShader("text_gold", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_gold", "/images/shaders/gold-monochrome2.png")
	g_shaders.createShader("text_platinum", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_platinum", "/images/shaders/platinum-monochrome.png")
	g_shaders.createShader("text_crystal", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_crystal", "/images/shaders/crystal-monochrome.png")
	g_shaders.createShader("text_terror", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_terror", "/images/shaders/terror-monochrome.png")
	g_shaders.createShader("text_champion", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_champion", "/images/shaders/champion-monochrome.png")
	g_shaders.createShader("text_exalted", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_exalted", "/images/shaders/exalted-monochrome.png")
	g_shaders.createShader("text_megalomaniac", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_megalomaniac", "/images/shaders/megalomaniac-monochrome.png")
	g_shaders.createShader("text_sanguinum", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_sanguinum", "/images/shaders/sanguinum-monochrome.png")
	g_shaders.createShader("text_warlord", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_warlord", "/images/shaders/warlord-monochrome.png")
	g_shaders.createShader("input_glow", "/shaders/input_glow_vertex", "/shaders/input_glow_fragment")
	var_0_2("heat_distortion", "shaders/map/heat_distortion_vertex", "shaders/map/heat_distortion_fragment")
	g_shaders.setupMapShader("heat_distortion")
	var_0_2("halloween_fog", "shaders/map/halloween_fog_vertex", "shaders/map/halloween_fog_fragment")
	g_shaders.addTexture("halloween_fog", "/images/shaders/fog_halloween.png")
	g_shaders.setupMapShader("halloween_fog", 0.4)
	var_0_2("poison_fog", "shaders/map/halloween_fog_vertex", "shaders/map/poison_fog_fragment")
	g_shaders.addTexture("poison_fog", "/images/shaders/fog_halloween.png")
	g_shaders.setupMapShader("poison_fog", 0.35)
	var_0_2("bg_fog", "shaders/map/halloween_fog_vertex", "shaders/map/bg_fog_fragment")
	g_shaders.addTexture("bg_fog", "/images/shaders/fog_halloween.png")
	var_0_2("winter_snow", "shaders/map/winter_vertex", "shaders/map/winter_fragment")
	g_shaders.addTexture("winter_snow", "/images/shaders/snow.png")
	g_shaders.setupMapShader("winter_snow", 0.7)
	var_0_2("winter_snow_heavy", "shaders/map/winter_vertex", "shaders/map/winter_fragment")
	g_shaders.addTexture("winter_snow_heavy", "/images/shaders/heavy_snow.png")
	g_shaders.setupMapShader("winter_snow_heavy")
	var_0_2("map_galaxy_nebula", "shaders/map/galaxy_nebula_vertex", "shaders/map/galaxy_nebula_fragment")
	g_shaders.addTexture("map_galaxy_nebula", "/images/shaders/fog_halloween.png")
	g_shaders.setupMapShader("map_galaxy_nebula", 0.8)
	var_0_2("light_snow", "/shaders/map_light_snow_fragment", "/shaders/map_light_snow_vertex")
	g_shaders.addTexture("light_snow", "/images/shaders/light_snow.png")
	g_shaders.setupMapShader("light_snow", 0.4)
	g_shaders.createFragmentShader("item_mirror", "shaders/item/item_mirror_fragment")
	g_shaders.createShader("item_outline", "shaders/item/item_outline_vertex", "shaders/item/item_outline_fragment")
	g_shaders.createShader("text_bronze", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_bronze", "/images/shaders/bronze.png")
	g_shaders.createShader("text_prata", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_prata", "/images/shaders/prata.png")
	g_shaders.createShader("text_gold2", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_gold2", "/images/shaders/gold2.png")
	g_shaders.createShader("text_crystal2", "/shaders/text_staff_vertex", "/shaders/text_staff_fragment")
	g_shaders.addTexture("text_crystal2", "/images/shaders/crystal.png")
	connect(g_game, {
		onChangeArea = onChangeArea,
		onGameEnd = onGameEnd
	})
	connect(LocalPlayer, {
		onPositionChange = onPositionChange
	})
end

function terminate()
	disconnect(g_game, {
		onChangeArea = onChangeArea,
		onGameEnd = onGameEnd
	})
	disconnect(LocalPlayer, {
		onPositionChange = onPositionChange
	})
end

function clearMapShader()
	local var_4_0 = m_interface.getMapPanel()

	if var_4_0 then
		Shaders.shader = "map_default"

		var_4_0:setShader("")
	end
end

function onChangeArea(arg_5_0, arg_5_1)
	if not m_settings.getOption("enableShaders") then
		return
	end
end

function onGameEnd()
	Shaders.shader = "map_default"
end

function onPositionChange(arg_7_0, arg_7_1, arg_7_2, arg_7_3)
	if not m_settings.getOption("enableShaders") then
		return
	end

	local var_7_0 = m_interface.getMapPanel()

	if not var_7_0 then
		return
	end

	arg_7_3 = arg_7_3 == nil and true or arg_7_3

	for iter_7_0 = 1, #Shaders.positions do
		local var_7_1 = Shaders.positions[iter_7_0]

		if arg_7_1.x >= var_7_1.fromPos.x and arg_7_1.y >= var_7_1.fromPos.y and arg_7_1.x <= var_7_1.toPos.x and arg_7_1.y <= var_7_1.toPos.y and arg_7_1.z == var_7_1.fromPos.z then
			if Shaders.shader ~= var_7_1.shader then
				Shaders.shader = var_7_1.shader

				var_7_0:setShader(Shaders.shader, arg_7_3 and true or var_7_1.useFade)
			end

			return
		end
	end

	if Shaders.shader ~= "map_default" then
		Shaders.shader = "map_default"

		var_7_0:setShader("", false, arg_7_3 and true or false)
	end
end
