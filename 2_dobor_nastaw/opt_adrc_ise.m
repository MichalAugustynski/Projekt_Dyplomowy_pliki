% Dobor nastaw ADRC wedlug kryterium ISE.

clc; clear;
nazwy = {'wc', 'wo', 'kb', 'Tr', 'Tf'};
lo    = [0.1 0.1 0.01 0.001 0.001];
hi    = [Inf 1999 Inf Inf Inf];
krok  = [5 100 0.2 0.02 0.005];
reg   = @(x) struct('typ','adrc', 'wc',x(1), 'wo',x(2), 'kb',x(3), 'Tr',x(4), 'Tf',x(5));
J     = @(x) maglev_koszt(reg(x), 'ISE', true);

% punkty startowe: 2 najlepsze punkty siatki i optimum wedlug kryterium ITAE
[~, Xs] = porownaj(J, nazwy, struct('wc', [10 20 40], 'wo', [200 400 800], 'kb', [0.5 1 2]), ...
                   struct('Tr', 0.05, 'Tf', 0.018017844643632274));
starty = [Xs(1,:); Xs(2,:); 30.513 550.84 0.5036 0.0013 0.0211];
H = zeros(0, numel(nazwy) + 1);
for s = 1:size(starty, 1)
    [x1, ~, ~, H1]  = optymalizuj(J, starty(s,:), krok, lo, hi, 300);
    [x2, J2, ~, H2] = optymalizuj(J, x1, krok, lo, hi, 150);
    H = [H; H1; H2; x2 J2]; %#ok<AGROW>
end

% wybor: najmniejsze J sposrod punktow, ktore ustalaja sie we wszystkich testach, w ktorych ustala sie PID ISE
P = [57.307 87.995 3.1299 0.2640 0.0217 1745];
if exist('opt_pid_ise.mat', 'file') == 2, S = load('opt_pid_ise.mat');  P = S.x(:)'; end
[~, Wp] = maglev_koszt(struct('typ','pid', 'P',P(1), 'I',P(2), 'D',P(3), 'b',P(4), 'c',P(5), 'N',P(6)), 'ISE', true);
ref = ~isnan([Wp.ts]) & ~[Wp.hit];
[~, o] = sort(H(:, end));  H = H(o,:);
x = [];
for k = 1:size(H, 1)
    [Jk, Wk] = maglev_koszt(reg(H(k, 1:end-1)), 'ISE', true);
    if all(~isnan([Wk(ref).ts])) && ~any([Wk(ref).hit])
        x = H(k, 1:end-1);  Jmin = Jk;  break;
    end
end
if isempty(x), x = H(1, 1:end-1);  Jmin = H(1, end);  warning('Zaden punkt nie spelnia warunku wyboru - podano optimum.'); end

fprintf('\nADRC ISE:  wc = %.3f  wo = %.2f  b0 = %.4f (kb = %.4f)  Tr = %.4f  Tf = %.4f  (J = %.4f)\n', ...
        x(1), x(2), -x(3)*34.0562, x(3), x(4), x(5), Jmin);
save('opt_adrc_ise.mat', 'x');
