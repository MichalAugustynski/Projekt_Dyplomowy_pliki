% Zmienne do Model_MagLev_fis_wgrywany.slx (generacja kodu regulatora rozmytego TS).
% Kazdy wariant wymaga osobnej generacji kodu: 'pid' (reguly = PID ISE), 'reguly', 'opt'.
clc; clear;
wariant = 'opt';
Deq = 0.3982216649236119;     % ta sama wartosc co w FB na PLC

% PD = [Pb Ps Pd Db Ds Dd] (reguly Blisko 6 mm, Srodek 9 mm, Daleko 12 mm), Ki, Kr, Nd
switch wariant
    case 'pid'
        PD = [57.306917252088283 57.306917252088283 57.306917252088283 ...
              3.1299106257946123 3.1299106257946123 3.1299106257946123];
        Ki = -50;  Kr = 40.6;  Nd = 1700;
    case 'reguly'
        PD = [51.65199119 57.30691725 76.28988497 2.70916827 3.12991063 3.52783078];
        Ki = -50;  Kr = 40.6;  Nd = 1700;
    case 'opt'
        PD = [22.69779497 76.05113805 85.87447322 4.99299659 3.12564166 3.42528385];
        Ki = -117.18759234;  Kr = 31.46854235;  Nd = 1747;
end

pole = struct('pid', 'FZ_Kr_pid', 'reguly', 'FZ_Kr_reg', 'opt', 'FZ_Kr_opt');
fprintf('Do MagLev_DB: %s = %.4f, FZ_Wariant = %d\n', pole.(wariant), Kr, find(strcmp(wariant, {'pid', 'reguly', 'opt'})));
