// The moon: its face, its lids, its band and its wrinkles.
// SKINNED
// Numbers: 0 uAt, 1 uLit, 2 uLids, 3 uWrinkle, 4 uGazeL, 5 uGazeR, 6 uSpin, 7
// uBand, 8 uBandWas, 9 uHurt, 10 uHurt2, 11 uVeil, 12 uTurn (3), 15 uUp (5),
// 20 uLow (5), 25 uGrown (24).
//// head
const vec4 uHole_[32] = vec4[](vec4(.0415, .6731, -2.7176, .52),
    vec4(-.7669, -1.7993, -2.0035, .42), vec4(-2.1631, .3489, -1.7434, .72),
    vec4(-2.3151, -1.1112, -1.1161, .62), vec4(-.6021, -2.6042, .8341, .22),
    vec4(-1.8517, -1.8046, 1.0745, .34), vec4(-2.477, -.3238, 1.2647, .32),
    vec4(-.9441, -2.0599, 1.6449, .13), vec4(1.6899, .6337, -2.1407, .44),
    vec4(1.223, -1.5898, -1.9537, .36), vec4(.5401, -2.4754, -1.1919, .7),
    vec4(2.5765, -.5946, -.921, .56), vec4(1.9936, -1.7501, .8959, .4),
    vec4(.6729, -2.5037, 1.0578, .34), vec4(2.4872, -.6769, 1.0934, .44),
    vec4(2.2345, .5288, 1.6023, .22), vec4(-.9721, 1.8469, -1.8665, .62),
    vec4(-.3299, 2.236, -1.6527, .44), vec4(-.9594, 2.5769, -.5284, .3),
    vec4(-1.8126, 2.105, -.3516, .46), vec4(-2.5067, .9698, .7848, .4),
    vec4(-.9775, 2.3808, 1.1029, .47), vec4(.0828, 2.4182, 1.409, .22),
    vec4(-2.1447, .7378, 1.6419, .15), vec4(.5077, 2.0308, -1.8596, .66),
    vec4(1.593, 1.4891, -1.7564, .6), vec4(1.324, 2.3789, -.6541, .42),
    vec4(.1952, 2.7214, -.6292, .6), vec4(2.1533, 1.7705, -.262, .4),
    vec4(.434, 2.7298, .4473, .26), vec4(2.4861, 1.0968, .6753, .26),
    vec4(1.0095, 2.4072, 1.0132, .34));
const vec4 uNear_[8] = vec4[](vec4(-1.3009, -.4722, -1.8951, 2.8828),
    vec4(-1.4687, -1.6981, 1.2046, 2.2816), vec4(1.5073, -1.0065, -1.5518, 3.0552),
    vec4(1.8471, -1.1005, 1.1623, 2.4447), vec4(-1.0185, 2.1912, -1.0998, 1.9577),
    vec4(-1.3865, 1.6267, 1.2347, 2.0942), vec4(.905, 2.155, -1.2249, 2.1752),
    vec4(1.5207, 2.0011, .4684, 1.8068));
const vec4 uCrack_[192] = vec4[](vec4(-.9824, 2.0672, 1.6129, .058),
    vec4(-1.049, 1.7937, 1.8768, .052), vec4(-1.049, 1.7937, 1.8768, .052),
    vec4(-1.2749, 1.6425, 1.8754, .046), vec4(-1.2749, 1.6425, 1.8754, .046),
    vec4(-1.2686, 1.6435, 1.8788, .04), vec4(-1.2686, 1.6435, 1.8788, .04),
    vec4(-1.5102, 1.3567, 1.9284, .034), vec4(-1.5102, 1.3567, 1.9284, .034),
    vec4(-1.6895, 1.3257, 1.7967, .028), vec4(-1.6895, 1.3257, 1.7967, .028),
    vec4(-1.7302, 1.1534, 1.8751, .022), vec4(1.1269, -1.9071, 1.7127, .058),
    vec4(1.1299, -1.9447, 1.6678, .052), vec4(1.1299, -1.9447, 1.6678, .052),
    vec4(1.6979, -1.5523, 1.596, .046), vec4(1.6979, -1.5523, 1.596, .046),
    vec4(1.718, -1.5424, 1.5841, .04), vec4(1.718, -1.5424, 1.5841, .04),
    vec4(1.8694, -1.4632, 1.4847, .034), vec4(1.8694, -1.4632, 1.4847, .034),
    vec4(2.0936, -1.1501, 1.4609, .028), vec4(2.0936, -1.1501, 1.4609, .028),
    vec4(2.2187, -1.093, 1.3125, .022), vec4(1.9487, -1.2709, 1.5581, .058),
    vec4(1.9285, -1.3629, 1.5044, .052), vec4(1.9285, -1.3629, 1.5044, .052),
    vec4(1.9476, -1.5558, 1.2753, .046), vec4(1.9476, -1.5558, 1.2753, .046),
    vec4(2.0912, -1.6884, .785, .04), vec4(2.0912, -1.6884, .785, .04),
    vec4(2.013, -1.8033, .7322, .034), vec4(2.013, -1.8033, .7322, .034),
    vec4(1.9391, -1.98, .3996, .028), vec4(1.9391, -1.98, .3996, .028),
    vec4(1.9478, -2.0107, -.0571, .022), vec4(-.4357, 2.1434, 1.7481, .058),
    vec4(-.3614, 2.3596, 1.4634, .052), vec4(-.3614, 2.3596, 1.4634, .052),
    vec4(-.5427, 2.4312, 1.2786, .046), vec4(-.5427, 2.4312, 1.2786, .046),
    vec4(-.5879, 2.5231, 1.0622, .04), vec4(-.5879, 2.5231, 1.0622, .04),
    vec4(-.3674, 2.61, .945, .034), vec4(-.3674, 2.61, .945, .034),
    vec4(-.3107, 2.6572, .8261, .028), vec4(-.3107, 2.6572, .8261, .028),
    vec4(-.434, 2.7298, .4473, .022), vec4(.5653, 2.6208, -.8074, .058),
    vec4(.6974, 2.6042, -.7562, .052), vec4(.6974, 2.6042, -.7562, .052),
    vec4(.7752, 2.3511, -1.3082, .046), vec4(.7752, 2.3511, -1.3082, .046),
    vec4(.9179, 2.4253, -1.0562, .04), vec4(.9179, 2.4253, -1.0562, .04),
    vec4(.9708, 2.115, -1.557, .034), vec4(.9708, 2.115, -1.557, .034),
    vec4(.974, 1.9626, -1.7434, .028), vec4(.974, 1.9626, -1.7434, .028),
    vec4(1.0238, 1.8494, -1.8361, .022), vec4(1.0238, 1.8494, -1.8361, .058),
    vec4(.9353, 1.7218, -2.0001, .052), vec4(.9353, 1.7218, -2.0001, .052),
    vec4(.8183, 1.4607, -2.2442, .046), vec4(.8183, 1.4607, -2.2442, .046),
    vec4(.6525, 1.1993, -2.4446, .04), vec4(.6525, 1.1993, -2.4446, .04),
    vec4(.5509, .8978, -2.5943, .034), vec4(.5509, .8978, -2.5943, .034),
    vec4(.4431, .7986, -2.6469, .028), vec4(.4431, .7986, -2.6469, .028),
    vec4(.2312, .3964, -2.7621, .022), vec4(-1.8521, -1.9021, -.8898, .058),
    vec4(-1.6195, -2.0851, -.9326, .052), vec4(-1.6195, -2.0851, -.9326, .052),
    vec4(-1.3708, -2.2002, -1.0583, .046), vec4(-1.3708, -2.2002, -1.0583, .046),
    vec4(-1.1587, -2.3656, -.9494, .04), vec4(-1.1587, -2.3656, -.9494, .04),
    vec4(-.7493, -2.37, -1.2891, .034), vec4(-.7493, -2.37, -1.2891, .034),
    vec4(-.611, -2.3479, -1.3979, .028), vec4(-.611, -2.3479, -1.3979, .028),
    vec4(-.3489, -2.1631, -1.7434, .022), vec4(2.7662, .3608, -.2404, .058),
    vec4(2.7783, .0203, -.347, .052), vec4(2.7783, .0203, -.347, .052),
    vec4(2.6434, -.1106, -.9166, .046), vec4(2.6434, -.1106, -.9166, .046),
    vec4(2.5478, -.2915, -1.1242, .04), vec4(2.5478, -.2915, -1.1242, .04),
    vec4(2.3531, -.2607, -1.4949, .034), vec4(2.3531, -.2607, -1.4949, .034),
    vec4(1.9422, -.4417, -1.9679, .028), vec4(1.9422, -.4417, -1.9679, .028),
    vec4(1.7865, -.4331, -2.1121, .022), vec4(.3981, 1.4409, 2.3675, .058),
    vec4(.6527, 1.7668, 2.0718, .052), vec4(.6527, 1.7668, 2.0718, .052),
    vec4(.8817, 1.6749, 2.0634, .046), vec4(.8817, 1.6749, 2.0634, .046),
    vec4(.9035, 1.9607, 1.7831, .04), vec4(.9035, 1.9607, 1.7831, .04),
    vec4(.8968, 2.2777, 1.3593, .034), vec4(.8968, 2.2777, 1.3593, .034),
    vec4(1.2822, 2.2669, 1.0281, .028), vec4(1.2822, 2.2669, 1.0281, .028),
    vec4(1.2959, 2.3356, .8399, .022), vec4(-2.1744, .535, 1.681, .058),
    vec4(-2.2906, .3807, 1.5647, .052), vec4(-2.2906, .3807, 1.5647, .052),
    vec4(-2.5289, -.063, 1.2003, .046), vec4(-2.5289, -.063, 1.2003, .046),
    vec4(-2.613, -.167, .9921, .04), vec4(-2.613, -.167, .9921, .04),
    vec4(-2.627, -.4119, .877, .034), vec4(-2.627, -.4119, .877, .034),
    vec4(-2.662, -.7461, .4439, .028), vec4(-2.662, -.7461, .4439, .028),
    vec4(-2.6423, -.8808, .2868, .022), vec4(-.3891, -2.3008, 1.5475, .058),
    vec4(-.5809, -2.2968, 1.4924, .052), vec4(-.5809, -2.2968, 1.4924, .052),
    vec4(-.9061, -2.4285, 1.059, .046), vec4(-.9061, -2.4285, 1.059, .046),
    vec4(-.9733, -2.5233, .7249, .04), vec4(-.9733, -2.5233, .7249, .04),
    vec4(-1.123, -2.5024, .5627, .034), vec4(-1.123, -2.5024, .5627, .034),
    vec4(-1.0466, -2.5936, .1333, .028), vec4(-1.0466, -2.5936, .1333, .028),
    vec4(-1.1508, -2.5438, -.2113, .022), vec4(2.2451, .3599, 1.634, .058),
    vec4(2.4147, .631, 1.2693, .052), vec4(2.4147, .631, 1.2693, .052),
    vec4(2.4066, .7515, 1.2179, .046), vec4(2.4066, .7515, 1.2179, .046),
    vec4(2.5511, .8752, .7523, .04), vec4(2.5511, .8752, .7523, .04),
    vec4(2.6666, .7713, .3663, .034), vec4(2.6666, .7713, .3663, .034),
    vec4(2.5791, 1.0793, .1528, .028), vec4(2.5791, 1.0793, .1528, .028),
    vec4(2.5949, 1.0026, -.3181, .022), vec4(-1.4194, 1.9204, 1.462, .058),
    vec4(-1.4688, 1.9568, 1.3615, .052), vec4(-1.4688, 1.9568, 1.3615, .052),
    vec4(-1.7949, 1.9063, .9921, .046), vec4(-1.7949, 1.9063, .9921, .046),
    vec4(-1.9314, 2.0069, .2864, .04), vec4(-1.9314, 2.0069, .2864, .04),
    vec4(-2.0874, 1.8608, .1425, .034), vec4(-2.0874, 1.8608, .1425, .034),
    vec4(-1.9909, 1.9687, .0263, .028), vec4(-1.9909, 1.9687, .0263, .028),
    vec4(-1.996, 1.8851, -.5499, .022), vec4(.8884, -2.3423, 1.2508, .058),
    vec4(1.0113, -2.3625, 1.1118, .052), vec4(1.0113, -2.3625, 1.1118, .052),
    vec4(1.3236, -2.3963, .5881, .046), vec4(1.3236, -2.3963, .5881, .046),
    vec4(1.3512, -2.4524, -.0023, .04), vec4(1.3512, -2.4524, -.0023, .04),
    vec4(1.4545, -2.3072, -.6332, .034), vec4(1.4545, -2.3072, -.6332, .034),
    vec4(1.5989, -2.1411, -.8363, .028), vec4(1.5989, -2.1411, -.8363, .028),
    vec4(1.4822, -2.0054, -1.2733, .022), vec4(-2.7539, .5007, -.0739, .058),
    vec4(-2.7339, .3462, -.4959, .052), vec4(-2.7339, .3462, -.4959, .052),
    vec4(-2.7174, .0834, -.6699, .046), vec4(-2.7174, .0834, -.6699, .046),
    vec4(-2.5477, -.0155, -1.1615, .04), vec4(-2.5477, -.0155, -1.1615, .04),
    vec4(-2.3375, .0126, -1.5415, .034), vec4(-2.3375, .0126, -1.5415, .034),
    vec4(-1.9427, -.1523, -2.0106, .028), vec4(-1.9427, -.1523, -2.0106, .028),
    vec4(-1.8045, -.1592, -2.1351, .022), vec4(.9756, 2.195, -1.4388, .058),
    vec4(1.2398, 2.1853, -1.2358, .052), vec4(1.2398, 2.1853, -1.2358, .052),
    vec4(1.2752, 1.887, -1.6288, .046), vec4(1.2752, 1.887, -1.6288, .046),
    vec4(1.4585, 1.7069, -1.6731, .04), vec4(1.4585, 1.7069, -1.6731, .04),
    vec4(1.593, 1.6063, -1.6499, .034), vec4(1.593, 1.6063, -1.6499, .034),
    vec4(1.4379, 1.188, -2.0883, .028), vec4(1.4379, 1.188, -2.0883, .028),
    vec4(1.4394, 1.0281, -2.1705, .022));
const vec4 uReach_[16] = vec4[](vec4(-1.3581, 1.5621, 1.85, .9427),
    vec4(1.6969, -1.5255, 1.551, .9884), vec4(1.9779, -1.6719, .9078, 1.2931),
    vec4(-.4342, 2.503, 1.1122, 1.0005), vec4(.855, 2.2822, -1.2905, .9866),
    vec4(.6713, 1.2002, -2.3715, 1.2661), vec4(-1.1016, -2.2336, -1.1573, 1.2266),
    vec4(2.4235, -.1867, -1.1712, 1.4327), vec4(.9106, 1.9725, 1.6516, 1.2985),
    vec4(-2.5216, -.1967, 1.0103, 1.3215), vec4(-.9, -2.4612, .7734, 1.2895),
    vec4(2.5064, .7983, .7361, 1.3474), vec4(-1.8302, 1.9337, .5441, 1.3776),
    vec4(1.3208, -2.3055, .0361, 1.6231), vec4(-2.4264, .0742, -1.164, 1.4855),
    vec4(1.3686, 1.6975, -1.6801, 1.1028));
#define uAt NUMBER(0)
#define uLit NUMBER(1)
#define uLids NUMBER(2)
#define uWrinkle NUMBER(3)
#define uGazeL NUMBER(4)
#define uGazeR NUMBER(5)
#define uSpin NUMBER(6)
#define uBand NUMBER(7)
#define uBandWas NUMBER(8)
#define uHurt NUMBER(9)
#define uHurt2 NUMBER(10)
#define uVeil NUMBER(11)
#define uTurn mat3(NUMBER(12).xyz, NUMBER(13).xyz, NUMBER(14).xyz)
#define uUp(i) NUMBER(15 + (i)).xy
#define uLow(i) NUMBER(20 + (i)).xy
#define uGrown(i) NUMBER(25 + (i)/4)[(i)%4]
const vec3 INKED = vec3(.105, .035, .19);

vec2 onFace(vec3 d) {
  float a = acos(clamp(d.z, -1., 1.));
  return d.xy/max(length(d.xy), 1e-5)*a*2.8;
}

vec2 led(vec2 a, vec2 b, vec2 c, vec2 d, vec2 e, float u) {
  float t = clamp(u, 0., .99999)*3., f = fract(t), g = 1. - f;
  if (t < 1.) return a*g*g + b*f*(2. - 1.5*f) + c*.5*f*f;
  if (t < 2.) return b*.5*g*g + c*(.5 + f*g) + d*.5*f*f;
  return c*.5*g*g + d*g*(2. - 1.5*g) + e*f*f;
}

vec2 upper(float u) {
  return led(uUp(0), uUp(1), uUp(2), uUp(3), uUp(4), u);
}

vec2 lower(float u) {
  return led(uLow(0), uLow(1), uLow(2), uLow(3), uLow(4), u);
}

float slab(vec2 p, vec2 h, float r) {
  vec2 q = abs(p) - h + r;
  return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r;
}

struct Stuff {
  vec3 a, b, c, d;
};

const Stuff STONE = Stuff(vec3(.36, .255, .7),
    vec3(.63, .54, .95), vec3(.93, .885, 1.), vec3(1., .988, .925)),
    COLD = Stuff(vec3(.085, .062, .215), vec3(.15, .12, .315),
    vec3(.235, .2, .43), vec3(.36, .325, .56));
const Stuff GOLD = Stuff(vec3(.62, .3, .16),
    vec3(.86, .5, .16), vec3(1., .74, .22), vec3(1., .93, .56)),
    DIMGOLD = Stuff(vec3(.2, .1, .17), vec3(.33, .19, .2),
    vec3(.5, .32, .22), vec3(.7, .5, .3));
const Stuff MOSS = Stuff(vec3(.12, .19, .3),
    vec3(.2, .31, .34), vec3(.36, .47, .34), vec3(.56, .62, .36)),
    DIMMOSS = Stuff(vec3(.045, .07, .16), vec3(.065, .105, .19),
    vec3(.1, .155, .22), vec3(.15, .22, .25));
const Stuff CLOTH = Stuff(vec3(.55, .4, .66),
    vec3(.8, .66, .86), vec3(1., .9, .9), vec3(1., .97, .9)),
    DIMCLOTH = Stuff(vec3(.15, .11, .27), vec3(.23, .18, .37),
    vec3(.35, .29, .48), vec3(.5, .44, .6));
const Stuff BRUISE = Stuff(vec3(.3, .14, .46),
    vec3(.46, .27, .62), vec3(.66, .45, .78), vec3(.8, .62, .86)),
    DIMBRUISE = Stuff(vec3(.09, .045, .2), vec3(.14, .08, .28),
    vec3(.21, .13, .37), vec3(.3, .21, .46));
const Stuff PLASTER = Stuff(vec3(.58, .38, .42),
    vec3(.8, .6, .46), vec3(.96, .8, .54), vec3(1., .91, .7)),
    DIMPLASTER = Stuff(vec3(.17, .1, .19), vec3(.26, .17, .24),
    vec3(.38, .28, .31), vec3(.52, .42, .42));
const Stuff BOOT = Stuff(vec3(.24, .08, .2),
    vec3(.4, .15, .22), vec3(.6, .27, .24), vec3(.8, .45, .3)),
    DIMBOOT = Stuff(vec3(.09, .035, .14), vec3(.15, .06, .17),
    vec3(.23, .11, .2), vec3(.33, .18, .24)),
    SOLE = Stuff(vec3(.12, .05, .18), vec3(.19, .09, .24),
    vec3(.3, .17, .32), vec3(.44, .28, .4)),
    DIMSOLE = Stuff(vec3(.05, .02, .1), vec3(.08, .04, .14),
    vec3(.12, .07, .19), vec3(.18, .11, .25));
const Stuff TONGUE = Stuff(vec3(.38, .1, .42),
    vec3(.6, .22, .56), vec3(.86, .42, .7), vec3(1., .72, .84)),
    DIMTONGUE = Stuff(vec3(.11, .03, .18), vec3(.18, .06, .25),
    vec3(.27, .12, .33), vec3(.38, .2, .42));
bool gCloth = false;
Stuff bright = STONE, dim = COLD;
float gFlat = 0.;
vec3 gHue = vec3(0.);
bool gBare = false;
float gCarve = .55;

/**The night Nox has wrapped him in is a window : the stars in it stand still,
    however he turns.*/vec3 veiled(Surf s, vec3 col) {
  vec3 V = normalize(uCam.xyz - uAt.xyz), X = normalize(cross(vec3(0., 1., 0.), V)),
      Y = cross(V, X), r = s.P - uAt.xyz;
  vec2 q = vec2(dot(r, X), dot(r, Y));
  float n = vn3(r*1.3 + vec3(0., -uVeil.y*.5, 0.)),
      e = 1.12 - uVeil.x*1.3 + .22*(n - .5) - (.5 + .5*dot(normalize(r), Y))*.9,
      g = max(grad(e), 1e-3), k = uVeil.x >= .995 ? 1. : fill(e, g);
  if (k <= 0.) return col;
  vec3 c = vec3(.045, .022, .115);
  float w = vn(q*.9 + vec2(uVeil.y*.06, 0.))*2.4 + vn(q*2.1 - uVeil.y*.05);
  c = mix(c, vec3(.115, .07, .27), engrave(w, grad(w), .22, uPrint.x*2.2));
  for (int i = 0; i < 3; i++) {
    float z = i == 0 ? 1.15 : i == 1 ? 2.1 : 3.4;
    vec2 p = q*z + vec2(uVeil.y*.05*float(i + 1), float(i)*7.), b = floor(p);
    vec4 o = h4(b + float(i)*31.);
    if (o.w > (i == 0 ? .45 : .55)) continue;
    vec2 l = p - b - .5 - (o.xy - .5)*.6;
    float big = (i == 0 ? .34 : i == 1 ? .2
        : .085)*(.6 + .4*sin(uVeil.y*(1.5 + o.z*2.) + o.x*40.));
    c = mix(c, i == 1 ? vec3(.8, .7, 1.) : vec3(1., .97, .86),
        fill(i == 2 ? length(l) - big*.6 : starf(l, 4., big, .3), grad(p.x)));
  }
  c = mix(c, vec3(.52, .36, .98), s.line*.85);
  float rim = dot(s.N, s.V);
  c = mix(c, vec3(.6, .44, 1.), fill(rim - .2, max(grad(rim), 1e-3))*.9);
  if (gBare) c = gHue;
  return mix(mix(col, vec3(.74, .58, 1.), clamp(1.6 - abs(e)/g, 0., 1.)*step(uVeil.x, .99)),
      c, k);
}

vec3 layers(Surf s, Stuff q, float t) {
  float p = clamp(t*3., 0., 2.999), i = floor(p), a = smoothstep(0., .86, p - i),
      e = engrave(s.h, s.dh, a, uPrint.x);
  gInk = max(e*.7, s.line);
  return mix(i < .5 ? q.a : i < 1.5 ? q.b : q.c, i < .5 ? q.b : i < 1.5 ? q.c : q.d, e);
}

vec3 moonlit(Surf s) {
  vec3 L = normalize(s.V*.6 + vec3(-.42*sign(-uSun.x), .64, .05)),
      ball = normalize(s.P - uAt.xyz);
  float nl = dot(s.N, L);
  float e = dot(normalize(ball + s.N*gCarve), uLit.xyz) - uLit.w, g = max(grad(e), 2e-3),
      k = clamp(e/g + .5, 0., 1.), near = max(e, 0.);
  vec3 col = vec3(0.);
  float black = 0., rimmed = 0., hem = 0.;
  if (uVeil.z > .5) {
    vec3 V = normalize(uCam.xyz - uAt.xyz), X = normalize(cross(vec3(0., 1., 0.), V)),
        r = s.P - uAt.xyz;
    float b = length(vec2(dot(r, X), dot(r, cross(V, X))) - vec2(.92, -.39)*uVeil.w*6.3)
        - 3.08, gb = max(grad(b), 1e-3), rim = dot(s.N, s.V);
    black = fill(b, gb);
    hem = clamp(1.8 - abs(b)/gb, 0., 1.)*step(.004, abs(uVeil.w));
    rimmed = fill(rim - .17, max(grad(rim), 1e-3));
    k *= 1. - black;
  }
  if (k > 0.) {
    vec3 c = layers(s, bright, nl*.66 + .44 - s.dark*.46 - s.tone*.24 - .34*exp(-near*7.));
    c = mix(c, mix(bright.a*vec3(.44, .36, .62), bright.b*.8, s.soft), s.line);
    c = mix(c, vec3(1., 1., .97), s.shine);
    col = c*k;
  }
  if (k < 1.) {
    vec3 c = layers(s, dim, nl*.62 + .3 - s.dark*.4 - s.tone*.2);
    c = mix(c, dim.a*mix(.45, .9, s.soft), s.line);
    c = mix(c, mix(dim.d, vec3(.8, .76, .98), .4), s.shine*.8);
    c = mix(c, mix(c*vec3(.42, .34, .5), vec3(1., .97, .86), rimmed), black);
    col += c*(1. - k);
  }
  if (gFlat > 0.)
    col = mix(col, mix(gHue*vec3(.6, .54, .8) + vec3(0., 0., .05),
        gHue, gBare ? max(k, black) : k), gFlat);
  col = mix(col, vec3(1., .97, .86), hem);
  return mix(col, vec3(1., .8, .42), clamp(1.3 - abs(e)/g,
      0., 1.)*step(-.98, uLit.w)*(1. - gFlat)*(1. - black)*.9);
}

//// detail
// For SKINNED shapes.
vec3 d = normalize(vQ);
vec2 f = onFace(d);
float ax = abs(f.x), px = s.px;
s.self = 1.;
bool mossy = false;
mat3 back = transpose(uTurn);
vec3 eyeward = back*s.V;
if (id == 0) {
  {
    vec3 n = vec3(0.), p = d*2.8;
    for (int j = 0; j < 8; j++) {
      vec4 h_ = uNear_[j];
      vec3 far = p - h_.xyz;
      if (dot(far, far) < h_.w*h_.w)
        for (int i = j*4; i < (j + 1)*4; i++) {
          vec4 c = uHole_[i];
          vec3 w = p - c.xyz;
          float q = dot(w, w);
          if (q > 3.24*c.w*c.w) continue;
          float l = sqrt(q), t = l/c.w, z = (t - 1.05)/.2,
              sl = (t < 1. ? .62*t*t : 0.) - .55*exp(-z*z)*z;
          vec3 o = normalize(w - d*dot(w, d) + 1e-5);
          n -= o*sl;
          if (t > 1.3) continue;
          float e = l - c.w, g = max(grad(l), px*.5), lee = dot(uTurn*o, s.L);
          s.line = max(s.line, stroke(e, g, .5 + 1.3*sat(.2 - lee))*.95);
          s.shine = max(s.shine, stroke(e - g*2.8, g, 1.5*sat(lee))*step(.15, lee));
          s.line = max(s.line, stroke(l - c.w*.52, g, .55)*step(.3, lee)*.8);
        }
    }
    s.N = normalize(s.N + uTurn*n);
  }
  {
    vec3 q = d*7.28, b = floor(q);
    vec4 o = h4(vec2(b.x + b.z*31., b.y - b.z*17.));
    float e = length(q - b - .5 - (o.xyz - .5)*.5)/2.6 - .014 - .045*o.x*o.x;
    if (o.w > .7 && length(f + vec2(0., .3)) > 2.55)
      s.line = max(s.line, fill(e, max(px*1.1, 1e-4))*.75*sat(1.8 - px*26.));
  }
  if (d.z > .1) {
    for (int i = 0; i < 2; i++) {
      float y0 = 1.5 + .17*float(i), w = (i == 0 ? 1.15 : .8)*uWrinkle.x,
          y = f.y - y0 + .05*cos(f.x*3.6 + float(i)*2.) + f.x*f.x*.05;
      s.line = max(s.line, fill(abs(y) - .02*sat((w - ax)*4.),
          grad(f.y))*step(ax, w)*step(.02, uWrinkle.x));
    }
    s.line = max(s.line, cut(seg(vec2(ax, f.y),
        vec2(.1, .86), vec2(.125, .86 + .46*uWrinkle.y)) - .022*uWrinkle.y)*step(.03,
        uWrinkle.y));
    for (int i = 0; i < 3; i++) {
      float a = (float(i) - 1.)*.42;
      vec2 o = vec2(1.8, .14 - .06), r = vec2(cos(a), sin(a));
      s.line = max(s.line, cut(seg(vec2(ax, f.y), o + r*.02, o + r*(.02 + .4*uWrinkle.z))
          - .022*uWrinkle.z)*step(.03, uWrinkle.z));
    }
    vec2 a = vec2(.6, -.66), b = vec2(max(uUp(0).x, -uUp(4).x) + .16,
        .5*(uUp(0).y + uUp(4).y) + .02), p = vec2(ax, f.y) - a, e = b - a;
    float t = sat(dot(p, e)/dot(e, e));
    p += vec2(-e.y, e.x)*.2*sin(t*PI);
    s.line = max(s.line, cut(length(p - e*t) - .03*sin(PI*clamp(t*.94 + .05, 0., 1.)))*.9);
  }
  {
    float n = 1.06*vn3(d*4.3 + 3.) + .34*vn3(d*11.) + .15*vn3(d*31.),
        under = abs(dot(d, vec3(0., .76022, -.64966))),
        w = 1.33 - .34*smoothstep(.2, .085, under) - .1*smoothstep(.2, -.8, d.z)
        + .7*smoothstep(2.6, 1.9, length(f + vec2(0., .2))), e = w - n,
        g = max(grad(n), 1e-3);
    if (e < g*3.) {
      float k = fill(e, g);
      paint(s, vec3(.7059, .6627, .2353), vec3(.2471, .3569, .2902), k);
      s.line = max(s.line*(1. - k), clamp(1.6 - abs(e)/g, 0., 1.));
      s.shine *= 1. - k;
      if (k > .5) {
        mossy = true;
        s.tone += .35*step(.5, vn3(d*46.));
      }
    }
  }
  {
    float c = 9., hot = 0.;
    vec3 p = d*2.8;
    for (int j = 0; j < 16; j++) {
      vec4 o = uReach_[j];
      vec3 far = p - o.xyz;
      if (dot(far, far) < o.w*o.w)
        for (int i = j*6; i < (j + 1)*6; i++) {
          float w = uGrown(i);
          if (w <= 0.) break;
          vec4 a = uCrack_[i*2], b = uCrack_[i*2 + 1];
          vec3 q = p - a.xyz, e = (b.xyz - a.xyz)*min(w, 1.);
          float t = sat(dot(q, e)/max(dot(e, e), 1e-5)),
              l = length(q - e*t) - mix(a.w, b.w, t*w)*(w > 1. ? 1.5 : .72);
          if (l < c) {
            c = l;
            hot = step(1.001, w);
          }
        }
    }
    if (c < .2) {
      float g = max(px*1.1, 1e-4), k = fill(c, g);
      s.line = max(s.line*(1. - k), stroke(c - g*.6, g, 1.1));
      s.shine = mix(s.shine, fill(c + .018, g)*.9, k);
      s.spec = mix(s.spec, vec3(1., .96, .74), k);
      if (k > .5) {
        s.lit = vec3(.9647, .7255, .1804);
        s.shade = vec3(.6588, .3294, .1725);
        s.tone = s.dark = 0.;
        gFlat = 1.;
        gHue = vec3(1., .74, .24);
        if (s.shine > .5 || hot > .5) gHue = vec3(1., .97, .78);
      }
    }
  }
}
if (id == 1 || id == 2) {
  if (id == 2)
    s.line = max(s.line, cut(length(vec2(ax - .4 - (f.y + .72)*.3, (f.y + .76)*1.5))
        - .085));
  if (id == 1) {
    float e = length(vec2(f.x, f.y + .46)) - .34;
    s.tone += .25*sat(-e*4.);
  }
}
if (id == 7 || id == 8) {
  float e = vX.w, b = vX.z, w = cos(b), open_ = id == 7
      ? uLids.x - uLids.z : uLids.y - uLids.w;
  s.line = max(s.line, max(pen(e - .66, 1.3)*sat(w*3. - .4),
      cut(e - .13*sat(1. - open_*5.)*sat(w*4.))));
  float t = b/1.5708*4.4, n = floor(t + .5), l = .15 + .05*h1(vec2(n, 3.));
  s.line = max(s.line, fill(abs(t - n) - .1*(1. - sat(e/l)),
      grad(t))*step(e, l)*step(abs(n), 3.5));
}
if (id == 9 || id == 10) {
  float e = vX.w, w = cos(vX.z);
  s.line = max(s.line, max(pen(e - .3, .9)*sat(w*4. - 1.4),
      pen(e - .74, 1.2)*sat(w*4. - .8)));
  s.tone += .18*sat(1. - abs(e - .62)*4.);
}
if (id == 11 || id == 12) {
  gCarve = .12;
  float t = vX.z, w = vX.w, k = t*17. - (w - 1.2)*1.4, n = floor(k),
      r = h1(vec2(n, float(id))), hang = 2.02
      + .42*r + .3*(1. - abs(fract(k) - .5)*2.) - .5*smoothstep(.75, 1., t), e = w - hang;
  float g = max(grad(w), 1e-3), m_ = fill(e, g);
  paint(s, vec3(.7059, .6627, .2353), vec3(.2471, .3569, .2902), m_);
  s.line = max(s.line*(1. - m_), clamp(1.8 - abs(e)/g, 0., 1.));
  if (m_ > .5) {
    mossy = true;
    s.tone += .3*sat((w - 1.2)*1.2);
    float q = t*40. - (w - 1.2)*3.4, c = floor(q + .5);
    s.line = max(s.line, fill(abs(q - c) - .13*sat(1.
        - abs(w - 1. - (h1(vec2(c, 5.)) - .5)*1.8)*1.5),
        grad(q))*sat(1.6 - grad(q)*2.2)*.85);
  }
}
if (id == 13 || id == 14) {
  float shut_ = id == 13 ? PI - vX.w : vX.w;
  s.line = max(s.line, fill(shut_ - .62, max(grad(vX.w), 1e-3)));
  s.tone += .3*sat(1.3 - shut_);
  float k = vX.z*9., n = floor(k + .5), r = h1(vec2(n, float(id)));
  s.line = max(s.line, fill(abs(k - n) - .055*sat(1. - abs(vX.w - 1.62 - (r - .5)*.8)*2.2),
      grad(k))*.7*step(.14, vX.z)*step(vX.z, .86)*step(.45, r));
}
if (id == 5 || id == 6) {
  bool l = id == 5;
  vec4 gz = l ? uGazeL : uGazeR;
  vec3 e = normalize(vQ - (l ? vec3(.85266, .11937, 2.28305)
      : vec3(-.85266, .11937, 2.28305))), w =
      e*(l ? mat3(vec3(.98986, 0., -.14202),
      vec3(-.00282, .9998, -.01968), vec3(.14199, .01988, .98967))
      : mat3(vec3(.98986, 0., .14202), vec3(.00282, .9998, -.01968),
      vec3(-.14199, .01988, .98967)));
  float a = acos(clamp(dot(e, gz.xyz), -1., 1.))*.63, ir = .31*gz.w, pu = .165*gz.w;
  s.lit = vec3(1., .995, .96);
  s.shade = vec3(.8, .76, .97);
  s.line = 0.;
  vec3 c = s.lit;
  float lidded = atan(w.y, w.z) - (l ? uLids.x : uLids.y) + .2;
  c = mix(c, vec3(.72, .66, .95), cut(-lidded));
  vec3 u = normalize(cross(abs(gz.y) > .9 ? vec3(1, 0, 0) : vec3(0, 1, 0), gz.xyz)),
      v = cross(gz.xyz, u);
  float an = atan(dot(e, v), dot(e, u));
  if (uSpin.x < .99) {
    vec3 q = mix(vec3(.96, .62, .16), vec3(1., .84, .36), step(0., dot(e, v)*-1.));
    q = mix(q, INKED, bars(an/TAU*26., .34)*step(pu, a)*sat(1.7 - px*30.));
    q = mix(q, INKED, cut(a - pu));
    q = mix(q, INKED, pen(a - ir, 1.5));
    c = mix(c, q, cut(a - ir - .012)*(1. - step(.5, uSpin.x)));
  }
  if (uSpin.x > .5) {
    float r = a/.13 - (an + uSpin.y*(l ? 1. : -1.))/TAU, ed = abs(fract(r) - .5) - .24;
    c = mix(c, INKED, fill(ed, max(a/.13 > .2 ? grad(a/.13)*1.3 : 1., 1e-3))*cut(a - .5));
  }
  vec3 H = normalize(s.V + vec3(-.42*sign(-uSun.x), .64, .05)*.55);
  float hl = acos(clamp(dot(s.N, H), -1., 1.))*.63;
  if (uSpin.x < .5) c = mix(c, vec3(1.), cut(hl - .085*mix(.7, 1., gz.w)));
  gFlat = 1.;
  gHue = c;
  s.lit = c;
  s.glow = 1.;
  gBare = true;
}
if (id == 16) {
  float u = vX.z, v = vX.w;
  vec2 a = upper(u), b = lower(u);
  vec3 X_ = vec3(1, 0, 0), Y_ = normalize(cross(d, X_));
  vec2 slope = clamp(vec2(dot(eyeward, X_), dot(eyeward, Y_))/max(dot(eyeward, d), .3),
      -1.4, 1.4), in_ = vec2(0., .012 + .06*sin(PI*sat(u))), p = mix(a + in_, b - in_, v);
  vec2 q = p - slope*.13;
  float u1 = u;
  for (int i = 0; i < 2; i++)
    u1 -= (upper(u1).x - q.x)/min(-.4, (upper(u1 + .02).x - upper(u1 - .02).x)/.04);
  u1 = sat(u1);
  float yu = upper(u1).y, yl = lower(u1).y, H = max(yu - yl, 0.),
      mid = .5*(uUp(1).x + uUp(3).x);
  vec3 c = vec3(.115, .035, .175);
  vec2 t = p - slope*.4;
  float deep = length((t - vec2(mid, .5*(uUp(2).y + uLow(2).y)))/vec2(
      .62*(uUp(0).x - uUp(4).x)*.5, .36*(uUp(2).y - uLow(2).y) + .01));
  c = mix(c, vec3(.055, .012, .1), cut(deep - 1.));
  {
    vec2 w = p - slope*.26 - vec2(mid, uLow(2).y - .1 + .34*uSpin.z);
    float e = length(w/vec2(.44, min(.36*(uUp(2).y - uLow(2).y), .34) + .1*uSpin.z)) - 1.;
    c = mix(c, vec3(.66, .3, .56), cut(e));
    c = mix(c, INKED, max(pen(e, 1.2), cut(seg(w, vec2(0., -.3), vec2(0., .12)) - .016)));
  }
  if (uUp(2).y - uLow(2).y > .7) {
    vec2 w = p - slope*.44 - vec2(mid, uUp(2).y - .16);
    float e = cap(w, vec2(0., .1), vec2(0., -.13), .05, .1);
    c = mix(c, vec3(.66, .3, .56), cut(e));
    c = mix(c, INKED, pen(e, 1.));
  }
  for (int k = 0; k < 2; k++) {
    bool top = k == 0;
    float tw = top ? .285 : .245, x = q.x - mid + (top ? 0. : tw*.5), n = floor(x/tw + .5),
        len_ = min(mix(.4, top ? .33 : .24, smoothstep(.62, .85, H)) - .016*n*n,
        H*.5 + .012)*(1. - uWrinkle.w);
    if (abs(n) > (top ? 3.5 : 3.5) || len_ < .02) continue;
    float y = top ? yu - q.y : q.y - yl, r = h1(vec2(n + 9., top ? 2. : 5.));
    vec2 w = vec2(x - n*tw + (r - .5)*.03, y - len_*.5 + .12);
    float gone = top ? step(abs(n - 1.), .1)*uHurt2.x + step(abs(n + 2.), .1)*uHurt2.y
        : step(abs(n + 1.), .1)*uHurt2.y;
    float e = slab(w, vec2(tw*.47, len_*.5 + .12 - gone*(len_*.5 + .3)), .055);
    vec3 tooth = top && n == -1. ? vec3(1., .76, .22)
        : mix(vec3(1., .97, .86), vec3(.86, .8, .96), cut(y - .075));
    c = mix(c, tooth, cut(e));
    c = mix(c, INKED, pen(e, 1.1));
  }
  c = mix(c, INKED, sat(1.6 - min(p.y - b.y, a.y - p.y)/max(px, 1e-4)*.5));
  gFlat = 1.;
  gHue = c;
  s.lit = c;
  s.glow = 1.;
}
if (id == 17) {
  float x = vX.z, y = vX.w;
  vec3 A = vec3(0., .76022, -.64966);
  bool outside = length(vQ) > 2.89;
  bright = GOLD;
  dim = DIMGOLD;
  s.lit = vec3(.9647, .7412, .1804);
  s.shade = vec3(.7529, .4118, .1725);
  metal(s, .8);
  float th = atan(dot(vQ, vec3(1, 0, 0)), dot(vQ, cross(vec3(1, 0, 0), A)))/TAU,
      k = th*120., n = floor(k + .5);
  bool big = mod(n, 10.) < .5;
  if (outside) {
    s.line = max(s.line, fill(abs(k - n) - (big ? .16 : .08),
        max(grad(vX.z)*6.821, 1e-4))*step(.135, abs(y))*step(abs(y),
        big ? .235 : .2)*sat(1.9 - px*40.));
    float e = abs(y) - .12, in_ = cut(e);
    s.line = max(s.line*(1. - in_), pen(e, 1.4));
    s.shine *= 1. - in_;
    if (in_ > .5) {
      float far = abs(fract(th - uBand.w + .5) - .5)*2., got = step(far, uBandWas.w);
      gFlat = 1. - s.line;
      gHue = mix(uBandWas.rgb, uBand.rgb, got);
      gHue = mix(gHue, vec3(1.), max(cut(abs(y - .045) - .02)*.75,
          (1. - step(1., uBandWas.w))*step(abs(far - uBandWas.w), .035)));
      s.lit = gHue;
      s.shade = gHue*.8;
      s.glow = gFlat*.92;
      gBare = gFlat > .5;
    }
  }
}
if (id >= 40) {
  float y = vQ.y, boot = cut(y + 3.16), strap = cut(abs(y + 3.34) - .085),
      sole = cut(y + 3.94);
  s.tone += .2;
  if (boot > .5) {
    bright = BOOT;
    dim = DIMBOOT;
    gCloth = true;
    if (strap > .5) {
      bright = GOLD;
      dim = DIMGOLD;
    }
    if (sole > .5) {
      bright = SOLE;
      dim = DIMSOLE;
    }
  }
  s.line = max(s.line, max(pen(y + 3.16, 1.6),
      max(pen(abs(y + 3.34) - .085, 1.2), pen(y + 3.94, 1.5))));
}
if (id == 18) {
  bright = TONGUE;
  dim = DIMTONGUE;
  gCloth = true;
  float x = abs(vX.w);
  s.tone += .3*sat(1. - vX.z*2.2);
  if (x < 1.) {
    s.line = max(s.line, cut(x - .022*sat((.9 - vX.z)*8.))*step(.3, vX.z));
    s.shine = max(s.shine, cut(seg(vec2(vX.w, vX.z*1.5), vec2(.17, .84), vec2(.18, 1.1))
        - .03));
  }
}
if (id >= 20 && id < 25) {
  gFlat = 1.;
  gHue = vK.w > 90. ? vec3(1., .97, .74) : vec3(1., .8, .26);
  s.lit = gHue;
  s.glow = 1.;
}
if (id >= 30 && id < 40) {
  gFlat = 1.;
  gHue = vX.x > .02 && dot(s.N, s.V) > .86 ? vec3(1.) : vec3(.86, .85, 1.);
  s.lit = gHue;
  s.glow = 1.;
}
if (uHurt.y > 0. && m == 0 && (id == 0 || id == 7 || id == 9)) {
  vec2 q = f - vec2(1., .02);
  float n = .1*sin(atan(q.y, q.x)*5. + 1.) + .05*sin(atan(q.y, q.x)*11.),
      e = length(q/vec2(1.02, .92)) - .98 - n;
  if (d.z > 0.) {
    float k = fill(e, max(grad(f.x), grad(f.y)));
    paint(s, vec3(.6941, .5137, .7882), vec3(.3647, .2275, .549), k);
    s.line = max(s.line, stroke(e, max(grad(f.x), grad(f.y)), .8)*.8);
    if (k > .5) {
      bright = BRUISE;
      dim = DIMBRUISE;
    }
  }
}
if (uHurt.z > 0. && m == 0) {
  float h_ = dot(d, vec3(-.445, .864, -.239)) - .235, w = .088, e = abs(h_) - w,
      g = max(grad(h_), 1e-4);
  bool over = id == 0 || id == 12 || id == 11 && f.x < .35;
  if (over && e < g*3.) {
    float k = fill(e, g);
    s.line = max(s.line*(1. - k), stroke(e, g, 1.3));
    s.shine *= 1. - k;
    if (k > .5) {
      paint(s, vec3(1., .9765, .9333), vec3(.7176, .6392, .8627), 1.);
      bright = CLOTH;
      dim = DIMCLOTH;
      mossy = false;
      gCloth = true;
      vec3 u = normalize(vec3(.864, .445, 0.));
      float a = atan(dot(d, u), dot(d, cross(vec3(-.445, .864, -.239), u))), t = a*14.;
      s.line = max(s.line, max(fill(abs(fract(t) - .5) - .035,
          grad(t))*.55*step(.15, fract(h_/w*2.)),
          fill(abs(h_ + .3*w*sin(t*.8)) - .003, g)*.8));
    }
  }
}
if (uHurt.x > 0. && (id == 1)) {
  vec2 q = f - vec2(.03, -.4);
  float g = max(grad(q.x), grad(q.y));
  for (int i = 0; i < 2; i++) {
    float a = i == 0 ? .62 : -.62;
    vec2 p = mat2(cos(a), -sin(a), sin(a), cos(a))*q;
    float e = slab(p, vec2(.4, .115), .07), k = fill(e, g);
    s.line = max(s.line*(1. - k), stroke(e, g, 1.2));
    s.shine *= 1. - k;
    if (k > .5) {
      paint(s, vec3(.9412, .8118, .5843), vec3(.6627, .502, .3098), 1.);
      bright = PLASTER;
      dim = DIMPLASTER;
      gCloth = true;
      float pad = slab(p, vec2(.12, .115), .01);
      if (i == 1) s.line = max(s.line, stroke(pad, g, .8)*step(abs(p.y), .1));
      vec2 h_ = vec2(fract(p.x/.085) - .5, fract(p.y/.085 + .5) - .5)*.085;
      s.line = max(s.line, fill(length(h_) - .013, g)*step(.02, pad)*step(e, -.03));
    }
  }
}
if (uHurt.w > 0. && id == 4) {
  vec2 q = f - vec2(-1.62, -.72), p = mat2(.92, .38, -.38, .92)*q;
  float g = max(grad(q.x), grad(q.y)), e = slab(p, vec2(.42, .15), .09), k = fill(e, g);
  s.line = max(s.line*(1. - k), stroke(e, g, 1.2));
  s.shine *= 1. - k;
  if (k > .5) {
    paint(s, vec3(.9412, .8118, .5843), vec3(.6627, .502, .3098), 1.);
    bright = PLASTER;
    dim = DIMPLASTER;
    gCloth = true;
    float pad = slab(p, vec2(.14, .15), .01);
    s.line = max(s.line, stroke(pad, g, .8)*step(abs(p.y), .13));
    vec2 h_ = vec2(fract(p.x/.09) - .5, fract(p.y/.09 + .5) - .5)*.09;
    s.line = max(s.line, fill(length(h_) - .014, g)*step(.02, pad)*step(e, -.03));
  }
}
if (mossy) {
  bright = MOSS;
  dim = DIMMOSS;
} else if (m == 0 && gFlat < .5 && !gCloth) {
  vec2 q = f*mat2(.94, .34, -.34, .94);
  float g = max(grad(f.x), grad(f.y));
  s.line = max(s.line, .85*fill(ticks(q + .7, .62, .34), g)*sat(1.7 - g*26.));
  {
    vec2 b = floor(q*3.4);
    vec4 o = h4(b + 77.);
    float e = length(q*3.4 - b - .5 - (o.xy - .5)*.6)/3.4 - .012 - .034*o.z*o.z;
    s.line = max(s.line, step(.62, o.w)*fill(e, g)*.9);
  }
}
//// own
col = bursts(s, uVeil.x > 0. ? veiled(s, moonlit(s)) : moonlit(s));
