%% wykresy_rozdz6.m
% Wykresy do rozdzialu 6 z plikow Trace (TIA Portal).
% Na wykresach skokowych zaciemniono pasmo ustalenia (+-5% skoku, nie wezsze niz BAND_MIN)
% po kazdej zmianie wartosci zadanej, a jego granice zaznaczono linia przerywana.
% Kazdy wykres ma dwa panele: caly przebieg i powiekszenie okolicy pasma.
clear; clc; close all;

%% Konfiguracja
ROOT = 'C:\Users\auglo\Documents\Automation';
%       nazwa         folder                                                                                        prefiks       kolor
REG = {
    'PID ISE',    fullfile(ROOT, '9mm_PID', 'Kp = -57.307   Ki = -87.995   Kd = -3.1299   b = 0.2640   c = 0.0217   N = 1745'), 'PID_',      [0.000 0.447 0.741]
    'PID ITAE',   fullfile(ROOT, '9mm_PID', 'Kp = -61.265   Ki = -97.063   Kd = -3.0109   b = 0.0060   c = 0.0000   N = 1616'), 'INNY_PID_', [0.850 0.325 0.098]
    'FIS pid',    fullfile(ROOT, '9mm_FIS_pid'),    'FIS_PID_', [0.929 0.694 0.125]
    'FIS reguły', fullfile(ROOT, '9mm_FIS_reguly'), 'FIS_REG_', [0.494 0.184 0.556]
    'FIS opt',    fullfile(ROOT, '9mm_FIS_opt'),    'FIS_OPT_', [0.466 0.674 0.188]
    'SMC',        fullfile(ROOT, '9mm_SMC'),        'SMC_',     [0.301 0.745 0.933]
    'ADRC',       fullfile(ROOT, '9mm_ADRC'),       'ADRC_',    [0.635 0.078 0.184]
};
C.REG      = REG;
C.REP      = 1;            % ktore powtorzenie rysowac (1, 2 lub 3)
C.BAND_MIN = 0.10;         % minimalna polszerokosc pasma [mm]; ta sama wartosc co w tabele_rozdz6.m
C.ODWROC   = true;         % true: os pionowa odwrocona (kula "do gory" = blizej cewki)
C.FONT     = 9;            % rozmiar czcionki [pt]
C.SZER     = 16;           % szerokosc rysunku [cm]
C.WYS      = 7.5;          % wysokosc rysunku [cm]
C.OUT      = fullfile(pwd, 'wykresy_rozdz6');
if ~exist(C.OUT, 'dir'), mkdir(C.OUT); end

FINAL = {'PID ISE', 'FIS opt', 'SMC', 'ADRC'};

%% Rysunki
% rysujTest(nazwa pliku, regulatory, test, [t] caly, [y] caly, [t] powiekszenie, [y] powiekszenie, C)
% Puste [] oznacza zakres automatyczny; puste okno powiekszenia oznacza jeden panel.

% p. 6.3.1 - porownanie PID
rysujTest('rys_6_1_PID_skok_9_12', {'PID ISE', 'PID ITAE'}, 'SKOK_9_12mm', [1.5 12.5], [], [1.9 4.5], [11.4 12.6], C);
rysujTest('rys_6_2_PID_sinus',     {'PID ISE', 'PID ITAE'}, 'SIN_7_11mm',  [1 13],    [], [9 11],    [],          C);

% p. 6.3.2 - porownanie wariantow FIS
rysujTest('rys_6_3_FIS_skok_9_12', {'FIS pid', 'FIS reguły', 'FIS opt'}, 'SKOK_9_12mm', [1.5 12.5], [], [1.9 4.5], [11.4 12.6], C);
rysujTest('rys_6_4_FIS_sinus',     {'FIS pid', 'FIS reguły', 'FIS opt'}, 'SIN_7_11mm',  [1 13],    [], [9 11],    [],          C);

% p. 6.3.3 - porownanie koncowe
rysujTest('rys_6_5_start',      FINAL, 'STAB_9mm',     [0.8 4],    [0 15], [0.8 4],   [8.4 9.6],  C);
rysujTest('rys_6_6_skok_9_12',  FINAL, 'SKOK_9_12mm',  [1.5 12.5], [],     [1.9 4.5], [11.4 12.6], C);
rysujTest('rys_6_7_sinus',      FINAL, 'SIN_7_11mm',   [1 13],     [],     [9 11],    [],         C);
rysujTest('rys_6_8_prostokat',  FINAL, 'PROST_7_11mm', [0.5 13],   [],     [6.9 8.9], [6.4 7.6],  C);

% p. 6.4 - granice zakresu
rysujTest('rys_6_9_granica_5mm',  {'PID ISE', 'FIS reguły', 'SMC', 'ADRC'}, 'SKOK_9_5mm', ...
          [1.5 12.5], [-0.5 10], [1.9 4.5], [4.4 5.6], C);
rysujTest('rys_6_10_granica_13mm', {'PID ISE', 'PID ITAE', 'FIS reguły', 'SMC', 'ADRC'}, 'SKOK_9_13mm', ...
          [1.5 12.5], [], [1.9 4.5], [12.4 13.6], C);

% p. 6.5 - czas obliczen (wymaga wczesniejszego uruchomienia tabele_rozdz6.m)
rysujCzasObliczen(fullfile(pwd, 'wyniki_rozdz6', 'czas_obliczen.csv'), C);

fprintf('Wykresy zapisano w folderze: %s\n', C.OUT);

%% Funkcje
function rysujTest(nazwa, regs, test, tFull, yFull, tZoom, yZoom, C)
    isSin   = contains(test, 'SIN');
    isStart = contains(test, 'STAB');
    n = numel(regs);
    D = cell(1, n);
    for k = 1:n
        D{k} = loadTrace(znajdzPlik(C, regs{k}, test));
    end
    nPan = 1 + ~isempty(tZoom);

    fig = figure('Units', 'centimeters', 'Position', [2 2 C.SZER C.WYS], 'Color', 'w');
    tl = tiledlayout(fig, 1, nPan, 'TileSpacing', 'compact', 'Padding', 'compact');
    okna = {tFull, yFull; tZoom, yZoom};
    for p = 1:nPan
        ax = nexttile(tl); hold(ax, 'on');
        h = gobjects(0); etyk = {};
        if ~isSin
            hB = rysujPasma(ax, D{1}.t, D{1}.r, isStart, C.BAND_MIN);
            h(end+1) = hB; etyk{end+1} = 'pasmo ustalania'; %#ok<AGROW>
        end
        h(end+1) = plot(ax, D{1}.t, D{1}.r, 'k-', 'LineWidth', 0.8); etyk{end+1} = 'wartość zadana'; %#ok<AGROW>
        for k = 1:n
            kol = C.REG{strcmp(C.REG(:, 1), regs{k}), 4};
            h(end+1) = plot(ax, D{k}.t, D{k}.y, '-', 'Color', kol, 'LineWidth', 1.0); %#ok<AGROW>
            etyk{end+1} = regs{k}; %#ok<AGROW>
        end
        xlim(ax, okna{p, 1});
        if ~isempty(okna{p, 2}), ylim(ax, okna{p, 2}); end
        if C.ODWROC, set(ax, 'YDir', 'reverse'); end
        grid(ax, 'on'); box(ax, 'on');
        set(ax, 'FontSize', C.FONT, 'Layer', 'top');
        xlabel(ax, 'Czas [s]');
        if p == 1
            ylabel(ax, 'Odległość kuli od cewki [mm]');
            title(ax, 'Cały przebieg', 'FontWeight', 'normal', 'FontSize', C.FONT);
        else
            title(ax, 'Powiększenie', 'FontWeight', 'normal', 'FontSize', C.FONT);
        end
        przecinki(ax);
    end
    lgd = legend(h, etyk, 'Orientation', 'horizontal', 'FontSize', C.FONT - 1, 'Box', 'off');
    lgd.Layout.Tile = 'south';
    lgd.NumColumns  = ceil(numel(h) / 2);    % legenda w dwoch wierszach, zeby nie byla ucinana
    zapiszRysunek(fig, nazwa, C);
end

function hB = rysujPasma(ax, t, r, isStart, bandMin)
% Zaciemnia pasmo ustalenia po kazdej zmianie wartosci zadanej i rysuje jego granice linia przerywana.
    idx = find(abs(diff(r)) > 1e-3);          % chwile zmian wartosci zadanej
    tz = t(idx + 1); rz = r(idx + 1); r0 = r(idx);
    if isStart                                % start z podkladki: z ok. 14 mm na 9 mm w t = 1 s
        tz = [1; tz(:)]; rz = [r(1); rz(:)]; r0 = [14; r0(:)];
    end
    tz = tz(:); rz = rz(:); r0 = r0(:);
    tk = [tz(2:end); t(end)];
    szary = [0.86 0.86 0.86]; ciemny = [0.35 0.35 0.35];
    hB = gobjects(1);
    for i = 1:numel(tz)
        b = max(0.05 * abs(rz(i) - r0(i)), bandMin);
        hp = patch(ax, [tz(i) tk(i) tk(i) tz(i)], [rz(i)-b rz(i)-b rz(i)+b rz(i)+b], szary, 'EdgeColor', 'none');
        if i == 1, hB = hp; else, set(hp, 'HandleVisibility', 'off'); end
        plot(ax, [tz(i) tk(i)], (rz(i) - b) * [1 1], '--', 'Color', ciemny, 'LineWidth', 0.6, 'HandleVisibility', 'off');
        plot(ax, [tz(i) tk(i)], (rz(i) + b) * [1 1], '--', 'Color', ciemny, 'LineWidth', 0.6, 'HandleVisibility', 'off');
    end
end

function rysujCzasObliczen(plikCsv, C)
    if ~isfile(plikCsv)
        warning('Brak pliku %s. Najpierw uruchom tabele_rozdz6.m.', plikCsv);
        return
    end
    T = readtable(plikCsv, 'ReadRowNames', true, 'VariableNamingRule', 'preserve');
    nazwy = T.Properties.RowNames;
    M = [T{:, 1}, T{:, 2}];                   % sredni i maksymalny czas [us]
    fig = figure('Units', 'centimeters', 'Position', [2 2 C.SZER C.WYS], 'Color', 'w');
    ax = axes(fig); hold(ax, 'on');
    x = categorical(nazwy); x = reordercats(x, nazwy);
    hb = bar(ax, x, M, 'grouped');
    hb(1).FaceColor = [0.25 0.45 0.70]; hb(2).FaceColor = [0.80 0.80 0.80];
    ylabel(ax, 'Czas wykonania [\mus]');
    grid(ax, 'on'); box(ax, 'on'); set(ax, 'FontSize', C.FONT);
    legend(ax, {'średni', 'maksymalny'}, 'Location', 'northwest', 'Box', 'off');
    przecinki(ax);
    zapiszRysunek(fig, 'rys_6_11_czas_obliczen', C);
end

function f = znajdzPlik(C, reg, test)
    k = find(strcmp(C.REG(:, 1), reg), 1);
    wz = sprintf('%sTEST%d_%s.csv', C.REG{k, 3}, C.REP, test);
    L = dir(fullfile(C.REG{k, 2}, '**', wz));
    L = L(~contains({L.folder}, 'KOSZ'));
    if isempty(L), error('Nie znaleziono pliku %s w folderze %s', wz, C.REG{k, 2}); end
    f = fullfile(L(1).folder, L(1).name);
end

function D = loadTrace(f)
    T = readtable(f, 'VariableNamingRule', 'preserve');
    D.t = (T{:, 2} - T{1, 2}) / 1000;
    D.y = T{:, 'MagLev_DB.Position_m'} * 1e3;
    D.r = T{:, 'MagLev_DB.Setpoint_m'} * 1e3;
end

function przecinki(ax)
    drawnow;
    if isnumeric(ax.XTick) && ~isa(ax.XAxis, 'matlab.graphics.axis.decorator.CategoricalRuler')
        ax.XTickLabel = strrep(ax.XTickLabel, '.', ',');
    end
    ax.YTickLabel = strrep(ax.YTickLabel, '.', ',');
end

function zapiszRysunek(fig, nazwa, C)
    figure(fig); drawnow;
    exportgraphics(fig, fullfile(C.OUT, [nazwa '.pdf']), 'ContentType', 'vector', 'BackgroundColor', 'white');
    fPng = fullfile(C.OUT, [nazwa '.png']);
    exportgraphics(fig, fPng, 'Resolution', 300, 'BackgroundColor', 'white');
    I = imread(fPng);
    if mean(I(:)) < 50
        warning('Czarny plik PNG (%s), ponowny zapis funkcja print.', nazwa);
        set(fig, 'InvertHardcopy', 'off', 'PaperPositionMode', 'auto');
        print(fig, fPng, '-dpng', '-r300');
    end
end
