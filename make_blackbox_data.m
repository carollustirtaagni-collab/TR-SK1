% MAKE_BLACKBOX_DATA  Membuat data uji Black Box (data/blackbox_data.csv).
%   Dosen tidak memberikan data, jadi data disintesis dari sebuah sistem
%   "tersembunyi" + noise pengukuran. Fungsi alih asli SENGAJA hanya ada di
%   skrip ini; aplikasi hanya membaca kolom t, u, y.
rng(7);                                   % hasil dapat direproduksi
Ts = 0.02;  t = (0:Ts:15)';
u  = 2 * (t >= 1);                        % step amplitudo 2 pada t = 1 s
Ghidden = tf(3.2, [1 1.2 2.0]);           % sistem tersembunyi
y  = lsim(Ghidden, u, t) + 0.03 * randn(size(t));
folder = fullfile(fileparts(mfilename('fullpath')), 'data');
if ~isfolder(folder), mkdir(folder); end
writematrix([t u y], fullfile(folder, 'blackbox_data.csv'));
fprintf('Data tersimpan: %d sampel\n', numel(t));
