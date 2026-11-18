% SNAP_PAGES  Buka aplikasi, isi contoh di tiap menu, simpan screenshot ke screenshots/.
%   Dipakai untuk verifikasi & bahan BAB IV laporan.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root);
out = fullfile(root, 'screenshots');
if ~isfolder(out), mkdir(out); end
app = ControlEngineeringLab;
f = app.UIFigure;
names = {'login', 'main', 'laplace', 'rlocus', 'pid', 'blackbox', 'profile'};
clickBtn = {'', '', 'Hitung', '', '', 'Identifikasi Sistem', ''};
for i = 1:numel(names)
    app.showPage(names{i}); drawnow;
    if ~isempty(clickBtn{i})
        b = findall(f, 'Type', 'uibutton', 'Text', clickBtn{i});
        b.ButtonPushedFcn(b, []); drawnow;
    end
    pause(2.5);
    exportapp(f, fullfile(out, [names{i} '.png']));
    fprintf('saved %s\n', names{i});
end
app.showPage('login');
disp('Selesai. Aplikasi tetap terbuka untuk dicoba manual.');
