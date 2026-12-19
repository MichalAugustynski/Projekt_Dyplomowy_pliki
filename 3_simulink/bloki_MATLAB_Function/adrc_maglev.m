function u = adrc_maglev(y_pos, r_set, reset, wc, wo, b0, Tf, Tr, Deq)
% Kod bloku MATLAB Function w podsystemie ADRC_MagLev (Model_MagLev_adrc_wgrywany.slx), okres 0,001 s.
% wc, wo, b0, Tf, Tr, Deq: Scope = Parameter (init_MagLev_adrc.m).
persistent z1 z2 z3 ua uf rf
if isempty(z1)
    z1 = y_pos;  z2 = 0;  z3 = 0;  ua = 0;  uf = 0;  rf = y_pos;
end
Ts = 0.001;
if reset
    z1 = y_pos;  z2 = 0;  z3 = 0;  ua = 0;  uf = 0;  rf = y_pos;
else
    % filtr wartosci zadanej
    rf = rf + Ts/Tr*(r_set - rf);
    % obserwator ESO: z1 - polozenie, z2 - predkosc, z3 - calkowite zaklocenie
    e   = y_pos - z1;
    z1n = z1 + Ts*(z2 + 3*wo*e);
    z2n = z2 + Ts*(z3 + 3*wo^2*e + b0*uf);
    z3n = z3 + Ts*(wo^3*e);
    z1 = z1n;  z2 = z2n;  z3 = z3n;
    % prawo sterowania
    v  = (wc^2*(rf - z1) - 2*wc*z2 - z3)/b0;
    ua = min(max(v, -Deq), 1 - Deq);
    % inercja pradu cewki dla sterowania podawanego do obserwatora
    uf = uf + Ts/Tf*(ua - uf);
end
u = Deq + ua;
end
