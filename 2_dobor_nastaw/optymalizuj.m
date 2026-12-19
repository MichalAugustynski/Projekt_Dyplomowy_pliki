function [x, J, ne, H] = optymalizuj(fun, x0, krok, lo, hi, max_eval)
% Etap 2 doboru nastaw: metoda Neldera-Meada z zadanym krokiem poczatkowym i ograniczeniami nastaw.
%   x0 - punkt startowy, krok - rozmiar simpleksu poczatkowego dla kazdej nastawy,
%   lo, hi - ograniczenia (punkty spoza nich sa przenoszone na granice), max_eval - limit ocen J
%   H - najlepszy punkt kazdej iteracji, wiersz = [x J]
x0 = x0(:)';  krok = krok(:)';  lo = lo(:)';  hi = hi(:)';  n = numel(x0);
proj = @(x) min(max(x, lo), hi);
S = repmat(proj(x0), n + 1, 1);
for i = 1:n, S(i+1,:) = proj(x0 + krok.*((1:n) == i)); end
F = zeros(n + 1, 1);
for i = 1:n + 1, F(i) = fun(S(i,:)); end
ne = n + 1;  H = zeros(0, n + 1);
while ne < max_eval
    [F, o] = sort(F);  S = S(o,:);  H(end+1,:) = [S(1,:) F(1)]; %#ok<AGROW>
    fprintf('ocena %3d:  J = %.5f   x = %s\n', ne, F(1), mat2str(S(1,:), 5));
    c  = mean(S(1:n,:), 1);
    xr = proj(c + (c - S(end,:)));  fr = fun(xr);  ne = ne + 1;              % odbicie
    if fr < F(1)
        xe = proj(c + 2*(c - S(end,:)));  fe = fun(xe);  ne = ne + 1;       % ekspansja
        if fe < fr, S(end,:) = xe; F(end) = fe; else, S(end,:) = xr; F(end) = fr; end
    elseif fr < F(end-1)
        S(end,:) = xr;  F(end) = fr;
    else
        if fr >= F(end), xc = proj(c + 0.5*(S(end,:) - c));                % kontrakcja
        else,            xc = proj(c + 0.5*(xr - c));
        end
        fc = fun(xc);  ne = ne + 1;
        if fc < min(fr, F(end))
            S(end,:) = xc;  F(end) = fc;
        else                                                                % zmniejszenie simpleksu
            for i = 2:n + 1
                S(i,:) = proj(S(1,:) + 0.5*(S(i,:) - S(1,:)));  F(i) = fun(S(i,:));  ne = ne + 1;
            end
        end
    end
    if max(max(abs((S(2:end,:) - S(1,:))./krok))) < 1e-3 && (max(F) - min(F)) < 1e-4, break; end
end
[J, i] = min(F);  x = S(i,:);
end
