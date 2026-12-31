// Dust in the air (SZSmallLife). You only see it where a light shines through it.
Shader "Deepwell/Dust"
{
    Properties { _MainTex ("Picture", 2D) = "white" {} }
    SubShader
    {
        Tags { "Queue" = "Transparent" "RenderType" = "Transparent" "IgnoreProjector" = "True" }
        ZWrite Off
        Cull Off

        CGPROGRAM
        #pragma surface surf Dust alpha:fade noshadow noambient
        sampler2D _MainTex;
        struct Input { float2 uv_MainTex; fixed4 color : COLOR; };

        // Lit from every side: a speck has no front.
        half4 LightingDust(SurfaceOutput s, half3 lightDir, half atten)
        {
            return half4(s.Albedo * _LightColor0.rgb * atten, s.Alpha);
        }

        void surf(Input IN, inout SurfaceOutput o)
        {
            fixed4 c = tex2D(_MainTex, IN.uv_MainTex) * IN.color;
            o.Albedo = c.rgb;
            o.Alpha = c.a;
        }
        ENDCG
    }
}
