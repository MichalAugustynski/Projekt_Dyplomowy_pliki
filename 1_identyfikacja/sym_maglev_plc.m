function [t, ym, hit] = sym_maglev_plc(p, pl, rfun, y0, T, sigV)
% Symulacja obiektu z torem sygnalow S7-1500 i regulatorem PID 2DOF (do identyfikacji).
%   p = [|Kp| |Ki| |Kd| b N], pl - parametry obiektu, rfun = @(t) wartosc zadana [m],
%   y0 - polozenie poczatkowe [m], T - czas symulacji [s], sigV - szum czujnika [V].
%   ym - polozenie mierzone przez PLC [m], hit - uderzenie kuli w cewke lub podkladke.
persistent Ug pp
if isempty(Ug)
    tab_d = [0.000 0.581 1.162 1.744 2.325 2.906 3.488 3.778 4.069 4.359 4.650 4.941 ...
             5.231 5.522 5.812 6.103 6.394 6.684 6.975 7.556 8.138 8.719 9.300 9.881 ...
             10.462 11.044 11.625 12.206 12.788 13.369 13.950 14.531 15.112 15.694 ...
             16.275 16.856 17.438 18.019 18.600 19.181 19.763 20.344];
    tab_U = [9.415 9.292 8.934 8.608 8.319 7.993 7.595 7.342 7.089 6.836 6.547 6.221 ...
             5.932 5.628 5.299 4.966 4.612 4.250 3.888 3.064 2.232 1.309 0.354 -0.604 ...
             -1.555 -2.459 -3.328 -4.087 -4.810 -5.425 -5.968 -6.460 -6.861 -7.234 ...
             -7.487 -7.668 -7.758 -7.831 -7.874 -7.885 -7.888 -7.888];
    Ug = interp1(tab_d*1e-3, tab_U, (0:20000)'*1e-6, 'linear', 'extrap');
    pp = [-1.0137315e-7 6.2798338e-7 1.6171954e-6 -2.5684548e-5 -6.4785506e-4 9.6420655e-3];
end
FF = 0.3982216649236119;  Ts = 1e-3;  nsub = 4;  h = Ts/nsub;  n = round(T/Ts);
g = pl.g;  m = pl.m;  A = pl.F1/pl.F2;  F2 = pl.F2;  ki = pl.ki;  ci = pl.ci;  fi = pl.fi;  S = pl.S;
be = pl.beta;  nds = round(pl.td/h);
Pg = -p(1);  Ig = -p(2);  Dg = -p(3);  b = p(4);  N = p(5);  Kr = Pg*(b - 1);
uof  = @(x) Ug(min(max(round(x*1e6)+1, 1), 20001));
poly = @(U) ((((pp(1)*U + pp(2))*U + pp(3))*U + pp(4))*U + pp(5))*U + pp(6);

% stan ustalony na poczatkowej wartosci zadanej
r0 = rfun(0);  x1 = y0;  x2 = 0;
for it = 1:4
    ym0 = poly(round(uof(x1)*27648/10)*10/27648);
    x1  = x1 - (ym0 - r0);
end
x3 = sqrt(m*g/A)*exp(x1/(2*F2) + be*(x1-0.009)^2/2);  ueq = (x3 - ci)/(5*ki);
Iint = ueq - FF - Kr*r0;  xf = -ym0;
buf  = ueq*ones(1, pl.nd + 1);  xa = x3;
dbuf = (ki*5*buf(1) + ci)*ones(1, nds + 1);
U0 = uof(x1);  abuf = U0*ones(1,10);  ai_raw = round(U0*27648/10);  q = 0;
raw_prev = NaN;  yk1 = y0;  yk2 = y0;
if sigV > 0
    rs = RandStream('mt19937ar','Seed',0);  nz = sigV*randn(rs, n*nsub, 1);
else
    nz = zeros(n*nsub, 1);
end

t = (0:n-1)'*Ts;  ym = zeros(n,1);  hit = false;
for k = 1:n
    % PLC: odczyt AI, wielomian, ekstrapolacja nieodswiezonej probki, PID 2DOF
    r = rfun(t(k));
    raw = ai_raw;  yme = poly(raw*10/27648);
    if raw == raw_prev, yme = 2*yk1 - yk2; end
    yk2 = yk1;  yk1 = yme;  raw_prev = raw;
    wv = -yme;  xd = N*(wv - xf);
    v  = Pg*(b*r - yme) + Iint + Dg*xd;
    vs = min(max(v, -FF), 1 - FF);
    dI = Ig*(r - yme);
    if v ~= vs && (v - vs)*dI > 0, dI = 0; end
    if yme > 0.0135 - 0.00015, dI = 0; end
    Iint = Iint + Ts*dI;
    xf   = xf + Ts*N*(wv - xf);
    uk = min(max(FF + vs, 0), 1);
    ym(k) = yme;
    % PWM -> prad cewki (inercja tau(x1), opoznienie td) -> ruch kuli, RK4 z krokiem 0,25 ms
    buf = [buf(2:end) uk];  kV = ki*5*buf(1) + ci;
    for s = 1:nsub
        if nds > 0, dbuf = [dbuf(2:end) kV]; kVd = dbuf(1); else, kVd = kV; end
        if pl.tau > 0
            ta = max(pl.tau*exp(-(x1 - 0.009)/pl.lam), 1e-4);
            if ta > h, xa = xa + h*(kVd - xa)/ta; else, xa = kVd; end
            ref = xa;
        else
            ref = kVd;
        end
        a1 = x2;  b1 = g - x3^2*A*exp(-x1/F2 - be*(x1-0.009)^2)/m;  c1 = min(max((ref - x3)/fi, -S), S);
        xa_ = x1+0.5*h*a1; xb = x2+0.5*h*b1; xc = x3+0.5*h*c1;
        a2 = xb;  b2 = g - xc^2*A*exp(-xa_/F2 - be*(xa_-0.009)^2)/m;  c2 = min(max((ref - xc)/fi, -S), S);
        xa_ = x1+0.5*h*a2; xb = x2+0.5*h*b2; xc = x3+0.5*h*c2;
        a3 = xb;  b3 = g - xc^2*A*exp(-xa_/F2 - be*(xa_-0.009)^2)/m;  c3 = min(max((ref - xc)/fi, -S), S);
        xa_ = x1+h*a3; xb = x2+h*b3; xc = x3+h*c3;
        a4 = xb;  b4 = g - xc^2*A*exp(-xa_/F2 - be*(xa_-0.009)^2)/m;  c4 = min(max((ref - xc)/fi, -S), S);
        x1 = x1 + h/6*(a1+2*a2+2*a3+a4);
        x2 = x2 + h/6*(b1+2*b2+2*b3+b4);
        x3 = x3 + h/6*(c1+2*c2+2*c3+c4);
        if x1 <= 0.001, x1 = 0.001; x2 = max(x2,0); hit = true; end
        if x1 >= 0.015, x1 = 0.015; x2 = min(x2,0); hit = true; end
        x3 = min(max(x3, pl.x3lo), pl.x3hi);
        q = q + 1;
        abuf(mod(q-1,10) + 1) = uof(x1) + nz(q);
        if mod(q,5) == 0, ai_raw = round(mean(abuf)*27648/10); end
    end
end
end
