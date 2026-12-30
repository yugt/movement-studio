"""How the escapement runs, read from escapement.json. Used by the module, the films and the checks; tools/params.py writes the same table for the page."""
import bisect, json, math, os
E = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'escapement.json'))); AMP, HZ = 210., 2.5
def _at(rows, s):
    k = min(len(rows)-2, max(0, bisect.bisect_right(rows, [s, 1e9])-1)); (a, u), (b, v) = rows[k], rows[k+1]; return u+(v-u)*min(1, max(0, (s-a)/(b-a)))
def balance(t): return AMP*math.sin(2*math.pi*HZ*t)
def lever(t):
    """counter-clockwise; the impulse pin leads it through the lift, the banking pins hold it outside"""
    b = math.radians(max(-E['lift'], min(E['lift'], balance(t)))); return -math.degrees(math.atan2(E['pin_r']*math.sin(b), E['PS']-E['pin_r']*math.cos(b)))
def wheel(t):
    """clockwise travel since the last whole turn of the table: two steps, 24 deg in all, for every swing there and back"""
    u = t*HZ+.25; k = math.floor(u); s = max(-1, min(1, balance(t)/E['lift'])); A = E['there']
    return 24*k+(_at(A, s) if u-k < .5 else A[-1][1]+_at(E['back'], -s)*(24-A[-1][1])/E['back'][-1][1])
def beat(id, t):
    """turn on top of the part's own even rate"""
    return balance(t) if id == 'balance' else lever(t) if id == 'pallet_fork' else 24*HZ*t-wheel(t) if id == 'escape_wheel' else 0
