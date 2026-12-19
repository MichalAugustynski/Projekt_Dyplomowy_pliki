% Wskazniki jakosci regulacji z plikow Trace (TIA Portal) - wartosci z tabel rozdzialu 6, zaokraglone jak w pracy.
% Dane: <folder regulatora>/**/*.csv, po 3 powtorzenia kazdego testu:
%   *_STAB_9mm      start z podkladki (t = 1 s), stabilizacja 9 mm
%   *_SKOK_9_Xmm    skok 9 -> X w t = 2 s, powrot X -> 9 w t = 7 s
%   *_SIN_7_11mm    sinus 7-11 mm, okres 2 s, od t = 1 s
%   *_PROST_7_11mm  prostokat 7-11 mm, zbocza w t = 3, 5, 7, 9, 11 s
clear; clc;
ROOT = 'C:\Users\auglo\Documents\Automation';
REG = {
    'PID ISE',    fullfile(ROOT, '9mm_PID', 'Kp = -57.307   Ki = -87.995   Kd = -3.1299   b = 0.2640   c = 0.0217   N = 1745')
    'PID ITAE',   fullfile(ROOT, '9mm_PID', 'Kp = -61.265   Ki = -97.063   Kd = -3.0109   b = 0.0060   c = 0.0000   N = 1616')
    'FIS pid',    fullfile(ROOT, '9mm_FIS_pid')
    'FIS reguly', fullfile(ROOT, '9mm_FIS_reguly')
    'FIS opt',    fullfile(ROOT, '9mm_FIS_opt')
    'SMC',        fullfile(ROOT, '9mm_SMC')
    'ADRC',       fullfile(ROOT, '9mm_ADRC')
};
DT = 0.002;            % okres probkowania Trace [s]
PASMO = 0.10;          % pasmo ustalania: +-5% skoku, nie wezsze niz +-0,1 mm
nazwy = REG(:,1)';  nReg = numel(nazwy);

%% wskazniki dla kazdej zmiany wartosci zadanej
rows = nowy('', '', 0);  rows(1) = [];
EX = cell(1, nReg);                            % czasy wykonania bloku regulatora [us]
for k = 1:nReg
    L = dir(fullfile(REG{k,2}, '**', '*.csv'));
    L = L(~contains({L.folder}, 'KOSZ'));
    fprintf('%-10s: %d plikow\n', nazwy{k}, numel(L));
    for i = 1:numel(L)
        plik = L(i).name;
        D = wczytaj(fullfile(L(i).folder, plik));
        t = D.t;  y = D.y;  r = D.r;  u = D.u;
        EX{k} = [EX{k}; D.ex];
        rep = str2double(regexp(plik, 'TEST(\d)', 'tokens', 'once'));
        if contains(plik, '_STAB_')
            w = skok(nowy(nazwy{k}, 'start', rep), t, y, 1, 13, 14, 9, DT, PASMO);
            w.std_um = std(y(t >= 8 & t < 13) - 9, 1)*1000;
            rows(end+1) = w; %#ok<SAGROW>
        elseif contains(plik, '_SKOK_')
            X = str2double(regexp(plik, 'SKOK_9_(\d+)mm', 'tokens', 'once'));
            w = skok(nowy(nazwy{k}, sprintf('9->%d', X), rep), t, y, 2, 7, 9, X, DT, PASMO);
            h = t >= 4.5 & t < 7;                                  % utrzymanie polozenia X
            w.hold_std_um = std(y(h), 1)*1000;
            w.usat0 = mean(u(h) <= 0.001);
            rows(end+1) = w; %#ok<SAGROW>
            rows(end+1) = skok(nowy(nazwy{k}, sprintf('%d->9', X), rep), t, y, 7, 13, X, 9, DT, PASMO); %#ok<SAGROW>
        elseif contains(plik, '_SIN_')
            m = t >= 3 & t < 13;                                   % bez pierwszego okresu
            e = r(m) - y(m);
            rr = r(m) - mean(r(m));  yy = y(m) - mean(y(m));
            cc = zeros(300, 1);
            for L0 = 0:299, cc(L0+1) = sum(rr(1:end-L0).*yy(1+L0:end)); end
            [~, iMax] = max(cc);
            w = nowy(nazwy{k}, 'sinus', rep);
            w.ise = sum(e.^2)*DT;
            w.iae = sum(abs(e))*DT;
            w.delay_ms = (iMax - 1)*DT*1000;
            w.amp = (pctl(y(m), 99) - pctl(y(m), 1))/(pctl(r(m), 99) - pctl(r(m), 1));
            rows(end+1) = w; %#ok<SAGROW>
        elseif contains(plik, '_PROST_')
            E = [3 11 7; 5 7 11; 7 11 7; 9 7 11; 11 11 7];        % [chwila, z, do]
            for j = 1:size(E, 1)
                rows(end+1) = skok(nowy(nazwy{k}, sprintf('prost %d->%d', E(j,2), E(j,3)), rep), ...
                                   t, y, E(j,1), E(j,1) + 2, E(j,2), E(j,3), DT, PASMO); %#ok<SAGROW>
            end
            m = t >= 3 & t < 13;
            w = nowy(nazwy{k}, 'prost_all', rep);
            w.ise = sum((r(m) - y(m)).^2)*DT;
            rows(end+1) = w; %#ok<SAGROW>
        end
    end
end

%% srednia z powtorzen i suma srednich
allReg = {rows.reg};  allTest = {rows.test};
pick    = @(g, tests) rows(strcmp(allReg, g) & ismember(allTest, cellstr(tests)));
mf      = @(S, fld) mean([S.(fld)]);
sumMean = @(g, tests, fld) sum(cellfun(@(tc) mf(pick(g, tc), fld), cellstr(tests)));
glowne  = [arrayfun(@(x) sprintf('9->%d', x), [6 7 8 10 11 12], 'UniformOutput', false), ...
           arrayfun(@(x) sprintf('%d->9', x), [6 7 8 10 11 12], 'UniformOutput', false)];

%% tabele zestawien regulatorow (PID, FIS, porownanie koncowe)
wsk = {'Start: ISE [mm2 s]', 2;  'Start: IAE [mm s]', 2;  'Start: ITAE [mm s2]', 2;
       'Start: czas ustalania [s]', 2;  'Start: przeregulowanie [mm]', 2;  'Drgania przy 9 mm [um]', 1;
       'Skoki: suma ISE [mm2 s]', 2;  'Skoki: suma IAE [mm s]', 2;  'Skoki: suma ITAE [mm s2]', 2;
       'Skoki: sredni czas ustalania [s]', 2;  'Skoki: srednie przeregulowanie [mm]', 2;
       'Sinus: ISE [mm2 s]', 2;  'Sinus: IAE [mm s]', 2;  'Sinus: stosunek amplitud', 2;  'Sinus: opoznienie [ms]', 0;
       'Prostokat: ISE [mm2 s]', 2;  'Prostokat: suma IAE [mm s]', 2;  'Prostokat: suma ITAE [mm s2]', 2;
       'Prostokat: przeregulowanie 11->7 mm [mm]', 2;  'Prostokat: sredni czas ustalania [s]', 2;
       'Skoki 9<->5 mm: suma ISE [mm2 s]', 2;  'Skoki 9<->13 mm: suma ISE [mm2 s]', 2;
       'Czas obliczen: maksymalny [us]', 1};
Z = nan(size(wsk, 1), nReg);
for k = 1:nReg
    g  = nazwy{k};
    s  = pick(g, 'start');  sk = pick(g, glowne);  sn = pick(g, 'sinus');  pa = pick(g, 'prost_all');
    p1 = pick(g, 'prost 11->7');  pe = pick(g, {'prost 11->7', 'prost 7->11'});
    nRep = numel(unique([pe.rep]));
    Z(:, k) = [mean([s.ise]); mean([s.iae]); mean([s.itae]); mean([s.ts]); mean([s.os]); mean([s.std_um]);
               sumMean(g, glowne, 'ise'); sumMean(g, glowne, 'iae'); sumMean(g, glowne, 'itae');
               mean([sk.ts]); mean([sk.os]);
               mean([sn.ise]); mean([sn.iae]); mean([sn.amp]); mean([sn.delay_ms]);
               mean([pa.ise]); sum([pe.iae])/nRep; sum([pe.itae])/nRep; mean([p1.os]); mean([pe.ts]);
               sumMean(g, {'9->5', '5->9'}, 'ise'); sumMean(g, {'9->13', '13->9'}, 'ise');
               max(EX{k})];
end
TAB = {'Porownanie regulatorow PID ISE i PID ITAE', {'PID ISE', 'PID ITAE'}
       'Porownanie wariantow regulatora rozmytego',  {'FIS pid', 'FIS reguly', 'FIS opt'}
       'Porownanie koncowe regulatorow',             {'PID ISE', 'FIS opt', 'SMC', 'ADRC'}};
for q = 1:size(TAB, 1)
    [~, ik] = ismember(TAB{q,2}, nazwy);
    pokaz(TAB{q,1}, wsk(:,1), TAB{q,2}, Z(:, ik), [wsk{:,2}]');
end

%% wskazniki dla poszczegolnych skokow (porownanie koncowe)
skoki = {'9->6', '9->7', '9->8', '9->10', '9->11', '9->12', '6->9', '7->9', '8->9', '10->9', '11->9', '12->9', ...
         '9->5', '5->9', '9->13', '13->9'};
kol = {'PID ISE', 'FIS opt', 'SMC', 'ADRC'};
SK = {'ise', 3, 'ISE [mm2 s] dla poszczegolnych skokow'
      'ts',  2, 'Czas ustalania [s] dla poszczegolnych skokow (5,00 s - brak ustalenia w oknie 5 s)'
      'os',  2, 'Przeregulowanie [mm] dla poszczegolnych skokow'};
for q = 1:size(SK, 1)
    M = nan(numel(skoki), numel(kol));
    for k = 1:numel(kol)
        for j = 1:numel(skoki), M(j,k) = mf(pick(kol{k}, skoki(j)), SK{q,1}); end
    end
    pokaz(SK{q,3}, skoki, kol, M, SK{q,2});
end

%% zachowanie na granicach zakresu
M = nan(nReg, 7);
for k = 1:nReg
    g = nazwy{k};  a5 = pick(g, '9->5');  a13 = pick(g, '9->13');
    M(k,:) = [sumMean(g, {'9->5', '5->9'}, 'ise'), mean([a5.hold_std_um]), sum([a5.settled] == 0), ...
              sum([a5.ymin] < 1), sumMean(g, {'9->13', '13->9'}, 'ise'), sum([a13.yend] > 13.3), ...
              100*mean([a13.usat0])];
end
pokaz('Zachowanie regulatorow na granicach zakresu', nazwy, ...
      {'ISE 9<->5', 'drgania 5mm', 'brak ust. 9->5', 'dotkn. cewki', 'ISE 9<->13', 'spadek 13mm', 'u=0 13mm [%]'}, ...
      M, [2 0 0 0 2 0 0]);

%% drgania przy 6 i 12 mm
M = nan(2, nReg);
for k = 1:nReg
    M(:,k) = [mf(pick(nazwy{k}, '9->6'), 'hold_std_um'); mf(pick(nazwy{k}, '9->12'), 'hold_std_um')];
end
pokaz('Drgania kuli w polozeniach 6 i 12 mm, odchylenie standardowe [um]', {'6 mm', '12 mm'}, nazwy, M, 0);

%% czas wykonania bloku regulatora
M = nan(nReg, 4);
for k = 1:nReg
    M(k,:) = [mean(EX{k}), max(EX{k}), mean(EX{k})/10, max(EX{k})/10];   % [us] i [%] okresu 1000 us
end
pokaz('Czas wykonania bloku regulatora na CPU 1512C-1 PN', nazwy, ...
      {'sredni [us]', 'maks. [us]', 'srednie [%]', 'maks. [%]'}, M, 1);

%% funkcje
function D = wczytaj(plik)
% plik Trace z TIA Portal: czas [s], polozenie i wartosc zadana [mm], sterowanie, czas wykonania [us]
T = readtable(plik, 'VariableNamingRule', 'preserve');
nz = T.Properties.VariableNames;
D.t = (T{:,2} - T{1,2})/1000;
D.y = T{:, 'MagLev_DB.Position_m'}*1e3;
D.r = T{:, 'MagLev_DB.Setpoint_m'}*1e3;
D.u = T{:, 'MagLev_DB.Control_Out'};
iEx = find(contains(nz, 'Exec'), 1);
if isempty(iEx), D.ex = []; else, D.ex = T{:, iEx}; end
end

function w = skok(w, t, y, t0, t1, y0, yt, DT, pasmo)
% wskazniki dla zmiany wartosci zadanej z y0 na yt w oknie [t0, t1)
idx = t >= t0 & t < t1;
tt = t(idx) - t0;  yy = y(idx);  e = yt - yy;
w.ise  = sum(e.^2)*DT;                          % [mm^2 s]
w.iae  = sum(abs(e))*DT;                        % [mm s]
w.itae = sum(tt.*abs(e))*DT;                    % [mm s^2]
out = find(abs(e) > max(0.05*abs(yt - y0), pasmo));
nLast = round(0.5/DT);                          % ostatnie 0,5 s okna
if isempty(out), w.ts = 0; else, w.ts = tt(out(end)) + DT; end
w.settled = double(isempty(out) || out(end) <= numel(e) - nLast);
w.os   = max(0, max((yy - yt)*sign(yt - y0)));  % przeregulowanie w kierunku skoku [mm]
w.ymin = min(yy);
w.yend = mean(yy(end - nLast + 1:end));
end

function r = nowy(reg, test, rep)
r = struct('reg', reg, 'test', test, 'rep', rep, 'ise', NaN, 'iae', NaN, 'itae', NaN, ...
           'ts', NaN, 'os', NaN, 'settled', NaN, 'ymin', NaN, 'yend', NaN, ...
           'std_um', NaN, 'hold_std_um', NaN, 'usat0', NaN, 'delay_ms', NaN, 'amp', NaN);
end

function v = pctl(x, p)
% percentyl z interpolacja liniowa
x = sort(x(:));  pos = p/100*(numel(x) - 1) + 1;  lo = floor(pos);  hi = ceil(pos);
v = x(lo) + (pos - lo)*(x(hi) - x(lo));
end

function pokaz(tytul, wiersze, kolumny, M, cyfry)
% tabela w oknie polecen; cyfry - liczba miejsc po przecinku: wspolna, kolumna (dla wierszy) albo wiersz (dla kolumn)
fprintf('\n%s\n%-42s', tytul, '');  fprintf('%15s', kolumny{:});  fprintf('\n');
for i = 1:size(M, 1)
    fprintf('%-42s', wiersze{i});
    for j = 1:size(M, 2)
        if isscalar(cyfry), d = cyfry; elseif iscolumn(cyfry), d = cyfry(i); else, d = cyfry(j); end
        fprintf('%15.*f', d, M(i,j));
    end
    fprintf('\n');
end
end
