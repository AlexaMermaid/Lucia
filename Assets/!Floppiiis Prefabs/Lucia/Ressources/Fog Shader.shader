Shader "Unlit/fog"
{
	Properties
	{
		_Range("Range", float) = 5
		_Color("Color", Color) = (1,1,1,1)
		[Toggle]
		_ObjectOrLocal("Object Or Local", int) = 0
		[Toggle]
		_RadialOrLinear("Radial Or Linear", int) = 0
		_FogFalloff("Fog Edge Falloff", float) = 10
		_FalloffMin("Distance Falloff Min Range", float) = 10
		_FalloffMax("Distance Falloff Max Range", float) = 40
		_Alpha("Alpha", Range(0,1)) = 1
	}
	SubShader
	{
        Tags {
            "Queue"="Transparent-1"
            "RenderType"="Transparent"
        }
		Blend SrcAlpha OneMinusSrcAlpha
		Cull Front ZWrite Off ZTest Always
		LOD 100

		Pass
		{
			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			
			#include "UnityCG.cginc"

			struct VertIn
			{
				float4 vertex : POSITION;
				float3 uv : TEXCOORD0;
			};

			struct VertOut
			{
				float4 vertex : SV_POSITION;
				float4 uv : TEXCOORD0;
				float3 posWorld : TEXCOORD1;
				float3 ray : TEXCOORD2;
				float3 viewDir : TEXCOORD3;
			};


			VertOut vert(VertIn v)
			{
				VertOut o;
				half index = v.vertex.z;
				o.vertex = UnityObjectToClipPos(v.vertex);
				float4 screenPos = ComputeGrabScreenPos(o.vertex);
				o.uv = screenPos;
				o.posWorld = mul(unity_ObjectToWorld, float4(0, 0, 0, 1)).xyz;
				o.ray = mul(UNITY_MATRIX_MV, v.vertex).xyz * float3(-1,-1,1);
				o.ray = lerp(o.ray, v.uv, v.uv.z != 0);
				o.viewDir = WorldSpaceViewDir(v.vertex);
			   
				return o;
			}

			sampler2D _MainTex;
			sampler2D_float _CameraDepthTexture;
			float _Range;

			float4 _Color;

			float _FalloffMin;
			float _FalloffMax;
			int _ObjectOrLocal;
			int _RadialOrLinear;

			float _FogFalloff;
			float _Alpha;

			half4 frag (VertOut i) : SV_Target
			{
				half4 col = tex2Dproj(_MainTex, i.uv);

				float rawDepth = DecodeFloatRG(tex2Dproj(_CameraDepthTexture, i.uv));
				float linearDepth = Linear01Depth(rawDepth);
				i.ray = i.ray * (_ProjectionParams.z / i.ray.z);
				float4 vpos = float4(i.ray * linearDepth, 1);
				float3 wpos = mul(unity_CameraToWorld, vpos).xyz;

				float distPixelToObject = distance(wpos, i.posWorld);
				float distCameraToObject = distance(_WorldSpaceCameraPos, i.posWorld);
				float distPixelToCamera = distance(_WorldSpaceCameraPos, wpos);
				float dist = distPixelToObject;
				float localDist = linearDepth*_ProjectionParams.z;
				localDist = lerp(localDist, distPixelToCamera, _RadialOrLinear);

				dist = lerp(localDist, dist, _ObjectOrLocal);
				dist = smoothstep(_Range - _FogFalloff, _Range, dist);
				dist *= smoothstep(_FalloffMax, _FalloffMin, distCameraToObject);
				dist *= _Alpha;
				return dist * _Color;
			}
			ENDCG
		}
	}
}