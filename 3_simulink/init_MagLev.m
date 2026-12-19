% Zmienne do Model_MagLev_PID_2DOF_b_rozne.slx (model INTECO z regulatorem PID 2DOF)
% obiekt (model INTECO)
m   = 0.057;                  % [kg]
F1  = 0.0142;                 % [H]
F2  = 0.006;                  % [m]
ki  = 0.5432595;              % [A/V]
ci  = 0.0367586;              % [A]
fi  = 0.0006263;              % [s]
i0  = 0.0345;                 % [A] prad poczatkowy
x1_start = 0.0128065;         % [m] polozenie kuli do chwili t_rel
t_rel    = 0.3;               % [s]

% punkt pracy
x1_0 = 0.009;                 % [m]
Deq  = 0.3982216649236119;    % wypelnienie rownowagi (ta sama wartosc co w FB na PLC)

% PID 2DOF ISE
Kp = -57.307;
Ki = -87.995;
Kd = -3.1299;
N  = 1745;
b  = 0.2640;
c  = 0.0217;

assert(abs(-Kp*(b-1)*x1_0) <= Deq, 'Warunek poczatkowy calki poza ograniczeniem wyjscia PID');
