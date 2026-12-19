function [E, DE, Yn, e] = fz_wejscie(y_pos, r_set, Ke, Kde, reset, Nd)
% Regulator rozmyty, blok 1 z 3 (Model_MagLev_fis_wgrywany.slx): uchyb, pochodna i polozenie znormalizowane.
% Nd: Scope = Parameter (init_MagLev_fuzzy.m).
persistent F
if isempty(F), F = -0.010; end
Ts = 0.001;
e  = r_set - y_pos;
w  = -y_pos;
xd = Nd*(w - F);
F  = F + Ts*xd;
if reset, F = -0.010; end
E  = min(max(Ke*e,   -0.01), 0.01);
DE = min(max(Kde*xd, -10),   10);
Yn = min(max((y_pos - 0.009)/0.003, -1), 1);
end
