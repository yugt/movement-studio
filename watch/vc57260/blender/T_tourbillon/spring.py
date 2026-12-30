"""Spherical hairspring (flat strip), deformable. points(angle, k) -> centre line of strand k (0..NS-1; the strands side by side make the strip)
in the hairspring part's local frame (the frame of its prims).
angle = balance angle from its rest pose, deg (= beat(balance, t)). The far end (v=0, on the stud) stays put, the near end (v=1, in the collet) follows
the balance; the twist is spread evenly over the coils. Pure math, so Blender can import it and rebuild the tube per frame."""
import math
A, H, A0 = 3.5, 2.6, .33                          # lateral radius, half height (slightly oblate sphere), polar cut
TURNS, N, NS, PITCH, TUBE = 7.5, 241, 3, .135, .07     # strip .41 wide (along the meridian) x .14 thick
ZEND = H*math.cos(A0)
def _strand(r, th, z, a, th_off, tw, angle, k):
    t = (A*math.cos(a)*math.cos(th_off), A*math.cos(a)*math.sin(th_off), H*math.sin(a)); d = (k-(NS-1)/2)*PITCH/math.hypot(*t)
    x, y = r*math.cos(th)+t[0]*d, r*math.sin(th)+t[1]*d; c, s = math.cos(math.radians(angle)*tw), math.sin(math.radians(angle)*tw)
    return (x*c-y*s, x*s+y*c, z+t[2]*d)
def points(angle=0., k=0):
    out = []; r0 = A*math.sin(A0)
    for i in range(16):                            # end curve into the stud at radius .95
        u = i/16; th = -1.5*math.pi*(1-u); out.append(_strand(.95+(r0-.95)*math.sin(u*math.pi/2), th, -ZEND, A0, th, 0., angle, k))
    for i in range(N):
        v = i/(N-1); a = A0+(math.pi-2*A0)*v; th = 2*math.pi*TURNS*v; out.append(_strand(A*math.sin(a), th, -H*math.cos(a), a, th, v, angle, k))
    for i in range(1, 17):                         # end curve into the collet at radius .5
        u = i/16; th = 2*math.pi*TURNS+1.5*math.pi*u; out.append(_strand(r0+(.5-r0)*(1-math.cos(u*math.pi/2)), th, ZEND, math.pi-A0, th, 1., angle, k))
    return out
def twist(co, angle):
    """simplest way to animate the built mesh: a vertex (x, y, z) of part hairspring, rest pose -> its place at balance angle `angle` (stud stays, collet follows)"""
    x, y, z = co; v = min(1., max(0., (math.acos(min(1., max(-1., -z/H)))-A0)/(math.pi-2*A0))); c, s = math.cos(math.radians(angle)*v), math.sin(math.radians(angle)*v)
    return (x*c-y*s, x*s+y*c, z)
