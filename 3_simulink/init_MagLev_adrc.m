% Zmienne do Model_MagLev_adrc.slx (symulacja na modelu zidentyfikowanym)
clc; clear;

% obiekt (model zidentyfikowany)
m    = 0.057;
F1   = 0.003974745330199837;
F2   = 0.009301356488357181;
ki   = 0.6442134217906976;
ci   = 0.5850323971826976;
beta = 3276.015782548551;     % [1/m^2]
tau  = 0.018017844643632274;  % [s] inercja toru sterowania
fi   = 0.6263e-3;
x1_0     = 0.009;
x1_start = 0.0128065;
t_rel    = 0.3;
x3lo = 0.7024563594090056;
x3hi = 3.442316612285222;
i0   = x3lo;
Deq  = 0.3982216649236119;

% ADRC
wc = 38.76195003702901;       % [rad/s] pasmo regulatora
wo = 393.8625067730033;       % [rad/s] pasmo obserwatora
b0 = -17.192551051498665;     % [m/s^2] wzmocnienie obiektu w obserwatorze
Tf = 0.026306634502553237;    % [s] filtr sterowania w obserwatorze
Tr = 0.001;                   % [s] filtr wartosci zadanej
