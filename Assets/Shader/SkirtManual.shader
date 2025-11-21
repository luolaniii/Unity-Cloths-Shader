Shader "Custom/SkirtManual"
{
    Properties
    {
        _Albedo ("Albedo", 2D) = "white" {}
        _Albedo_Tilling ("Albedo Tiling", Float) = 1
        _Albedo_multi ("Albedo Multiplier", Float) = 1
        _Color ("Tint Color", Color) = (1,1,1,1)
        _Smoothness ("Smoothness", Float) = 0.5
        _Glitter_Tilling ("Glitter Tiling", Float) = 10
        _Random_Normal ("Random Normal Range", Float) = 0.1
        _Max_Shine ("Max Shine", Float) = 1
        _Reflection_Add ("Reflection Add",Float) = 0
        _Reflection_LOD ("Reflection LOD", Float) = 0
        _Reflection_Power ("Reflection Power",Float) = 1
    }

    SubShader
    {
        Tags
        {
            "RenderType"="Opaque"
            "Queue"="Geometry"
            "RenderPipeline"="UniversalRenderPipeline"
        }
        LOD 100

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode" = "UniversalForward" }

            Blend Off
            ZWrite On
            Cull Back
            
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fog
            #pragma multi_compile_instancing
            #pragma multi_compile_vertex_and_fragment_normal nolightmap nodynlightmap novertexlight nolppv noforwardadd

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/BRDF.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/SurfaceInput.hlsl"
            #include "Assets/Scripts/MainLight.hlsl"  
            #include "Assets/Scripts/GenerateNormalRandom.hlsl"

            TEXTURE2D(_Albedo);
            SAMPLER(sampler_Albedo);

            float4 _Color;
            float _Albedo_Tilling;
            float _Albedo_multi;
            float _Glitter_Tilling;
            float _Smoothness;
            float _Random_Normal;
            float _Max_Shine;
            float _Reflection_Add;
            float _Reflection_LOD;
            float _Reflection_Power;

            struct Attributes
            {
                float4 positionOS : POSITION;
                float2 uv : TEXCOORD0;
                float3 normalOS : NORMAL;
                float4 tangentOS : TANGENT;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 normalWS : TEXCOORD1;
                float3 tangentWS : TEXCOORD2;
                float3 bitangentWS : TEXCOORD3;
                float3 positionWS : TEXCOORD4;
                float3 viewDirWS : TEXCOORD5;
                UNITY_VERTEX_OUTPUT_STEREO
            };

            Varyings vert(Attributes IN)
            {
                Varyings OUT;
                UNITY_SETUP_INSTANCE_ID(IN);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(OUT);

                OUT.positionCS = TransformObjectToHClip(IN.positionOS.xyz);
                OUT.uv = IN.uv;
                OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS);
                OUT.tangentWS = TransformObjectToWorldDir(IN.tangentOS.xyz);
                OUT.bitangentWS = cross(OUT.normalWS, OUT.tangentWS) * IN.tangentOS.w; // tangentOS.w = ±1，记录切线空间手性
                OUT.positionWS = TransformObjectToWorld(IN.positionOS.xyz);
                OUT.viewDirWS = normalize(_WorldSpaceCameraPos.xyz - OUT.positionWS);
                return OUT;
            }

            float4 frag(Varyings IN) : SV_TARGET
            {
                float2 baseUV = IN.uv;
                float3 normalWS = SafeNormalize(IN.normalWS); // SafeNormalize：在向量长度很小时避免除零导致的 NaN
                float3 tangentWS = SafeNormalize(IN.tangentWS);
                float3 bitangentWS = SafeNormalize(IN.bitangentWS);
                float3x3 tangentToWorld = float3x3(tangentWS, bitangentWS, normalWS);  
                
                //随机法线
                float2 glitterUV = floor(_Glitter_Tilling*baseUV); // floor：对 UV 逐分量向下取整
                float3 randomNormal;
                GenerateNormalRandom_float(glitterUV, -_Random_Normal, _Random_Normal, randomNormal);
                float3 randomNormalWS = SafeNormalize(randomNormal);
                // 这是 “Reoriented Normal Mapping” 的经典做法。
            // 可以把第一条法线看成原始表面法线 a，第二条法线看成你想叠加的细节扰动 b。在默认情况下，两条法线都是单位向量，且通常都“朝上”（Z 分量为正）。
            // 把 XY 分量相加：a.xy + b.xy，意味着把细节的横向扰动叠加到原法线的横向分量上。
            // 把 Z 分量相乘：a.z * b.z，有点像“按比例缩放”原法线的垂直分量，然后乘上扰动的垂直分量，相当于保持向上的趋势：
            // 如果原法线的 Z 分量不够大（说明倾斜较大），乘后会更小，让结果受到扰动影响更大；
            // 如果原法线是正对着的（Z 接近 1），乘后基本沿用扰动法线的 Z 分量，保留了细节的“凸起”效果。
            // 最后归一化，保证再叠加后的向量仍然是单位长度。
            // 这么做能在局部坐标系里快速合并两条法线，既保持了方向的合理性，又能兼容各种倾斜角度，所以 Unity 的 Normal Blend 默认模式就用这套公式。
                float3 finalNormalWS =  normalize(float3(randomNormalWS.xy+normalWS.xy,randomNormalWS.z*normalWS.z));

                //主光源
                half3 mainDir, mainColor;
                half mainDist, mainShadow;
                MainLight_half(IN.positionWS, mainDir, mainColor, mainDist, mainShadow);
                float3 specular=float3(1,1,1);
                half3 outMainSpecular;
                DirectSpecular_half(specular,_Smoothness,mainDir,mainColor,finalNormalWS,IN.viewDirWS,outMainSpecular);

                //其他光源
                half3 outDiffuse,outSpecular;
                AdditionalLights_half(specular,_Smoothness,IN.positionWS,finalNormalWS,IN.viewDirWS,outDiffuse,outSpecular);

                //反射
                float3 reflection;
                float3 viewDir = normalize(IN.viewDirWS);
                float3 reflDir = reflect(-viewDir, finalNormalWS);   // 反射方向
                float4 reflSample = SAMPLE_TEXTURECUBE_LOD(unity_SpecCube0, samplerunity_SpecCube0,reflDir, _Reflection_LOD);
                reflection = DecodeHDREnvironment(reflSample, unity_SpecCube0_HDR)+_Reflection_Add;

                //Albedo
                float4 albedoSample = SAMPLE_TEXTURE2D(_Albedo, sampler_Albedo, baseUV * _Albedo_Tilling).rgba;
                float4 albedo = albedoSample.rgba*_Albedo_multi*_Color.rgba;

                //主光源加其他光源加反射光
                float3 finalLights=reflection+outSpecular+outMainSpecular;
                finalLights=pow(finalLights,_Reflection_Power);
                float3 MinShine=float3(0,0,0);
                finalLights=albedo.rgb*clamp(finalLights,MinShine,_Max_Shine);

                // Shader Graph 常量输出：Metallic=0、Smoothness=0.5、Emission=黑、AO=1
                float metallic = 0.0;
                float smoothness = 0.5;
                float3 emission = float3(0,0,0);
                float occlusion = 1.0;

                // BaseColor 对应 finalLights，按标准 PBR 公式拆分漫反射/镜面基础色
                float3 baseColor = finalLights;
                float3 F0 = float3(0.04,0.04,0.04);
                float3 diffuseColor = baseColor * (1.0 - metallic) * occlusion;
                float3 specColor = lerp(F0, baseColor, metallic);

                float3 finalColor = diffuseColor + emission;
                return float4(finalColor, 1.0);
            }
            ENDHLSL
        }
    }
    // FallBack "Universal Render Pipeline/Lit"
}