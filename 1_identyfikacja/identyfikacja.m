% Model obiektu zidentyfikowany na przebiegach zarejestrowanych na PLC (regulator PID 2DOF w petli zamknietej).
clear; clc;
dane = fullfile(fileparts(mfilename('fullpath')), 'dane');

%% dane z 13.11: skoki 10 -> 7 i 10 -> 9 mm, nastawy PID: Kp = -57,8, Ki = -50,1, Kd = -3,5, b = 0,32
pliki = {'Trace0.1_0.007_N1000.csv', 0.007, 1000;
         'Trace0.1_0.007_N1500.csv', 0.007, 1500;
         'Trace0.1_0.009_N1000.csv', 0.009, 1000;
         'Trace0.1_0.009_N1500.csv', 0.009, 1500};
tt = (0:2999)'*1e-3;
for k = 1:4
    d = wczytaj(fullfile(dane, pliki{k,1}));
    M(k).y = interp_stala(d.t, d.y, tt);
    M(k).u = interp_stala(d.t, d.u, tt);
    M(k).N = pliki{k,3};  M(k).r1 = pliki{k,2};
    M(k).r = 0.010*ones(3000,1);  M(k).r(tt >= 0.5) = M(k).r1;
    M(k).env = obwiednia(tt, M(k).y);
end
u7  = 0.5*mean(M(1).u(2001:end)) + 0.5*mean(M(2).u(2001:end));    % wypelnienie ustalone przy 7 mm
u9  = 0.5*mean(M(3).u(2001:end)) + 0.5*mean(M(4).u(2001:end));    % i przy 9 mm
u10 = mean(arrayfun(@(s) mean(s.u(1:450)), M));

%% dane z 16.11 i z ostatniego dnia: przebiegi przy 6, 11 i 12 mm i wypelnienia rownowagi
T1012 = wczytaj(fullfile(dane, 'PID_TEST1_SKOK_10_12mm.csv'));
T1006 = wczytaj(fullfile(dane, 'PID_TEST1_SKOK_10_6mm.csv'));
T1009 = wczytaj(fullfile(dane, 'PID_TEST1_SKOK_10_9mm.csv'));
T0911 = wczytaj(fullfile(dane, 'dzialajacy_9_11mm.csv'));
T0912 = wczytaj(fullfile(dane, 'niedzialajacy_9_12mm.csv'));
sr = @(d, a, b) mean(d.u(d.t >= a & d.t < b));                    % srednie wypelnienie w przedziale [a, b) s
% [dzien (1 = 13.11, 2 = 16.11, 3 = ostatni dzien), x [m], u, waga]
SP = [1 0.007 u7 1;  1 0.009 u9 1;  1 0.010 u10 1;
      2 0.006 sr(T1006, 4, 7) 1;  2 0.009 sr(T1009, 5, 7) 1;
      2 0.010 mean([sr(T1012, 0, 2), sr(T1006, 0, 2)]) 1;  2 0.012 sr(T1012, 5, 7) 1;
      3 0.009 mean([sr(T0911, 0, 1), sr(T0912, 0, 1)]) 1;  3 0.011 sr(T0911, 4, 99) 1;  3 0.012 sr(T0912, 4, 99) 0.3];
szum = load(fullfile(dane, 'szum_N01_seed0.txt'));                % szum czujnika N(0,1), zawsze ta sama sekwencja
%     przebieg  nastawy PID [|Kp| |Ki| |Kd| b N]  dzien t_skoku  r0     r1     T [s]
F = {T1012, [57.8 50.1 3.5 0.32 1500],     2,   2.0,    0.010, 0.012, 6.5;
     T1006, [57.8 50.1 3.5 0.32 1500],     2,   2.0,    0.010, 0.006, 6.5;
     T0911, [53.85 70.19 3.004 0.163 1280], 3,  1.0,    0.009, 0.011, 5.5;
     T0912, [53.85 70.19 3.004 0.163 1280], 3,  1.0,    0.009, 0.012, 5.5};
for k = 1:4
    tq = (0:round(F{k,7}/1e-3)-1)'*1e-3;
    G(k).y  = interp_stala(F{k,1}.t, F{k,1}.y, tq);
    G(k).r  = F{k,1}.r(discretize(tq, [F{k,1}.t; inf]));            % wartosc zadana: ostatnia probka <= t
    G(k).nz = 0.015*szum(1:4*numel(tq));
end

%% parametry z identyfikacji
% krok 1: th1 = [sF2 ski tau td lam] - mnozniki F2 i ki, tau [s], td [s], lam [m]
th1 = [1.59877282 1.19653869 16.11735982e-3 0.81756913e-3 8.32074851e-3];
pl = model_maglev(th1, u7, u9, false);
fprintf('Krok 1: u(7 mm) = %.4f, u(9 mm) = %.4f, F2 = %.3f mm, ki = %.4f, tau = %.2f ms, lambda = %.2f mm, td = %.2f ms\n', ...
        u7, u9, pl.F2*1e3, pl.ki, pl.tau*1e3, pl.lam*1e3, pl.td*1e3);

% krok 2: zE = [sF2 ski tau [ms] td [ms] lam [mm] beta/1e4]
zE = [1.5502260813928634 1.1858300163930822 18.017844643632273 0.45247488092905536 7.299701814208931 0.32760157825485514];
% model do doboru nastaw: wypelnienie rownowagi z ostatniego dnia pomiarow (dryf zmienia tylko ci)
[pl, delta] = model_kroku2(zE, SP, u7, u9);
pl.ci = pl.ci - 5*pl.ki*delta(3);

%% dopasowanie do pomiarow: blad polozenia i drgan ~10 Hz (13.11) oraz blad polozenia (16.11 i ostatni dzien)
pn = struct('m',0.057, 'g',9.81, 'F1',0.0142, 'F2',0.006, 'ki',0.5432595, 'ci',0.0367586, 'fi',0.6263e-3, ...
            'nd',2, 'S',300, 'x3lo',0.0345, 'x3hi',2.345, 'beta',0, 'tau',0, 'lam',0, 'td',0);   % model INTECO
[pz, dz] = model_kroku2(zE, SP, u7, u9);
fprintf('\nBlad dopasowania (mniej = lepiej)    13.11    16.11 i ostatni dzien\n');
fprintf('model INTECO                     %8.4f   %8.4f\n', blad_skokow(pn, M), blad_dalekich(pn, [0 0 0], F, G));
fprintf('model zidentyfikowany            %8.4f   %8.4f\n', blad_skokow(pz, M), blad_dalekich(pz, dz, F, G));

%% tabela 3.3: parametry modelu zidentyfikowanego
fprintf('\nDryf wypelnienia rownowagi wzgledem 13.11: 16.11 %+.4f, ostatni dzien %+.4f\n', delta(2), delta(3));
fprintf('\nTabela 3.3 - parametry modelu zidentyfikowanego\n');
P = {'F1',     pl.F1,      '%.3e', 'H'
     'F2',     pl.F2,      '%.3e', 'm'
     'ki',     pl.ki,      '%.4f', 'A/V'
     'ci',     pl.ci,      '%.4f', 'A'
     'beta',   pl.beta,    '%.0f', '1/m^2'
     'tau',    pl.tau*1e3, '%.1f', 'ms'
     'lambda', pl.lam*1e3, '%.1f', 'mm'
     'td',     pl.td*1e3,  '%.2f', 'ms'
     'x3min',  pl.x3lo,    '%.3f', 'A'
     'x3max',  pl.x3hi,    '%.3f', 'A'};
for k = 1:size(P,1), fprintf(['%-7s' P{k,3} ' %s\n'], P{k,1}, P{k,2}, P{k,4}); end

%% tabela 3.2: punkt pracy i model zlinearyzowany
x9 = 0.009;
i0 = @(x) sqrt(pl.m*pl.g*pl.F2/pl.F1)*exp(x/(2*pl.F2) + pl.beta*(x - x9).^2/2);   % prad rownowagi [A]
b  = @(x) 10*pl.g*pl.ki./i0(x);                                                % wzmocnienie [m/s^2]
x  = [5 6 7 9 12 13]'*1e-3;
D0 = (i0(x) - pl.ci)/(5*pl.ki);
a  = pl.g*(1/pl.F2 + 2*pl.beta*(x - x9));
fprintf('\nTabela 3.2 - punkt pracy i model zlinearyzowany\n');
fprintf('%6s %8s %8s %8s %8s %10s\n', 'x0[mm]', 'i0[A]', 'D0', 'b', 'b/b9', 'sqrt(a)');
fprintf('%6g %8.2f %8.2f %8.1f %8.2f %10.1f\n', [x*1e3, i0(x), D0, b(x), b(x)/b(x9), sqrt(a)]');
xx = (4:0.001:14)*1e-3;  w = abs(b(xx)/b(x9) - 1) <= 0.2;
fprintf('Wzmocnienie rozni sie od wartosci przy 9 mm o najwyzej 20%% w zakresie %.1f-%.1f mm\n', ...
        min(xx(w))*1e3, max(xx(w))*1e3);

%% funkcje 
function pl = model_maglev(th, u7, u9, granice)
ki0 = 0.5432595;  ci0 = 0.0367586;
pl = struct('m',0.057, 'g',9.81, 'fi',0.6263e-3, 'nd',2, 'S',300, 'x3lo',0.0345, 'x3hi',2.345);
if numel(th) > 5, beta = th(6); else, beta = 0; end
F2 = 0.0060*th(1);  ki = ki0*th(2);
e9 = exp(0.009/(2*F2));  e7 = exp(0.007/(2*F2) + beta*(0.002)^2/2);
c  = 5*ki*(u9 - u7)/(e9 - e7);  ci = c*e9 - 5*ki*u9;
pl.F2 = F2;  pl.ki = ki;  pl.ci = ci;  pl.F1 = pl.m*pl.g*F2/c^2;  pl.beta = beta;
if granice
    usat = (2.345 - ci0)/(5*ki0);  ulo = (0.0345 - ci0)/(5*ki0);
    pl.x3hi = 5*ki*usat + ci;  pl.x3lo = max(5*ki*ulo + ci, 1e-3);
end
pl.tau = th(3);  pl.lam = th(5);  pl.td = max(th(4), 0);
end

function [pl, delta, rs] = model_kroku2(z, SP, u7, u9)
% model z kroku 2, dryf wypelnienia rownowagi kolejnych dni wzgledem 13.11 i bledy statyki
pl = model_maglev([z(1) z(2) z(3)*1e-3 z(4)*1e-3 z(5)*1e-3 z(6)*1e4], u7, u9, true);
ueq = @(x) (sqrt(pl.m*pl.g*pl.F2/pl.F1)*exp(x/(2*pl.F2) + pl.beta*(x - 0.009).^2/2) - pl.ci)/(5*pl.ki);
delta = zeros(1,3);
for d = 2:3, s = SP(:,1) == d;  delta(d) = mean(SP(s,3) - ueq(SP(s,2))); end
rs = (ueq(SP(:,2)) + delta(SP(:,1))' - SP(:,3)).*SP(:,4);
end

function J = blad_skokow(pl, M)
% blad polozenia i amplitudy drgan ok. 10 Hz na przebiegach z 13.11
J = 0;
for k = 1:4
    [t, YM, hit] = sym_maglev_plc([57.8 50.1 3.5 0.32 M(k).N], pl, M(k).r, 0.010, 0);
    m = t >= 0.45;  e = obwiednia(t, YM);
    J = J + mean((YM(m) - M(k).y(m)).^2)/abs(M(k).r1 - 0.010)^2;
    J = J + (0.02*mean((log(e(3:end) + 5) - log(M(k).env(3:end) + 5)).^2) + hit);
end
end

function J = blad_dalekich(pl, delta, F, G)
% blad polozenia na przebiegach z 16.11 i z ostatniego dnia (wypelnienie rownowagi przesuniete o dryf danego dnia)
J = 0;
for k = 1:4
    plx = pl;  plx.ci = pl.ci - 5*pl.ki*delta(F{k,3});
    [t, YM, hit] = sym_maglev_plc(F{k,2}, plx, G(k).r, F{k,5}, G(k).nz);
    m = t >= F{k,4} - 0.05;
    J = J + (mean((YM(m) - G(k).y(m)).^2)/(F{k,6} - F{k,5})^2 + hit);
end
end

function e = obwiednia(t, y)
% amplituda skladowej 7-15 Hz [um] w oknach 0,25 s: filtr Butterwortha 2. rzedu, filtracja w przod i wstecz
persistent B A
if isempty(B), [B, A] = butter_pasmowy([7/499 15/499]); end
yb = filtfilt_scipy(B, A, y);
a0 = 0:0.25:2.75;  e = zeros(1, numel(a0));
for i = 1:numel(a0), m = t >= a0(i) & t < a0(i) + 0.25;  e(i) = std(yb(m), 1)*1.414e6; end
end

function [b, a] = butter_pasmowy(Wn)
% pasmowoprzepustowy filtr Butterwortha 2. rzedu (jak scipy.signal.butter(2, Wn, 'band'))
p  = exp(1i*pi*(2*(0:1) + 3)/4);                         % bieguny prototypu dolnoprzepustowego
w  = 4*tan(pi*Wn/2);  bw = w(2) - w(1);  wo = sqrt(w(1)*w(2));
pp = p*bw/2;  pb = [pp + sqrt(pp.^2 - wo^2), pp - sqrt(pp.^2 - wo^2)];
zb = zeros(1, 2);  kb = bw^2;
zz = [(4 + zb)./(4 - zb), -ones(1, 2)];  pz = (4 + pb)./(4 - pb);   % transformacja biliniowa
kz = kb*real(prod(4 - zb)/prod(4 - pb));
b  = real(kz*poly(zz));  a = real(poly(pz));
end

function y = filtfilt_scipy(b, a, x)
% filtracja w przod i wstecz
b = b/a(1);  a = a/a(1);  n = numel(a);  x = x(:);
C = zeros(n-1);  C(1,:) = -a(2:end);  C(2:end, 1:end-1) = C(2:end, 1:end-1) + eye(n-2);
zi = (eye(n-1) - C') \ (b(2:end) - a(2:end)*b(1))';
pd = 3*n;
x = [2*x(1) - x(pd+1:-1:2); x; 2*x(end) - x(end-1:-1:end-pd)];
y = filtr(b, a, x, zi*x(1));
y = flipud(filtr(b, a, flipud(y), zi*y(end)));
y = y(pd+1:end-pd);
end

function y = filtr(b, a, x, z)
% filtr cyfrowy w postaci transponowanej
y = zeros(size(x));  n = numel(z);
for i = 1:numel(x)
    y(i) = b(1)*x(i) + z(1);
    for j = 1:n-1, z(j) = b(j+1)*x(i) + z(j+1) - a(j+1)*y(i); end
    z(n) = b(n+1)*x(i) - a(n+1)*y(i);
end
end

function y = interp_stala(t, x, tq)
% interpolacja liniowa, poza zakresem pomiaru stala wartosc (jak numpy.interp)
y = interp1(t, x, tq, 'linear');
y(tq < t(1)) = x(1);  y(tq > t(end)) = x(end);
end

function d = wczytaj(plik)
% plik Trace z TIA Portal: czas [s], polozenie [m], wartosc zadana [m], wypelnienie
T = readtable(plik, 'VariableNamingRule', 'preserve');
d.t = (T{:,2} - T{1,2})/1000;
d.y = T{:, 'MagLev_DB.Position_m'};
d.r = T{:, 'MagLev_DB.Setpoint_m'};
d.u = T{:, 'MagLev_DB.Control_Out'};
end
