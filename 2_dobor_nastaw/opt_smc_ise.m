% Dobor nastaw SMC wedlug kryterium ISE.
% Wynik: opt_smc_ise.mat, x = [lam k kI Tr K N], Phi = K/k.
clc; clear;
nazwy = {'lam', 'k', 'kI', 'Tr', 'K', 'N'};
lo    = [0.1 0.1 0 0.001 0.01 1];
hi    = [Inf Inf Inf Inf Inf 1999];
krok  = [5 20 60 0.02 3 300];
reg   = @(x) struct('typ','smc', 'lam',x(1), 'k',x(2), 'kI',x(3), 'Tr',x(4), 'K',x(5), 'N',x(6));
J     = @(x) maglev_koszt(reg(x), 'ISE', true);

% punkty startowe: 2 najlepsze punkty siatki i optimum wedlug kryterium ITAE
[~, Xs] = porownaj(J, nazwy, struct('lam', [10 20 40], 'k', [30 60 120], 'kI', [30 100 300]), ...
                   struct('Tr', 0.05, 'K', 10, 'N', 1000));
starty = [Xs(1,:); Xs(2,:); 24.231 77.188 152.86 0.0718 7.6491 1788];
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

fprintf('\nSMC ISE:  lam = %.3f  K = %.4f  Phi = %.5f (k = %.3f)  kI = %.3f  Tr = %.4f  N = %.0f  (J = %.4f)\n', ...
        x(1), x(5), x(5)/x(2), x(2), x(3), x(4), x(6), Jmin);
save('opt_smc_ise.mat', 'x');
