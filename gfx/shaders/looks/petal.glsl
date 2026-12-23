// Petals in the air.
// PLAIN
// Shared numbers: 0 uBlow (4), 4 uAir.
//// vertex head
#define uBlow(i) SHARED(0 + (i))
#define uAir SHARED(4).x

float lid(float t) {
  if (t < 0. || t > 1.2) return 0.;
  float a = 1.95*(1. - pow(1. - sat(t/.11), 3.))*(1. + .07*sin(t*38.)*exp(-t*9.)),
      f = max(t - .4, 0.)/.3, b = (t - .7)/.26, c = (t - .96)/.16;
  a *= max(1. - f*f, 0.);
  if (b > 0. && b < 1.) a = 1.5*b*(1. - b);
  if (c > 0. && c < 1.) a = .44*c*(1. - c);
  return a;
}

//// move
{
  int v = uNth/8;
  float i = float(uNth - v*8), w = TAU/200.*uAir,
      breath = pow(max(sin(w*34. + dot(sign(place()[3].xz), vec2(.85, 1.7))), 0.), 5.),
      late = i*.016;
  float a = max(lid(uBlow(v).x - late), lid(uBlow(v).y - late))
      + breath*(.1 + .035*sin(w*1240. + i*2.4));
  float c = cos(a), s_ = sin(a);
  vec2 q = p.yz - vec2(.03, 1.24);
  p.yz = vec2(.03, 1.24) + vec2(q.x*c - q.y*s_, q.y*c + q.x*s_);
  n.yz = vec2(n.y*c - n.z*s_, n.z*c + n.y*s_);
  g.yz = vec2(g.y*c - g.z*s_, g.z*c + g.y*s_);
}
//// detail
s.soft = .4;
metal(s, .8);
s.lift = .25;
