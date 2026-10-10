% test_remote.m — VER-001: script di test end-to-end per matlab-remote.
% Calcola un valore noto e lo scrive in result.txt nella cartella corrente
% (C:\matlab-remote su Win11), da cui mrun.sh lo recupera su Debian.
v = sum(1:100);
fid = fopen('result.txt', 'w');
fprintf(fid, '%d\n', v);
fclose(fid);
disp(v);
