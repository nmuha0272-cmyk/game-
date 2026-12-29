// Letters painted on walls (SZLevelBuilder.PaintedSign): you need light to
// read them, and walls hide them. Text has no "normals", so they're set here.
Shader "Deepwell/Sign"
{
    Properties
    {
        _MainTex ("Letters", 2D) = "white" {}
    }
    SubShader
    {
        Tags { "Queue" = "Transparent" "RenderType" = "Transparent" "IgnoreProjector" = "True" }
        ZWrite Off
        Cull Off
        Offset -1, -1

        CGPROGRAM
        #pragma surface surf Lambert alpha:fade vertex:vert
        #pragma target 3.0

        sampler2D _MainTex;

        struct Input
        {
            float2 uv_MainTex;
            float4 color : COLOR;
        };

        void vert(inout appdata_full v)
        {
            v.normal = float3(0, 0, -1);
        }

        void surf(Input IN, inout SurfaceOutput o)
        {
            o.Albedo = IN.color.rgb;
            o.Alpha = tex2D(_MainTex, IN.uv_MainTex).a * IN.color.a;
        }
        ENDCG
    }
}
