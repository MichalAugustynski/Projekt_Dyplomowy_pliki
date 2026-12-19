function U = fz_ts(E, DE, Yn, PD)
% Regulator rozmyty, blok 2 z 3: trzy reguly Takagi-Sugeno, PD = [Pb Ps Pd Db Ds Dd].
% PD: Scope = Parameter (init_MagLev_fuzzy.m).
E  = min(max(E,  -0.01), 0.01);
DE = min(max(DE, -10),   10);
Yn = min(max(Yn, -1),    1);
% funkcje przynaleznosci: Blisko [-2 -1 0], Srodek [-1 0 1], Daleko [0 1 2]
muB = max(min((Yn + 2)/1, (0 - Yn)/1), 0);
muS = max(min((Yn + 1)/1, (1 - Yn)/1), 0);
muD = max(min((Yn - 0)/1, (2 - Yn)/1), 0);
% reguly: U = P*E + D*DE
uB = PD(1)*E + PD(4)*DE;
uS = PD(2)*E + PD(5)*DE;
uD = PD(3)*E + PD(6)*DE;
U = (muB*uB + muS*uS + muD*uD) / (muB + muS + muD);
end
