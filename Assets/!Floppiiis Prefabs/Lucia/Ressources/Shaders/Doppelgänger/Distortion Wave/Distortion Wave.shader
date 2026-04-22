// v 1.0
// Any questions? Feel free to ask here:
// https://discord.gg/V3RHup2
// Doppelgänger#8376
Shader "Doppels shaders/Distortion Wave 3D Sphere mesh"
{
	Properties
	{
		_dspow("Distortion power", range(0,1)) = 0.1
		_wamt("Waves Amount", range(1,100)) = 3
		_wpow("Waves Power", range(0,1)) = 0.05
		[Toggle]_shinm("Show In Mirror", int) = 0
		[Header (Particle System Renderer Custom Vertex Streams)]
		[Space]
		[Header (Position (POSITION.xyz))]
		[Header (Center (TEXCOORD0.xyz))]
		[Header (Normal (NORMAL.xyz))]
		[Header (Tangent (Tangent.xyzw))]
		[Header (Color (COLOR.xyzw))]
		[Space]
		[Toggle]__("Join my discord for more", int) = 0
	}
	SubShader
	{
		Tags {"RenderType"="Overlay" "Queue"="Overlay"}
		ZTest Always ZWrite Off Cull Front Blend SrcAlpha OneMinusSrcAlpha
		GrabPass { "_bt" }
		Pass
		{
			CGPROGRAM
			#pragma vertex whymyshader
			#pragma fragment isnotpink
			#include "UnityCG.cginc"

			struct inputs
			{
				float4 vertex : POSITION;
				float4 cen : TEXCOORD0;
				float4 vertexColor : COLOR;
				float4 tangent : TANGENT;
				float3 normal : NORMAL;
			};

			struct v2f
			{
				float4 vertex : SV_POSITION;
				float4 vertexColor : COLOR;
				float4 cen : TEXCOORD0;
				float4 grabuv : TEXCOORD1;
				float3 wTan : TEXCOORD2;
				float3 wNorm : TEXCOORD3;
				float3 wBiTan : TEXCOORD4;
				float3 oPos : TEXCOORD5;
				float3 pos : TEXCOORD6;
			};

			uniform sampler2D _bt;
			uniform float _dspow, _wamt, _wpow;
			uniform int _shinm;

			bool IsInMirror()
			{
				return unity_CameraProjection[2][0] != 0.f || unity_CameraProjection[2][1] != 0.f;
			}

			v2f whymyshader (inputs v)
			{
				v2f o;
				o.vertexColor = v.vertexColor;
				o.cen = mul(unity_ObjectToWorld, v.vertex - float4(v.cen.xyz, 0));
				o.pos = v.cen;
				o.wTan = UnityObjectToWorldDir(v.tangent);
				o.wNorm = UnityObjectToWorldNormal(v.normal);
				o.wBiTan = cross(o.wNorm, o.wTan) * v.tangent.w * unity_WorldTransformParams.w;
				o.oPos = v.vertex;
				o.vertex = UnityObjectToClipPos(v.vertex);
				o.grabuv = ComputeGrabScreenPos(o.vertex);
				return o;
			}
			
			fixed4 isnotpink (v2f i) : SV_Target
			{
				if (_shinm == 0) {if (IsInMirror()) discard;}
				float3x3 tanToWorld = float3x3(float3(i.wTan.x, i.wBiTan.x, i.wNorm.x), float3(i.wTan.y, i.wBiTan.y, i.wNorm.y), float3(i.wTan.z, i.wBiTan.z, i.wNorm.z));
				float3 worldViewDir = normalize(UnityWorldSpaceViewDir(mul(unity_ObjectToWorld, i.oPos).xyz));
				float3 tanViewDir = normalize(tanToWorld[0] * worldViewDir.x + tanToWorld[1] * worldViewDir.y  + tanToWorld[2] * worldViewDir.z);
				float vca = i.vertexColor.a;
				float waves = (1-sin(dot(worldViewDir, i.cen * _wamt))) * saturate(1 - smoothstep(0.0, 0.5, pow(saturate(dot(1.0 - abs(tanViewDir), float3(0.0, 0.0, 1.0))), (1.0 - 0.6) * 5.0)));
				float3 waveb = smoothstep(0, 0.2, pow(saturate(dot(1.0 - abs(tanViewDir), float3(0.0, 0.0, 1.0))), (1.0 - 0.7) * 5.0)) - smoothstep(0.11, 0.31, pow(saturate(dot(1.0 - abs(tanViewDir), float3(0.0, 0.0, 1.0))), (1.0 - 0.7) * 5.0));
				float3 col = tex2D(_bt, i.grabuv.xy/i.grabuv.w + waveb * vca * _dspow + waves * vca * _wpow * 1.0 / distance(_WorldSpaceCameraPos, i.pos));
				return float4(col,1);
			}
			ENDCG
		}
	}
}
