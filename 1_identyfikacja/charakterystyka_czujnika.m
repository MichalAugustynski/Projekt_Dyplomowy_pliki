% Charakterystyka czujnika polozenia: blad wielomianu (3.16) wzgledem pomiarow i czulosc czujnika.
clear; clc;
% pomiar: obroty sruby podkladki (0,58125 mm na obrot) i odczyt wejscia AI0 (27648 = 10 V)
obroty = [0 1 2 3 4 5 6 6.5 7 7.5 8 8.5 9 9.5 10 10.5 11 11.5 12 13 14 15 16 17 18 19 20 ...
          21 22 23 24 25 26 27 28 29 30 31 32 33 34 35];
IW0 = [26030 25690 24700 23800 23000 22100 21000 20300 19600 18900 18100 17200 16400 15560 ...
       14650 13730 12750 11750 10750 8470 6170 3620 980 -1670 -4300 -6800 -9200 -11300 ...
       -13300 -15000 -16500 -17860 -18970 -20000 -20700 -21200 -21450 -21650 -21770 ...
       -21800 -21810 -21810];
x = obroty*0.58125;             % polozenie kuli [mm]
U = IW0*10/27648;               % napiecie czujnika [V]

% wielomian (3.16): polozenie [m] w funkcji napiecia [V]
p = [-1.0137315e-7 6.2798338e-7 1.6171954e-6 -2.5684548e-5 -6.4785506e-4 9.6420655e-3];

e = (polyval(p, U)*1e3 - x)*1e3;            % blad wielomianu [um]
m = x >= 6 & x <= 12;
fprintf('Blad wielomianu w zakresie 6-12 mm: RMS %.0f um, maks. %.0f um\n', sqrt(mean(e(m).^2)), max(abs(e(m))));

dp = polyder(p);
fprintf('\n%6s %16s %18s\n', 'x [mm]', 'czulosc [V/mm]', '1 jedn. AI [um]');
for xq = [6 9 12]
    s = 1/abs(polyval(dp, interp1(x, U, xq))*1e3);
    fprintf('%6d %16.2f %18.2f\n', xq, s, 10/27648/s*1e3);
end
