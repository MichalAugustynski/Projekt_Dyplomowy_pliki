function [J, W] = maglev_koszt(reg, wskaznik, start_wolny)
% Wskaznik jakosci J regulatora: suma ISE/dr^2 ('ISE') lub ITAE/|dr| ('ITAE') z testow symulacyjnych
% plus 10 za kazdy upadek kuli. Testy 9->6 i 9->12 mm powtarzane dla obiektu o zmienionych parametrach.
%   start_wolny = true: dodatkowo start z podkladki przy wolniejszym torze sterowania (tau x1,7)
%   W(i).ts - czas ustalania w pasie 0,1 mm (NaN - brak ustalenia), W(i).hit - upadek kuli
if nargin < 3, start_wolny = false; end
%        test         wariant  r0     r1     T [s] start
testy = {'9->8',      'nom',   0.009, 0.008, 2.4,  false;
         '9->6',      'nom',   0.009, 0.006, 3.2,  false;
         '9->12',     'nom',   0.009, 0.012, 6.0,  false;
         'start',     'nom',   0.009, 0.009, 3.0,  true;
         '9->6 tau',  'tau',   0.009, 0.006, 3.2,  false;
         '9->12 tau', 'tau',   0.009, 0.012, 6.0,  false;
         '9->6 td',   'td',    0.009, 0.006, 3.2,  false;
         '9->12 td',  'td',    0.009, 0.012, 6.0,  false};
if start_wolny, testy(end+1,:) = {'start tau17', 'tau17', 0.009, 0.009, 3.0, true}; end
J = 0;  W = struct('test', testy(:,1), 'ts', NaN, 'hit', false);
for i = 1:size(testy, 1)
    [~, wr, r0, r1, T, st] = testy{i,:};
    [t, ~, ym, ~, hit] = maglev_sym(reg, wr, r0, r1, T, st);
    if st, t0 = 0; dr = 0.006; else, t0 = 0.2; dr = abs(r1 - r0); end
    m = t >= t0;  t1 = t(m) - t0;  e = ym(m) - r1;
    if strcmpi(wskaznik, 'ISE'), Jt = sum(e.^2)*1e-3/dr^2; else, Jt = sum(t1.*abs(e))*1e-3/dr; end
    J = J + Jt + 10*hit;
    j = find(abs(e) > 1e-4, 1, 'last');
    if isempty(j), W(i).ts = 0; elseif t1(j) > t1(end) - 0.3, W(i).ts = NaN; else, W(i).ts = t1(j); end
    W(i).hit = hit;
end
end
