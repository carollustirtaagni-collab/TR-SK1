% TEST_CEL  Uji fungsi komputasi Control Engineering Lab (tanpa GUI).
%   >> test_cel
C = 'ControlEngineeringLab';
syms t s

% Laplace & invers
R = feval([C '.laplaceSteps'], 'exp(-2t)*sin(3*t) + t^2');
assert(isAlways(simplify(R.F - (3/((s+2)^2+9) + 2/s^3)) == 0))
R = feval([C '.invLaplaceSteps'], '(s+3)/(s^3+6*s^2+11*s+6)');
assert(isAlways(simplify(R.f - (exp(-t) - exp(-2*t))) == 0))      % (s+3) cancels
R = feval([C '.invLaplaceSteps'], 'exp(-2*s)/s');
assert(isAlways(subs(R.f, t, 3) == 1) && isAlways(subs(R.f, t, 1) == 0))

% pecahan parsial (pole berulang + improper)
R = feval([C '.partialFraction'], '[1 0 0 1]', '[1 3 2]');
[r, p, k] = residue([1 0 0 1], [1 3 2]);
assert(norm(R.r - r) < 1e-9 && norm(R.k - k) < 1e-9)
R = feval([C '.partialFraction'], '1', '[1 2 1 0]');          % 1/(s(s+1)^2)
assert(numel(R.p) == 3)

% input tidak valid harus error
bad = {'', 'x+t', 'system(1)', 'sin(t', 't;delete'};
for i = 1:numel(bad)
    try, feval([C '.laplaceSteps'], bad{i}); error('lolos:%s', bad{i}); catch e, assert(~startsWith(e.message, 'lolos')), end
end
try, feval([C '.parseTf'], '[1 2 3]', '[1 2]', true); error('lolos'); catch e, assert(contains(e.message, 'improper')), end
try, feval([C '.parseVector'], '[1 a]', 'Num'); error('lolos'); catch e, assert(contains(e.message, 'angka')), end

% root locus: G = 1/(s(s+1)(s+2)) -> K kritis = 6, omega = sqrt(2)
kc = feval([C '.criticalGains'], 1, [1 3 2 0], linspace(0, 20, 50));
assert(abs(kc - 6) < 1e-6)
assert(strcmp(feval([C '.classifyStability'], feval([C '.clPoles'], 1, [1 3 2 0], 2)), 'stable'))
assert(strcmp(feval([C '.classifyStability'], feval([C '.clPoles'], 1, [1 3 2 0], 6)), 'marginal'))
assert(strcmp(feval([C '.classifyStability'], feval([C '.clPoles'], 1, [1 3 2 0], 10)), 'unstable'))
assert(strcmp(feval([C '.classifyStability'], [1i; -1i; 1i; -1i]), 'unstable'))   % pole jω berulang

% PID: integral menghilangkan steady-state error
G = tf(1, [1 3 2]);
m = feval([C '.responseMetrics'], feedback(feval([C '.buildController'], 10, 0, 0, [1 0 0], 0.01) * G, 1), 1);
assert(abs(m(5) - 2/12) < 1e-9)                                   % ess P = 1/(1+Kp*G(0))
m = feval([C '.responseMetrics'], feedback(feval([C '.buildController'], 10, 5, 1, [1 1 1], 0.01) * G, 1), 1);
assert(abs(m(5)) < 1e-9)
assert(strcmp(feval([C '.configName'], true, false, true), 'PD'))

% Black box: model harus fit > 90 % dan memilih orde 2
run(fullfile(fileparts(mfilename('fullpath')), 'make_blackbox_data.m'));
D = feval([C '.readIOData'], fullfile(fileparts(mfilename('fullpath')), 'data', 'blackbox_data.csv'));
R = feval([C '.identifySystem'], D, 'auto');
assert(strcmp(R.models{R.best}.name, 'Orde 2') && R.models{R.best}.fit > 90)
fprintf('%s\n', R.steps{:});

disp('SEMUA TES LULUS')
h = feval([C '.ruleHint'], str2sym('sin(3*t)*exp(-2*t)'), 't');
assert(~any(contains(h, 'Perkalian dengan t')))
h = feval([C '.ruleHint'], str2sym('t*exp(-t)'), 't');
assert(any(contains(h, 'Perkalian dengan t')))
disp('TES HINT LULUS')
