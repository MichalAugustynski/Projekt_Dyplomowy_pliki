function [x0, X, J] = porownaj(fun, nazwy, siatka, baza)
% Etap 1 doboru nastaw: porownanie 27 kombinacji trzech nastaw (ndgrid), pozostale nastawy z 'baza'.
%   x0 - najlepszy punkt (start etapu 2), X i J - wszystkie punkty posortowane wedlug wskaznika J
pola = fieldnames(siatka);
[g1, g2, g3] = ndgrid(siatka.(pola{1}), siatka.(pola{2}), siatka.(pola{3}));
G = sortrows([g1(:) g2(:) g3(:)], [1 2 3]);
X = zeros(size(G,1), numel(nazwy));  J = zeros(size(G,1), 1);
for k = 1:size(G, 1)
    for j = 1:numel(nazwy)
        i = find(strcmp(pola, nazwy{j}));
        if isempty(i), X(k,j) = baza.(nazwy{j}); else, X(k,j) = G(k,i); end
    end
    J(k) = fun(X(k,:));
end
[J, o] = sort(J);  X = X(o,:);  x0 = X(1,:);
fprintf('\nEtap 1 (J >= 10: upadek kuli w ktoryms tescie)\n%s\n', sprintf('%9s', nazwy{:}));
fprintf([repmat('%9.4g', 1, numel(nazwy)) '   J = %8.4f\n'], [X J]');
end
