#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec4 uCrop;
uniform float uPhase;
uniform float uNight;
uniform float uWide;
uniform float uMargin;
uniform float uOpacity;
uniform float uStrength;
uniform vec3 uPaper;
uniform float uTheme;
uniform vec4 uFox;   // 眼睛 UV、局部单位对应的 UV
uniform vec4 uPose;  // 抬头角度、呼吸、近耳角度、闭眼程度
uniform float uGust;
uniform sampler2D uArt;
out vec4 fragColor;

float bell(vec2 v) {
  return exp(-dot(v,v));
}

vec2 pivot(vec2 p, vec2 joint, float angle) {
  float c = cos(angle), s = sin(angle);
  return joint + mat2(c,-s,s,c)*(p-joint);
}

// 逆向查找毛发在原画中的位置。鼻尖与眼睛刚性跟随头骨，前爪和坐骨固定。
vec2 foxSource(vec2 p, float t) {
  if (p.y > 116.0) {
    // 从尾根到尾尖逐渐放大、滞后，收住尾巴下方的苔石。
    float tip = 1.0-smoothstep(-46.0,74.0,p.x);
    float band = smoothstep(126.0,150.0,p.y)*(1.0-smoothstep(187.0,207.0,p.y));
    float sweep = pow(max(0.0,cos(3.0*t-0.65*tip-1.82)),6.0);
    float lift = tip*band*(6.5*sweep+1.1*sin(5.0*t-1.4*tip));
    return p+vec2(-0.65*lift,lift);
  }
  float chest = bell((p-vec2(15.0,58.0))/vec2(39.0,34.0));
  float neck = 1.0-smoothstep(20.0,60.0,p.y);
  vec2 q = p + uPose.y*vec2(0.9*chest,1.18*neck+1.35*chest);
  q = mix(q,pivot(q,vec2(12.0,31.0),uPose.x),neck);
  if (q.y < 20.0) {
    // 两耳在额顶交叠，分界沿近耳的内侧斜边走，远耳尖保持直立。
    float ear = smoothstep(13.0,24.0,q.x+0.52*q.y)*(1.0-smoothstep(-6.0,6.0,q.y));
    q = mix(q,pivot(q,vec2(18.0,3.0),uPose.z),ear);
    // 上睑落下时只收拢眼裂，保留眼尾、眉毛与吻部轮廓。
    float lid = q.y-0.12*q.x+0.035*q.x*q.x-0.9;
    float eye = (1.0-smoothstep(3.0,7.0,abs(q.x)))*(1.0-smoothstep(1.0,7.0,abs(lid)));
    q.y += 2.8*uPose.w*eye*clamp(1.25*lid,-1.0,1.0);
  } else {
    float pendant = bell((q-vec2(-11.0,54.0))/vec2(10.0,9.0));
    q.x += pendant*(0.85*sin(8.0*t-0.8)-uPose.x*10.0);
  }
  return q;
}

// 水面投影下的两组折线。相位整圈衔接，细亮边沿着宽光带漂移。
float caustic(vec2 p, float t) {
  vec2 q = p + 0.31 * sin(p.yx * 1.45 + vec2(t,-t)) + 0.18 * cos(p * 2.2 - t);
  float k = abs(sin(q.x + t) + cos(q.y - t) + 0.58 * sin(q.x + q.y * 1.3 - t));
  return 0.66 * exp(-k * 15.0) + 0.34 * exp(-k * 3.8);
}

void main() {
  vec2 screen = FlutterFragCoord().xy / uSize;
  vec2 uv = uCrop.xy + screen * uCrop.zw;
  float t = uPhase * 6.2831853;
  float x = uv.x;
  float y = uv.y;
  vec2 sampleUV = uv;
  vec3 foam = mix(vec3(1.0,1.0,0.96),vec3(0.42,0.91,1.0),uNight);
  vec3 blue = mix(vec3(0.03,0.48,0.65),vec3(0.03,0.37,0.62),uNight);
  float light;
  float shade;
  float mask = uMargin > 0.5
    ? 1.0 - smoothstep(0.035,0.19,min(screen.x,1.0-screen.x))
    : 1.0 - smoothstep(0.09,0.235,screen.y) + smoothstep(0.685,0.795,screen.y);
  // 潮汐沿用阅读实验室的水面折射与海床焦散。
  if (uTheme < 0.5) {
    if (uMargin > 0.5) {
      float glint = caustic(uv * vec2(23.0,32.0),t);
      light = 0.06 + glint * 0.46;
      shade = 0.06;
      sampleUV = uv + 0.0025 * vec2(sin(y*42.0+t),cos(x*26.0-t));
    } else if (screen.y < 0.5) {
      float wave = sin(x * 16.0 + t) + 0.52 * sin(x * 37.0 - t * 2.0);
      float surface = 1.0 - smoothstep(0.018,0.085,y);
      sampleUV += vec2(0.004 * sin(y * 128.0 + t + x * 9.0),0.003 * wave) * surface;
      float glints = caustic(vec2(x * 17.0 + y * 9.0,y * 146.0),t);
      float shaft = x + y * (0.95 + 0.17 * sin(t)) + wave * 0.014;
      float rays = 0.5 + 0.5 * sin(shaft * 37.0 + 2.3 * sin(shaft * 15.0 - t) + t);
      float sun = bell(vec2((shaft - 0.43 - 0.16 * sin(t)) * 2.8,y * 5.0));
      light = sun * (0.13 + 0.48 * rays * rays) + surface * glints * 0.83;
      shade = 0.12 * (1.0-rays) + 0.12 * surface;
    } else {
      vec2 center = mix(vec2(0.763,0.81),vec2(0.916,0.69),uWide);
      vec2 p = (uv-center)*vec2(1.0,mix(2.1,0.65,uWide));
      float jelly = bell(p / vec2(0.105,0.14));
      float pulse = sin(t * 2.0 - p.y * 5.0);
      float drift = sin(t + y * 19.0 + x * 4.0);
      sampleUV.x += 0.008 * drift * smoothstep(0.7,0.98,y) + jelly * (0.11 * pulse * p.x + 0.005 * sin(t));
      sampleUV.y += 0.006 * jelly * pulse + 0.0018 * sin(t + x * 21.0);
      float shoal = smoothstep(0.79,1.02,y + 0.096 * abs(x-0.5));
      float bands = caustic(vec2(x * 13.0 + y * 14.0,y * 65.0 + x * 5.0),t);
      light = jelly * (0.27 + 0.18 * pulse) + shoal * (0.08 + 0.78 * bands);
      shade = shoal * (0.12 + 0.10 * drift) + 0.07 * jelly;
    }
  } else if (uTheme > 5.5) {
    // 幽灯的 36 秒循环。按插画坐标取景，灯身绕悬点转，穗尾稍迟跟上。
    float edge = mix(0.72,0.32,uWide);
    mask = 1.0 - smoothstep(edge-0.065,edge,x);
    foam = vec3(1.0,0.68,0.20);
    blue = vec3(0.12,0.26,0.17);
    float flame = 0.54 + 0.26*sin(t*11.0) + 0.14*sin(t*23.0) + 0.06*cos(t*49.0);
    float lampX = mix(0.213,mix(0.079,0.092,uMargin),uWide);
    if (y > 0.5 && x >= 0.5) {
      vec2 p = (uv-uFox.xy)/uFox.zw;
      mask = (1.0-smoothstep(63.0,75.0,abs(p.x-4.0))) * smoothstep(-42.0,-30.0,p.y);
      vec2 q = foxSource(p,t);
      // 竖向单栏常裁去左边的灯，右侧枫叶也随翻页轻颤，避开狐背。
      if (uGust != 0.0) {
        float maple = smoothstep(53.0,74.0,p.x)*(1.0-smoothstep(12.0,32.0,abs(p.y-46.0)));
        q.y += 3.2*uGust*maple*(1.0-smoothstep(76.0,124.0,p.x));
        mask = max(mask,maple);
      }
      sampleUV = uFox.xy+q*uFox.zw;
      light = 0.55*bell((q-vec2(-12.0,52.0))/2.2)*pow(max(0.0,sin(t*8.0-0.8)),8.0);
      shade = 0.0;
    } else if (y < 0.5) {
      mask *= 1.0 - smoothstep(0.34,0.38,y);
      vec2 size = mix(vec2(390.0,844.0),vec2(1100.0,688.0),uWide);
      vec2 p = (uv-vec2(lampX,mix(0.023,0.075,uWide)))*size;
      float wind = sin(4.0*t) + 0.35*sin(7.0*t) + 1.7*uGust;
      float angle = 0.045*sin(6.0*t) + 0.012*wind + 0.018*uGust;
      float tail = clamp(p.y-126.0,0.0,60.0);
      vec2 swing = vec2(-p.y,p.x)*angle;
      swing.x -= tail * (0.072*sin(6.0*t-0.9)+0.032*sin(12.0*t)+0.09*uGust);
      // 灯穗细于灯身，取摆动前后的中线作遮罩，避免把两侧竹叶和下方萤点拉长。
      float radius = mix(31.0,12.0,smoothstep(100.0,143.0,p.y));
      float lamp = 1.0-smoothstep(radius,radius+32.0,abs(p.x+0.5*swing.x));
      lamp *= smoothstep(0.0,28.0,p.y)*(1.0-smoothstep(185.0,199.0,p.y));
      float leaf = smoothstep(0.0,0.12,y)*(1.0-smoothstep(0.15,0.26,y));
      vec2 sway = vec2(2.5*wind,3.2*sin(t*4.0-x*7.0)+sin(t*7.0+y*22.0))*leaf;
      sampleUV += mix(sway,swing,lamp)/size;
      vec2 bulb = p+swing-vec2(0.0,mix(83.0,92.0,uWide));
      light = (0.14+0.65*flame)*bell(bulb/22.0) + (0.04+0.23*flame)*bell(bulb/53.0);
      shade = 0.06*leaf*(0.5+0.5*sin(x*47.0+y*15.0+wind))*(1.0-lamp);
    } else {
      mask *= smoothstep(0.81,0.85,y)*(1.0-smoothstep(0.40,0.48,x));
      float hall = mix(0.15,lampX-0.012,uWide);
      float dx = (x-hall)*mix(9.0,19.0,uWide);
      float wave = sin(y*272.0+2.0*sin(x*37.0+t*4.0)+t*9.0);
      float pool = uWide*smoothstep(0.92,0.95,y);
      sampleUV.x += pool*(0.004*wave+0.002*sin(y*418.0-t*6.0));
      float windows = bell(vec2(dx,(y-mix(0.9,0.87,uWide))*54.0));
      light = windows*(0.10+0.16*sin(t*5.0+1.0)*0.5+0.10*flame)
            + pool*exp(-dx*dx)*(0.08+0.24*wave*wave);
      shade = 0.0;
      if (uWide < 0.5) {
        foam = mix(foam,vec3(0.78,0.87,0.76),smoothstep(0.91,0.94,y));
        light += 0.09*bell(vec2((x-0.19-0.08*sin(t*2.0))*4.0,(y-0.95)*36.0+0.5*sin(x*17.0+t*3.0)));
      }
    }
  } else {
    float drift = sin(13.0*x + 4.0*y + t);
    float fold = sin(25.0*y + 3.0*drift - t);
    float pool = smoothstep(0.76,0.94,y);
    float ripple = sin(y*155.0 + 2.0*drift + t*2.0);
    float shine = pow(max(0.0,ripple),6.0);
    light = 0.0;
    shade = 0.0;
    if (uTheme < 1.5) {
      // 山水：山腰雾带、湖面横向倒影。
      foam = vec3(0.84,1.0,0.97);
      blue = vec3(0.09,0.47,0.44);
      light = 0.26*bell(vec2(0.0,(y-0.105-0.032*drift-0.018*fold)*29.0))
            + pool*shine*0.32;
      shade = pool*(0.08+0.06*fold);
      sampleUV.x += pool*0.006*ripple;
    } else if (uTheme < 2.5) {
      // 星仪：两层不同速度的星云光带。
      float band = y < 0.5 ? 0.085 : 0.88;
      float veil = (y-band)*23.0 + 0.47*drift + 0.24*fold + 0.35*sin(7.0*x-t);
      foam = mix(vec3(0.61,0.71,1.0),vec3(1.0,0.75,0.48),0.5+0.5*fold);
      blue = vec3(0.34,0.18,0.72);
      light = exp(-veil*veil)*(0.19 + 0.11*fold);
      shade = exp(-abs(veil-0.6))*0.17;
    } else if (uTheme < 3.5) {
      // 花笺：透过枝叶的散景，池边微微折光。
      foam = vec3(1.0,0.89,0.68);
      blue = vec3(0.87,0.33,0.54);
      float petals = cos(47.0*x+2.0*fold+t)+cos(68.0*y+drift-t);
      light = smoothstep(1.05,1.92,petals)*0.36;
      shade = 0.11+0.08*drift;
      sampleUV.y += pool*0.0018*ripple;
    } else if (uTheme < 4.5) {
      // 铅印：暖色窗光与斜向移动的窗棂影。
      float ray = x-0.54*y+0.042*sin(t);
      float slat = smoothstep(-0.7,0.88,sin(ray*38.0)) * exp(-2.5*x*x);
      foam = vec3(1.0,0.81,0.43);
      blue = vec3(0.36,0.17,0.07);
      light = slat*(0.18+0.09*drift);
      shade = (1.0-slat)*(0.045+0.032*fold);
    } else {
      // 四时：风吹树影与荷塘水光。
      foam = vec3(1.0,0.90,0.64);
      blue = vec3(0.13,0.48,0.37);
      float leaves = sin(36.0*x+fold+t)*cos(59.0*y+drift+sin(22.0*x-t)) + 0.3*fold;
      light = 0.16*smoothstep(0.1,0.95,leaves)+pool*shine*0.21;
      shade = 0.105*smoothstep(0.1,0.95,-leaves);
      sampleUV += pool*vec2(0.003*ripple,0.0015*fold);
    }
  }

  vec4 art = texture(uArt,clamp(sampleUV,0.0,1.0));
  float r = length((screen-0.5)*uSize) / (min(uSize.x,uSize.y)*0.8);
  float opacity = uOpacity * (1.0-0.33*(1.0-uMargin)*max(0.0,1.0-r));
  vec3 color = uPaper*(1.0-art.a*opacity) + art.rgb*opacity;
  color = mix(color,blue,shade * mix(0.76,0.24,uNight));
  color = mix(color,foam,clamp(light * mix(0.89,0.21,uNight),0.0,1.0));
  mask *= uStrength;
  fragColor = vec4(color * mask, mask);
}
