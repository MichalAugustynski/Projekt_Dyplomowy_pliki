function [t, y, ym, u, hit] = maglev_sym(reg, wariant, r0, r1, T, start)
% Symulacja ukladu regulacji: model zidentyfikowany + tor sygnalow S7-1500 + regulator.
%   reg     - regulator: reg.typ = 'pid' | 'fis' | 'adrc' | 'smc' 
%   wariant - 'nom' (model nominalny), 'tau' (tau x1,15), 'td' (td + 0,5 ms), 'tau17' (tau x1,7)
%   start   - false: stan ustalony na r0 i skok na r1 w chwili 0,2 s, true: start kuli z podkladki
%   y - polozenie rzeczywiste, ym - polozenie mierzone przez PLC, u - sterowanie, hit - upadek kuli
pl = struct('F1',0.003974745330199837, 'F2',0.009301356488357181, 'ki',0.6442134217906976, ...
            'ci',0.5850323971826976, 'beta',3276.015782548551, 'x3lo',0.7024563594090056, ...
            'x3hi',3.442316612285222, 'tau',0.018017844643632274, 'lam',0.007299701814208932, ...
            'td',0.00045247488092905536);
switch wariant
    case 'tau',   pl.tau = 1.15*pl.tau;
    case 'tau17', pl.tau = 1.7*pl.tau;
    case 'td',    pl.td  = pl.td + 0.5e-3;
end
Ts = 1e-3;  h = Ts/4;  n = round(T/Ts);  g = 9.81;  m = 0.057;
fi = 0.6263e-3;  S = 300;  A = pl.F1/pl.F2;  nds = round(pl.td/h);

if ~start
    x1 = r0;
    for it = 1:4
        ym0 = poly5(round(Uof(x1)*27648/10)*10/27648);  x1 = x1 - (ym0 - r0);
    end
    x3 = sqrt(m*g/A)*exp(x1/(2*pl.F2) + pl.beta*(x1 - 0.009)^2/2);  ueq = (x3 - pl.ci)/(5*pl.ki);
else
    x1 = 0.015;  x3 = pl.x3lo;  ueq = 0;  ym0 = poly5(round(Uof(x1)*27648/10)*10/27648);
end
x2 = 0;
st = reg_init(reg, ym0, r0, ueq, start);
buf = ueq*ones(1,3);  xa = x3;  dbuf = (pl.ki*5*ueq + pl.ci)*ones(1, nds + 1);
U0 = Uof(x1);  abuf = U0*ones(1,10);  ai_raw = round(U0*27648/10);  q = 0;
raw_prev = NaN;  yk1 = ym0;  yk2 = ym0;
nz = 0.015*szum(4*n);
t = (0:n-1)'*Ts;  y = zeros(n,1);  ym = zeros(n,1);  u = zeros(n,1);  hit = false;

for k = 1:n
    if t(k) >= 0.2, r = r1; else, r = r0; end
    % PLC: odczyt AI, wielomian, ekstrapolacja nieodswiezonej probki, regulator
    raw = ai_raw;  yme = poly5(raw*10/27648);
    if raw == raw_prev, yme = 2*yk1 - yk2; end
    yk2 = yk1;  yk1 = yme;  raw_prev = raw;
    [uk, st] = reg_krok(reg, st, yme, r);
    uk = min(max(uk, 0), 1);
    y(k) = x1;  ym(k) = yme;  u(k) = uk;
    % PWM (opoznienie 2 probki) -> prad cewki -> ruch kuli, RK4 z krokiem 0,25 ms
    buf = [buf(2:end) uk];  kV = pl.ki*5*buf(1) + pl.ci;
    for s = 1:4
        if nds > 0, dbuf = [dbuf(2:end) kV]; kVd = dbuf(1); else, kVd = kV; end
        ta = max(pl.tau*exp(-(x1 - 0.009)/pl.lam), 1e-4);
        xa = xa + h*(kVd - xa)/ta;
        [a1, b1, c1] = f(x1, x2, x3, xa, pl, A, g, m, fi, S);
        [a2, b2, c2] = f(x1+0.5*h*a1, x2+0.5*h*b1, x3+0.5*h*c1, xa, pl, A, g, m, fi, S);
        [a3, b3, c3] = f(x1+0.5*h*a2, x2+0.5*h*b2, x3+0.5*h*c2, xa, pl, A, g, m, fi, S);
        [a4, b4, c4] = f(x1+h*a3, x2+h*b3, x3+h*c3, xa, pl, A, g, m, fi, S);
        x1 = x1 + h/6*(a1+2*a2+2*a3+a4);  x2 = x2 + h/6*(b1+2*b2+2*b3+b4);  x3 = x3 + h/6*(c1+2*c2+2*c3+c4);
        if x1 <= 0.001, x1 = 0.001; x2 = max(x2, 0); hit = true; end
        if x1 >= 0.015, x1 = 0.015; x2 = min(x2, 0); hit = hit || ~start; end
        x3 = min(max(x3, pl.x3lo), pl.x3hi);
        q = q + 1;  abuf(mod(q-1, 10) + 1) = Uof(x1) + nz(q);
        if mod(q, 5) == 0
            sa = 0; for j = 1:10, sa = sa + abuf(j); end
            ai_raw = round(sa/10*27648/10);
        end
    end
end
end

%% regulatory
function st = reg_init(reg, ym0, r0, ueq, start)
FF = 0.3982216649236119;
switch reg.typ
    case {'pid', 'fis'}
        if strcmp(reg.typ, 'pid'), Kr = reg.P*(1 - reg.b);  c = reg.c; else, Kr = reg.Kr;  c = 0; end
        if ~start, st.I = ueq - FF - Kr*r0;  st.xf = c*r0 - ym0;
        else,      st.I = ueq_plc(r0) - FF - Kr*r0;  st.xf = c*r0 - 0.010;
        end
        st.Kr = Kr;  st.c = c;
    case 'adrc'
        st.z1 = ym0;  st.z2 = 0;  st.z3 = 0;  st.ua = 0;  st.uf = 0;
        if ~start, st.rf = r0; else, st.rf = ym0; end
    case 'smc'
        if ~start, st.uI = ueq - ueq_plc(r0);  st.xf = ym0;  st.rf = r0;
        else,      st.uI = 0;  st.xf = ym0;  st.rf = ym0;
        end
end
end

function [u, st] = reg_krok(reg, st, y, r)
Ts = 1e-3;  FF = 0.3982216649236119;
switch reg.typ
    case {'pid', 'fis'}
        w  = st.c*r - y;
        xd = reg.N*(w - st.xf);
        if strcmp(reg.typ, 'pid')
            v = -reg.P*(reg.b*r - y) + st.I - reg.D*xd;
        else
            p = reg.PD;                                % [Pb Ps Pd Db Ds Dd]
            yn = min(max((y - 0.009)/0.003, -1), 1);
            wb = max(0, -yn);  wd = max(0, yn);  ws = 1 - wb - wd;
            Pe = wb*p(1) + ws*p(2) + wd*p(3);  De = wb*p(4) + ws*p(5) + wd*p(6);
            E = min(max(r - y, -0.01), 0.01);  DE = min(max(xd, -10), 10);
            v = -(Pe*E + De*DE) + st.Kr*r + st.I;
        end
        vs = min(max(v, -FF), 1 - FF);
        dI = -reg.I*(r - y);
        if v ~= vs && (v - vs)*dI > 0, dI = 0; end
        if y > 0.0135 - 0.00015, dI = 0; end
        st.I = st.I + Ts*dI;  st.xf = st.xf + Ts*reg.N*(w - st.xf);
        u = FF + vs;
    case 'adrc'
        b0 = -reg.kb*b0_model();  wc = reg.wc;  wo = reg.wo;
        st.rf = st.rf + Ts/reg.Tr*(r - st.rf);
        e = y - st.z1;
        z1 = st.z1 + Ts*(st.z2 + 3*wo*e);
        z2 = st.z2 + Ts*(st.z3 + 3*wo*wo*e + b0*st.uf);
        z3 = st.z3 + Ts*(wo^3*e);
        st.z1 = z1;  st.z2 = z2;  st.z3 = z3;
        v = (wc*wc*(st.rf - z1) - 2*wc*z2 - z3)/b0;
        st.ua = min(max(v, -FF), 1 - FF);
        st.uf = st.uf + Ts/reg.Tf*(st.ua - st.uf);
        u = FF + st.ua;
    case 'smc'
        K = reg.K;  Phi = K/reg.k;  b = b0_model();  Lb = 2*0.009301356488357181;
        st.rf = st.rf + Ts/reg.Tr*(r - st.rf);
        yd = reg.N*(y - st.xf);  st.xf = st.xf + Ts*yd;
        sv = yd + reg.lam*(y - st.rf);
        sa = min(max(sv/Phi, -1), 1);
        by = b*exp(-(min(max(y, 0.004), 0.014) - 0.009)/Lb);
        v = ueq_plc(st.rf) + st.uI + (reg.lam*yd + K*sa)/by;
        u = min(max(v, 0), 1);
        dI = reg.kI*sv/by;
        if v ~= u && (v - u)*dI > 0, dI = 0; end
        if y > 0.0135 - 0.00015, dI = 0; end
        st.uI = st.uI + Ts*dI;
end
end

function b = b0_model()
% |b0| w punkcie 9 mm (34,06)
F1 = 0.003974745330199837;  F2 = 0.009301356488357181;  ki = 0.6442134217906976;
i9 = sqrt(0.057*9.81*F2/F1)*exp(0.009/(2*F2));  b = 2*9.81/i9*5*ki;
end

function u = ueq_plc(r)
% wypelnienie rownowagi, ten sam wzor co w OB30
u = (sqrt(0.057*9.81*0.006/0.0142*exp(r/0.006)) - 0.0367586)/(5*0.5432595);
end

%% obiekt i czujnik
function [dx1, dx2, dx3] = f(x1, x2, x3, iref, pl, A, g, m, fi, S)
dx1 = x2;
dx2 = g - x3*x3*A*exp(-x1/pl.F2 - pl.beta*(x1 - 0.009)^2)/m;
dx3 = min(max((iref - x3)/fi, -S), S);
end

function U = Uof(x)
% napiecie czujnika [V] w funkcji polozenia [m] (zmierzona charakterystyka)
persistent UG
if isempty(UG)
    d = [0.000 0.581 1.162 1.744 2.325 2.906 3.488 3.778 4.069 4.359 4.650 4.941 5.231 5.522 5.812 6.103 ...
         6.394 6.684 6.975 7.556 8.138 8.719 9.300 9.881 10.462 11.044 11.625 12.206 12.788 13.369 13.950 ...
         14.531 15.112 15.694 16.275 16.856 17.438 18.019 18.600 19.181 19.763 20.344];
    U = [9.415 9.292 8.934 8.608 8.319 7.993 7.595 7.342 7.089 6.836 6.547 6.221 5.932 5.628 5.299 4.966 ...
         4.612 4.250 3.888 3.064 2.232 1.309 0.354 -0.604 -1.555 -2.459 -3.328 -4.087 -4.810 -5.425 -5.968 ...
         -6.460 -6.861 -7.234 -7.487 -7.668 -7.758 -7.831 -7.874 -7.885 -7.888 -7.888];
    UG = interp1(d*1e-3, U, (0:20000)'*1e-6);
end
U = UG(min(max(round(x*1e6), 0), 20000) + 1);
end

function y = poly5(U)
% wielomian czujnika w PLC: polozenie [m] z napiecia [V]
y = ((((-1.0137315e-7*U + 6.2798338e-7)*U + 1.6171954e-6)*U - 2.5684548e-5)*U - 6.4785506e-4)*U + 9.6420655e-3;
end

function z = szum(n)
% szum czujnika N(0,1), zawsze ta sama sekwencja (Park-Miller + Box-Muller)
persistent Z
if isempty(Z)
    Z = zeros(24000, 1);  s = 12345;
    for i = 1:numel(Z)
        s = mod(16807*s, 2147483647);  u1 = s/2147483647;
        s = mod(16807*s, 2147483647);  u2 = s/2147483647;
        Z(i) = sqrt(-2*log(u1))*cos(2*pi*u2);
    end
end
z = Z(1:n);
end
