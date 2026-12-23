// How the open parachute fills with air; `sewn` paints it.
//// vertex head
// Numbers: 0 uAir.
#define uAir NUMBER(0)
//// move
float up = smoothstep(.45, 2.35, p.y);
p.xz *= mix(1., uAir.x*(1. + .05*uAir.z*sin(atan(p.x, p.z)*8. + uAir.w)), up);
p.y *= uAir.y;
