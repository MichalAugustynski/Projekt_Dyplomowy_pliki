% Dobor nastaw regulatora rozmytego TS (3 reguly) wedlug kryterium ISE, start: wszystkie reguly = PID ISE.
%   wariant = 'reguly' - regula Srodek = PID ISE, optymalizowane P i D regul Blisko i Daleko
%   wariant = 'opt'    - wszystkie wspolczynniki: Pb Ps Pd Db Ds Dd Ki Kr N
% Wynik: opt_fis_ise_<wariant>.mat (PD = [Pb Ps Pd Db Ds Dd], Ki, Kr, N).
clc; clear;
wariant = 'opt';
P = [57.307 87.995 3.1299 0.2640 0.0217 1745];              % PID ISE
if exist('opt_pid_ise.mat', 'file') == 2, S = load('opt_pid_ise.mat');  P = S.x(:)'; end
Kr0 = P(1)*(1 - P(4));
switch wariant
    case 'reguly'
        x0 = [P(1) P(3) P(1) P(3)];  krok = [10 1 10 1];  lo = zeros(1, 4);  hi = Inf(1, 4);  me = [200 100];
        reg = @(x) struct('typ','fis', 'PD',[x(1) P(1) x(3) x(2) P(3) x(4)], 'I',P(2), 'Kr',Kr0, 'N',P(6));
    case 'opt'
        x0 = [P(1) P(1) P(1) P(3) P(3) P(3) P(2) Kr0 P(6)];  krok = [10 10 10 1 1 1 30 10 300];
        lo = [zeros(1, 8) 1];  hi = [Inf(1, 8) 1999];  me = [350 150];
        reg = @(x) struct('typ','fis', 'PD',x(1:6), 'I',x(7), 'Kr',x(8), 'N',x(9));
end
J = @(x) maglev_koszt(reg(x), 'ISE', true);

% Nelder-Mead i ponowny start od wyniku
[x1, J1]  = optymalizuj(J, x0, krok, lo, hi, me(1));
[x, Jmin] = optymalizuj(J, x1, krok, lo, hi, me(2));
if J1 < Jmin, x = x1;  Jmin = J1; end

R = reg(x);  PD = R.PD;  Ki = R.I;  Kr = R.Kr;  N = round(R.N);
fprintf('\nFIS %s:  Blisko P = %.3f D = %.4f | Srodek P = %.3f D = %.4f | Daleko P = %.3f D = %.4f\n', wariant, PD([1 4 2 5 3 6]));
fprintf('Ki = %.3f  Kr = %.4f  N = %d  (J = %.4f)\n', Ki, Kr, N, Jmin);
save(['opt_fis_ise_' wariant '.mat'], 'PD', 'Ki', 'Kr', 'N');
