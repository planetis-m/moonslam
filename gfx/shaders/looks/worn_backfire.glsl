// Worn: Backfire.
// Numbers: 0 live, 1 fit, 2 floor.
//// head
#define live NUMBER(0)
//// detail
if (m < 2) metal(s, 1.);
if (id > 5 && id < 8) paint(s, uInks(10), uInks(11), live.x*step(.12, vX.w));
