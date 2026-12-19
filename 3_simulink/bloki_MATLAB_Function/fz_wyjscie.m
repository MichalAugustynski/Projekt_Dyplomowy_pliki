function y = fz_wyjscie(U, e, r_set, Ku, reset, freeze, Deq, I0, Ki, Kr)
% Regulator rozmyty, blok 3 z 3: calka, ograniczenie i wyjscie.
% Deq, Ki, Kr: Scope = Parameter (init_MagLev_fuzzy.m), I0 - warunek poczatkowy calki z OB30.
persistent I
if isempty(I), I = I0; end
Ts = 0.001;
v  = Ku*U + Kr*r_set + I;
vs = min(max(v, -Deq), 1 - Deq);
dI = Ki*e;
if v ~= vs && sign(v - vs) == sign(dI)
    dI = 0;
end
if freeze, dI = 0; end
I = I + Ts*dI;
if reset, I = I0; end
y = Deq + vs;
end
