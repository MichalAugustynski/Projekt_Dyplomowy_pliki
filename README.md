# Sterowanie modelem fizycznym magnetycznej lewitacji z wykorzystaniem sterownika PLC S7-1500

## 1_identyfikacja

| Plik | Opis |
|---|---|
| `identyfikacja.m` | identyfikacja modelu na przebiegach z PLC; wypisuje parametry modelu (tab. 3.3) i model zlinearyzowany (tab. 3.2) |
| `sym_maglev_plc.m` | symulacja obiektu z torem sygnałów S7-1500 i regulatorem PID 2DOF |
| `charakterystyka_czujnika.m` | błąd wielomianu czujnika i czułość czujnika |
| `dane/` | przebiegi Trace użyte w identyfikacji |

## 2_dobor_nastaw

| Plik | Opis |
|---|---|
| `maglev_sym.m` | symulator: model zidentyfikowany, tor sygnałów S7-1500, regulatory PID, FIS, ADRC, SMC |
| `maglev_koszt.m` | wskaźnik jakości J (ISE lub ITAE) z zestawu testów symulacyjnych |
| `porownaj.m` | etap 1: porównanie 27 kombinacji trzech nastaw |
| `optymalizuj.m` | etap 2: metoda Neldera-Meada z ograniczeniami nastaw |
| `opt_pid_ise.m`, `opt_pid_itae.m` | nastawy PID 2DOF według ISE i ITAE |
| `opt_fis_ise.m` | nastawy regulatora rozmytego (warianty `reguly` i `opt`) |
| `opt_adrc_ise.m`, `opt_smc_ise.m` | nastawy ADRC i SMC |

Skrypty `opt_*.m` zapisują nastawy do plików `.mat`.

## 3_simulink

| Plik | Opis |
|---|---|
| `Model_MagLev_PID_2DOF_b_rozne.slx` | model INTECO z regulatorem PID 2DOF (`init_MagLev.m`) |
| `Model_MagLev_PID_2DOF_wgrywany.slx` | generacja kodu PID (`init_MagLev.m`) |
| `Model_MagLev_fis_wgrywany.slx` | generacja kodu regulatora rozmytego (`init_MagLev_fuzzy.m`) |
| `Model_MagLev_adrc.slx` | ADRC na modelu zidentyfikowanym (`init_MagLev_adrc.m`) |
| `Model_MagLev_adrc_wgrywany.slx` | generacja kodu ADRC (`init_MagLev_adrc.m`) |
| `init_MagLev_smc.m` | zmienne modelu SMC |
| `bloki_MATLAB_Function/` | kod bloków MATLAB Function (FIS, ADRC, SMC) |

Przed symulacją lub generacją kodu należy uruchomić odpowiedni skrypt `init_*.m`. Parametry bloków MATLAB Function mają *Scope = Parameter*, dlatego po każdej zmianie nastaw kod generuje się ponownie.

## 4_wyniki_badan

| Plik | Opis |
|---|---|
| `tabele_rozdz6.m` | wskaźniki jakości z przebiegów zarejestrowanych na stanowisku (tabele rozdziału 6) |

Pliki Trace z badań nie są częścią repozytorium. Ścieżkę do nich ustawia zmienna `ROOT` na początku skryptu.
