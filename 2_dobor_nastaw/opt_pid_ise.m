% Dobor nastaw PID 2DOF wedlug kryterium ISE.
% Wynik: opt_pid_ise.mat, x = [Kp Ki Kd b c N] (wartosci bezwzgledne, na PLC Kp, Ki, Kd sa ujemne).
clc; clear;
nazwy = {'Kp', 'Ki', 'Kd', 'b', 'c', 'N'};
lo    = [0 0 0 0 0 1];
hi    = [Inf Inf Inf Inf Inf 1999];          % N*Ts < 2: filtr pochodnej (Euler, Ts = 1 ms) stabilny
krok  = [10 30 1.0 0.25 0.25 300];
reg   = @(x) struct('typ','pid', 'P',x(1), 'I',x(2), 'D',x(3), 'b',x(4), 'c',x(5), 'N',x(6));
J     = @(x) maglev_koszt(reg(x), 'ISE');

% etap 1: siatka Kp, Kd, b;  etap 2: Nelder-Mead z punktu siatki i z nastaw uzywanych na stanowisku
x0 = porownaj(J, nazwy, struct('Kp', [45 60 75], 'Kd', [2 3.5 5], 'b', [0 0.25 0.5]), ...
              struct('Ki', 60, 'c', 0, 'N', 1500));
[x1, J1] = optymalizuj(J, x0, krok, lo, hi, 200);
[x2, J2] = optymalizuj(J, [58 50 3.5 0.30 0 1700], krok, lo, hi, 200);
if J2 < J1, x = x2; else, x = x1; end
[x, Jmin] = optymalizuj(J, x, krok, lo, hi, 200);

fprintf('\nPID ISE:  Kp = %.3f  Ki = %.3f  Kd = %.4f  b = %.4f  c = %.4f  N = %.0f  (J = %.4f)\n', ...
        -x(1), -x(2), -x(3), x(4), x(5), x(6), Jmin);
save opt_pid_ise.mat x
