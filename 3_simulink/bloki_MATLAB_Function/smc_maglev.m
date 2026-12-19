function u = smc_maglev(y_pos, r_set, reset, lam, K, Phi, kI, b0, Lb, Tr, N, Pad)
% Kod bloku MATLAB Function w podsystemie SMC_MagLev, okres 0,001 s.
% lam, K, Phi, kI, b0, Lb, Tr, N, Pad: Scope = Parameter (init_MagLev_smc.m).
persistent rf xf uI
if isempty(rf)
    rf = y_pos;  xf = y_pos;  uI = 0;
end
Ts = 0.001;
if reset
    rf = y_pos;  xf = y_pos;  uI = 0;
    u = (sqrt(0.057*9.81*0.006/0.0142*exp(y_pos/0.006)) - 0.0367586)/(5*0.5432595);
    u = min(max(u, 0), 1);
else
    % filtr wartosci zadanej i filtrowana pochodna polozenia
    rf = rf + Ts/Tr*(r_set - rf);
    yd = N*(y_pos - xf);
    xf = xf + Ts*yd;
    % powierzchnia slizgowa i warstwa graniczna
    s  = yd + lam*(y_pos - rf);
    st = min(max(s/Phi, -1), 1);
    % wzmocnienie obiektu zalezne od polozenia
    by = b0*exp(-(min(max(y_pos, 0.004), 0.014) - 0.009)/Lb);
    % wypelnienie rownowagi (jak w OB30) + calka + czesc slizgowa
    ueq = (sqrt(0.057*9.81*0.006/0.0142*exp(rf/0.006)) - 0.0367586)/(5*0.5432595);
    v  = ueq + uI + (lam*yd + K*st)/by;
    u  = min(max(v, 0), 1);
    dI = kI*s/by;
    if v ~= u && (v - u)*dI > 0, dI = 0; end
    if y_pos > Pad - 0.00015, dI = 0; end
    uI = uI + Ts*dI;
end
end
