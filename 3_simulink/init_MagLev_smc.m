% Zmienne do modelu SMC (symulacja na modelu zidentyfikowanym i generacja kodu).
clc; clear;

% obiekt (model zidentyfikowany)
m    = 0.057;
F1   = 0.003974745330199837;
F2   = 0.009301356488357181;
ki   = 0.6442134217906976;
ci   = 0.5850323971826976;
beta = 3276.015782548551;
tau  = 0.018017844643632274;
fi   = 0.6263e-3;
x1_0     = 0.009;
x1_start = 0.0128065;
t_rel    = 0.3;
x3lo = 0.7024563594090056;
x3hi = 3.442316612285222;
i0   = x3lo;
Deq  = 0.3982216649236119;

% SMC
lam = 26.916060018292569;     % [1/s] nachylenie powierzchni slizgowej
K   = 15.175455947227366;     % [m/s^2] wzmocnienie czesci przelaczajacej
Phi = 0.21744577045049959;    % [m/s] szerokosc warstwy granicznej
kI  = 51.877570064583431;     % [1/s] wzmocnienie calki
Tr  = 0.0010036590819027563;  % [s] filtr wartosci zadanej
N   = 1892;                   % filtr pochodnej
Pad = 0.0135;                 % [m] prog zamrozenia calki (kula na podkladce)
i9  = sqrt(m*9.81*F2/F1)*exp(x1_0/(2*F2));
b0  = 2*9.81/i9*5*ki;         % |b0| w punkcie 9 mm
Lb  = 2*F2;                   % [m] zmiennosc wzmocnienia z polozeniem
