#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uResolution;
uniform vec2 uCenter;
uniform float uRadius;
uniform float uTime;
uniform float uAlpha;
uniform float uZoomGlow;

uniform sampler2D uEarthTex;

out vec4 fragColor;

// fp16/highp-safe hash (Dave Hoskins)
float hash21(vec2 p) {
  p = fract(p * vec2(0.1031, 0.1030));
  p += dot(p, p.yx + 33.33);
  return fract((p.x + p.y) * p.x);
}

float noise2(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  float a = hash21(i);
  float b = hash21(i + vec2(1.0, 0.0));
  float c = hash21(i + vec2(0.0, 1.0));
  float d = hash21(i + vec2(1.0, 1.0));
  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbmClouds(vec2 uv) {
  float v = 0.0;
  float amp = 0.52;
  for (int i = 0; i < 4; i++) {
    v += amp * noise2(uv);
    uv = uv * 2.07 + vec2(3.1, 1.7);
    amp *= 0.48;
  }
  return v;
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 p = (frag - uCenter) / max(uRadius, 1.0);
  float r2 = dot(p, p);
  float r = sqrt(r2);

  // Sun direction from upper-left front for heroic terminator contrast
  vec3 sunDir = normalize(vec3(-0.66, -0.30, 0.69));

  // Outer Rayleigh atmospheric corona + solar horizon bloom outside sphere
  if (r > 1.0) {
    float distOut = r - 1.0;
    if (distOut > 0.42) {
      fragColor = vec4(0.0);
      return;
    }
    vec2 rimDir = p / max(r, 0.0001);
    float sunSide = clamp(dot(vec3(rimDir, 0.25), sunDir) * 0.72 + 0.42, 0.08, 1.0);
    float corona = exp(-distOut * 9.5) * (0.68 + 0.32 * uZoomGlow);
    float innerLimb = exp(-distOut * 28.0) * 0.92;
    vec3 atmoCol = mix(vec3(0.02, 0.45, 0.78), vec3(0.32, 0.92, 1.0), sunSide);
    vec3 sunBloom = vec3(1.0, 0.92, 0.62) * pow(sunSide, 5.0) * exp(-distOut * 14.0) * 0.55;
    float alpha = clamp((corona * 0.65 + innerLimb) * sunSide, 0.0, 1.0) * uAlpha;
    vec3 col = (atmoCol * (corona + innerLimb) + sunBloom) * alpha;
    fragColor = vec4(col, alpha);
    return;
  }

  // Analytical 3D sphere surface normal
  float nz = sqrt(max(0.0, 1.0 - r2));
  vec3 N = vec3(p.x, p.y, nz);

  // Slight axial obliquity tilt (16 deg) for cinematic planetary framing
  float tilt = 0.28;
  float ct = cos(tilt);
  float st = sin(tilt);
  vec3 Nt = vec3(N.x * ct - N.y * st, N.x * st + N.y * ct, N.z);

  // Equirectangular spherical UV coordinates with smooth rotation
  float lon = atan(Nt.x, Nt.z) + uTime * 0.24 - 0.55;
  float lat = asin(clamp(Nt.y, -1.0, 1.0));
  vec2 uv = vec2(fract(lon / 6.2831853 + 0.5), clamp(lat / 3.14159265 + 0.5, 0.002, 0.998));

  vec3 tex = texture(uEarthTex, uv).rgb;

  // Classify ocean vs glowing TerraVein/city emission directly from Earth 3021 texture
  float isOcean = smoothstep(0.02, 0.16, tex.b - max(tex.r, tex.g) * 0.88);
  float cyanVeinMask = smoothstep(0.42, 0.78, tex.g * 0.55 + tex.b * 0.65 - tex.r * 0.45) *
                       smoothstep(0.35, 0.72, max(tex.g, tex.b));
  float goldCityMask = smoothstep(0.46, 0.82, tex.r * 0.65 + tex.g * 0.55 - tex.b * 0.48) *
                       (1.0 - isOcean * 0.7);
  float veinPulse = 0.72 + 0.28 * sin(uTime * 3.2 + lon * 3.0 - lat * 4.0);

  // Day/Night terminator & twilight scattering
  float ndl = dot(N, sunDir);
  float dayFactor = smoothstep(-0.14, 0.26, ndl);
  float twilight = exp(-pow((ndl + 0.02) * 5.2, 2.0));

  // Blinn-Phong specular reflection on sunlit oceans
  vec3 V = vec3(0.0, 0.0, 1.0);
  vec3 H = normalize(sunDir + V);
  float spec = pow(max(dot(N, H), 0.0), 42.0) * isOcean * max(dayFactor, 0.0) * 0.58;

  // Parallax wispy cloud layer rotating slightly faster than crust
  vec2 cloudUv = vec2(fract(uv.x + uTime * 0.014) * 6.5, uv.y * 3.8);
  float cloudRaw = fbmClouds(cloudUv);
  float cloudMask = smoothstep(0.54, 0.78, cloudRaw) * 0.58;
  float cloudShadow = smoothstep(0.54, 0.78, fbmClouds(cloudUv + vec2(0.04, 0.03))) * 0.22;

  // Combine sunlit surface + night side TerraVeins & futuristic mega-cities
  vec3 dayColor = tex * (0.28 + 0.92 * max(ndl, 0.0)) * (1.0 - cloudShadow);
  dayColor += vec3(0.75, 0.94, 1.0) * spec;
  dayColor += vec3(0.0, 0.85, 0.95) * cyanVeinMask * 0.26 * veinPulse;

  vec3 nightBase = tex * vec3(0.04, 0.07, 0.12);
  vec3 nightVeinGlow = vec3(0.05, 0.95, 1.0) * cyanVeinMask * (0.95 * veinPulse);
  vec3 nightCityGlow = vec3(1.0, 0.82, 0.34) * goldCityMask * (0.78 + 0.22 * veinPulse);
  vec3 nightColor = nightBase + nightVeinGlow + nightCityGlow;

  vec3 surface = mix(nightColor, dayColor, dayFactor);

  // Twilight atmospheric warmth along terminator
  surface += vec3(0.95, 0.44, 0.18) * twilight * 0.14;

  // Cloud layer lit by sun & subtly backlit on twilight edge
  vec3 cloudCol = mix(vec3(0.06, 0.12, 0.20), vec3(0.92, 0.97, 1.0), dayFactor * 0.92 + twilight * 0.25);
  surface = mix(surface, cloudCol, cloudMask);

  // Fresnel Rayleigh atmospheric scattering rim
  float fresnel = pow(1.0 - nz, 2.7);
  float sunLimb = clamp(ndl * 0.7 + 0.45, 0.15, 1.0);
  vec3 rayleigh = mix(vec3(0.04, 0.52, 0.88), vec3(0.40, 0.95, 1.0), sunLimb);
  surface += rayleigh * fresnel * (0.78 + 0.38 * uZoomGlow) * sunLimb;

  // Crisp antialiasing at r -> 1.0
  float edgeAA = smoothstep(1.0, 0.985, r);
  float outAlpha = edgeAA * uAlpha;
  fragColor = vec4(surface * outAlpha, outAlpha);
}
