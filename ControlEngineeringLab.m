classdef ControlEngineeringLab < matlab.apps.AppBase
    % CONTROLENGINEERINGLAB  Tugas Rancang A Sistem Kendali 1 (2026/2027)
    %
    %   Aplikasi GUI berbasis arsitektur MATLAB App Designer
    %   (kelas turunan matlab.apps.AppBase: createComponents + callback).
    %
    %   Menjalankan:  >> ControlEngineeringLab
    %
    %   Menu: Login -> Main Menu -> Laplace Calculator, Root Locus,
    %         PID Control Panel, Black Box (bonus), Developer Profile, Exit.
    %
    %   Pembuat : Carollus Tirta Putra Agni (612024013) - Teknik Elektronika

    % ================================================================
    %  KONSTANTA
    % ================================================================
    properties (Constant, Access = private)
        USERNAME = 'skgampangbanget'
        PASSWORD = 'iwan123'
        DERIV_TF = 0.01            % konstanta filter turunan D: Kd*s/(Tf*s+1)

        C_BG   = [0.95 0.96 0.98]  % latar
        C_HEAD = [0.10 0.16 0.30]  % navy
        C_ACC  = [0.72 0.11 0.18]  % merah marun
        C_CARD = [1 1 1]
    end

    % ================================================================
    %  KOMPONEN
    % ================================================================
    properties (Access = public)
        UIFigure matlab.ui.Figure
    end

    properties (Access = private)
        Pages = struct()

        % Login
        UserField
        PassHtml

        % Laplace
        LapMode
        LapExprField
        LapNumField
        LapDenField
        LapExprRow
        LapPfRow
        LapResultLabel
        LapSteps

        % Root Locus
        RLNumField
        RLDenField
        RLTfLabel
        RLAx
        RLStepAx
        RLSlider
        RLKField
        RLKmaxField
        RLPoleTable
        RLStatusLamp
        RLStatusLabel
        RLInfo
        RLnum
        RLden
        RLViewPts

        % PID
        PIDNumField
        PIDDenField
        PIDTfLabel
        PIDTsimField
        PIDRefField
        PIDConfig
        PIDSlider = struct()   % P/I/D
        PIDEdit   = struct()
        PIDCheck  = struct()
        PIDDistOn
        PIDDistMag
        PIDDistTime
        PIDAxStep
        PIDAxDist
        PIDAxCmp
        PIDTable
        PIDDistInfo
        PIDHistTable
        PIDHistory = cell(0, 10)
        PIDLastRow = {}

        % Black Box
        BBData
        BBModelDrop
        BBAx
        BBAxErr
        BBSteps
        BBFileLabel
    end

    % ================================================================
    %  KONSTRUKTOR
    % ================================================================
    methods (Access = public)
        function app = ControlEngineeringLab
            createComponents(app)
            registerApp(app, app.UIFigure)
            showPage(app, 'login')
            app.UIFigure.Visible = 'on';
            if nargout == 0
                clear app
            end
        end

        function delete(app)
            if isvalid(app.UIFigure)
                delete(app.UIFigure)
            end
        end

        function showPage(app, name)
            f = fieldnames(app.Pages);
            for i = 1:numel(f)
                app.Pages.(f{i}).Visible = strcmp(f{i}, name);
            end
        end
    end

    % ================================================================
    %  PEMBUATAN KOMPONEN GUI
    % ================================================================
    methods (Access = private)

        function createComponents(app)
            app.UIFigure = uifigure('Name', 'Control Engineering Lab', ...
                'Position', [80 60 1280 760], 'WindowState', 'maximized', 'Color', app.C_BG, ...
                'Visible', 'off', 'CloseRequestFcn', @(~,~) app.exitApp());
            try
                theme(app.UIFigure, 'light');   % R2025a: abaikan tema gelap desktop
            catch
            end
            movegui(app.UIFigure, 'center');
            root = uigridlayout(app.UIFigure, [1 1], 'Padding', 0, ...
                'BackgroundColor', app.C_BG);

            app.Pages.login   = buildLogin(app, root);
            app.Pages.main    = buildMain(app, root);
            app.Pages.laplace = buildLaplace(app, root);
            app.Pages.rlocus  = buildRootLocus(app, root);
            app.Pages.pid     = buildPID(app, root);
            app.Pages.blackbox= buildBlackBox(app, root);
            app.Pages.profile = buildProfile(app, root);

            % semua halaman menumpuk di sel yang sama; hanya satu yang Visible
            f = fieldnames(app.Pages);
            for i = 1:numel(f)
                app.Pages.(f{i}).Layout.Row = 1;
                app.Pages.(f{i}).Layout.Column = 1;
            end
            root.RowHeight = {'1x'};
            root.ColumnWidth = {'1x'};
        end

        % ---------- kerangka halaman (header + tombol navigasi) ----------
        function [body, panel] = makePage(app, parent, titleText, nav)
            panel = uipanel(parent, 'BorderType', 'none', 'BackgroundColor', app.C_BG);
            g = uigridlayout(panel, [2 1], 'RowHeight', {58, '1x'}, ...
                'Padding', 0, 'RowSpacing', 0, 'BackgroundColor', app.C_BG);
            head = uigridlayout(g, [1 3], 'ColumnWidth', {'1x', 170, 120}, ...
                'Padding', [18 11 18 11], 'BackgroundColor', app.C_HEAD);
            uilabel(head, 'Text', titleText, 'FontSize', 20, ...
                'FontWeight', 'bold', 'FontColor', [1 1 1]);
            if strcmp(nav, 'main')
                uibutton(head, 'Text', 'Logout', ...
                    'ButtonPushedFcn', @(~,~) app.logout());
            else
                uibutton(head, 'Text', [char(8592) '  Menu Utama'], ...
                    'ButtonPushedFcn', @(~,~) app.showPage('main'));
            end
            uibutton(head, 'Text', 'Keluar', 'BackgroundColor', app.C_ACC, ...
                'FontColor', [1 1 1], 'FontWeight', 'bold', ...
                'ButtonPushedFcn', @(~,~) app.exitApp());
            body = uipanel(g, 'BorderType', 'none', 'BackgroundColor', app.C_BG);
        end

        function p = card(app, parent, titleText)
            p = uipanel(parent, 'Title', titleText, 'BackgroundColor', app.C_CARD, ...
                'FontWeight', 'bold', 'FontSize', 13, 'ForegroundColor', app.C_HEAD);
        end

        % ================================================================
        %  1. LOGIN
        % ================================================================
        function p = buildLogin(app, parent)
            p = uipanel(parent, 'BorderType', 'none', 'BackgroundColor', app.C_HEAD);
            g = uigridlayout(p, [3 3], 'RowHeight', {'1x', 440, '1x'}, ...
                'ColumnWidth', {'1x', 430, '1x'}, 'BackgroundColor', app.C_HEAD);
            cardP = uipanel(g, 'BackgroundColor', [1 1 1], 'BorderType', 'none');
            cardP.Layout.Row = 2; cardP.Layout.Column = 2;
            c = uigridlayout(cardP, [9 1], ...
                'RowHeight', {36, 22, 18, 22, 32, 22, 38, '1x', 40}, ...
                'Padding', [36 30 36 30], 'RowSpacing', 8, 'BackgroundColor', [1 1 1]);
            uilabel(c, 'Text', 'Control Engineering Lab', 'FontSize', 26, ...
                'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'FontColor', app.C_HEAD);
            uilabel(c, 'Text', 'Tugas Rancang A  |  Sistem Kendali 1', ...
                'HorizontalAlignment', 'center', 'FontColor', [.45 .45 .45]);
            uilabel(c, 'Text', '');
            uilabel(c, 'Text', 'Username', 'FontWeight', 'bold');
            app.UserField = uieditfield(c, 'text', 'Placeholder', 'Masukkan username');
            uilabel(c, 'Text', 'Password', 'FontWeight', 'bold');
            app.PassHtml = uihtml(c, 'HTMLSource', ControlEngineeringLab.passwordHtml(), ...
                'Data', '', 'HTMLEventReceivedFcn', @(~,e) app.onPasswordEvent(e));
            uilabel(c, 'Text', 'Tekan Enter atau klik Login', ...
                'FontColor', [.55 .55 .55], 'HorizontalAlignment', 'center', ...
                'VerticalAlignment', 'bottom');
            b = uigridlayout(c, [1 2], 'Padding', 0, 'BackgroundColor', [1 1 1]);
            uibutton(b, 'Text', 'Login', 'BackgroundColor', app.C_HEAD, ...
                'FontColor', [1 1 1], 'FontWeight', 'bold', 'FontSize', 14, ...
                'ButtonPushedFcn', @(~,~) app.doLogin());
            uibutton(b, 'Text', 'Exit', 'FontSize', 14, ...
                'ButtonPushedFcn', @(~,~) app.exitApp());
        end

        function onPasswordEvent(app, evt)
            if strcmp(evt.HTMLEventName, 'enter')
                app.PassHtml.Data = evt.HTMLEventData;
                app.doLogin();
            end
        end

        function doLogin(app)
            u  = strtrim(app.UserField.Value);
            pw = app.PassHtml.Data;
            if ~(ischar(pw) || isstring(pw)), pw = ''; end
            if strcmp(u, app.USERNAME) && strcmp(char(pw), app.PASSWORD)
                app.clearLogin();
                app.showPage('main');
            else
                uialert(app.UIFigure, ...
                    'Username atau password salah. Silakan periksa kembali.', ...
                    'Login Gagal', 'Icon', 'error');
            end
        end

        function clearLogin(app)
            app.UserField.Value = '';
            app.PassHtml.Data = '';
            sendEventToHTMLSource(app.PassHtml, 'clear', '');
        end

        function logout(app)
            app.clearLogin();
            app.showPage('login');
        end

        function exitApp(app)
            sel = uiconfirm(app.UIFigure, 'Yakin ingin keluar dari aplikasi?', ...
                'Keluar Aplikasi', 'Options', {'Ya, keluar', 'Batal'}, ...
                'DefaultOption', 2, 'CancelOption', 2, 'Icon', 'question');
            if strcmp(sel, 'Ya, keluar')
                delete(app);
            end
        end

        % ================================================================
        %  2. MAIN MENU
        % ================================================================
        function p = buildMain(app, parent)
            [body, p] = makePage(app, parent, 'Control Engineering Lab  —  Menu Utama', 'main');
            g = uigridlayout(body, [3 3], 'RowHeight', {40, '1x', '1x'}, ...
                'Padding', [40 20 40 40], 'RowSpacing', 22, 'ColumnSpacing', 22, ...
                'BackgroundColor', app.C_BG);
            l = uilabel(g, 'Text', 'Selamat datang! Silakan pilih menu.', ...
                'FontSize', 16, 'FontColor', [.3 .3 .3]);
            l.Layout.Column = [1 3];
            menus = {
                '1. Laplace Calculator',      'Transformasi & invers Laplace, pecahan parsial', @() app.showPage('laplace')
                '2. Root Locus',              'Analisis Root Locus sistem open-loop',           @() app.showPage('rlocus')
                '3. PID Control Panel',       'Panel pengendali PID interaktif',                @() app.showPage('pid')
                '4. Black Box Control System','Identifikasi sistem (bonus)',                    @() app.showPage('blackbox')
                '5. Developer Profile',       'Profil pembuat aplikasi',                        @() app.showPage('profile')
                '6. Exit Application',        'Keluar dari aplikasi',                           @() app.exitApp()
                };
            for i = 1:size(menus, 1)
                isExit = i == 6;
                bg = app.C_HEAD; if isExit, bg = app.C_ACC; end
                fn = menus{i, 3};
                uibutton(g, 'Text', {menus{i,1}, '', menus{i,2}}, ...
                    'FontSize', 17, 'FontWeight', 'bold', 'WordWrap', 'on', ...
                    'BackgroundColor', bg, 'FontColor', [1 1 1], ...
                    'ButtonPushedFcn', @(~,~) fn());
            end
        end

        % ================================================================
        %  3. LAPLACE CALCULATOR
        % ================================================================
        function p = buildLaplace(app, parent)
            [body, p] = makePage(app, parent, 'Laplace Calculator', 'sub');
            g = uigridlayout(body, [1 2], 'ColumnWidth', {400, '1x'}, ...
                'Padding', 16, 'ColumnSpacing', 16, 'BackgroundColor', app.C_BG);

            left = card(app, g, 'Input');
            lg = uigridlayout(left, [9 1], ...
                'RowHeight', {22, 30, 22, 'fit', 'fit', 38, 30, '1x', 'fit'}, ...
                'BackgroundColor', [1 1 1], 'RowSpacing', 8);
            uilabel(lg, 'Text', 'Mode perhitungan', 'FontWeight', 'bold');
            app.LapMode = uidropdown(lg, 'Items', ...
                {'Laplace Transform   f(t) → F(s)', 'Inverse Laplace   F(s) → f(t)', ...
                 'Partial Fraction (num/den)'}, ...
                'ItemsData', {'lap', 'ilap', 'pf'}, ...
                'ValueChangedFcn', @(~,~) app.lapModeChanged());
            uilabel(lg, 'Text', 'Fungsi input', 'FontWeight', 'bold');

            app.LapExprRow = uigridlayout(lg, [1 1], 'Padding', 0, 'BackgroundColor', [1 1 1], 'RowHeight', {30});
            app.LapExprField = uieditfield(app.LapExprRow, 'text', ...
                'Value', 'exp(-2*t)*sin(3*t) + t^2', 'FontName', 'Consolas', 'FontSize', 13);

            app.LapPfRow = uigridlayout(lg, [2 2], 'Padding', 0, 'ColumnWidth', {95, '1x'}, ...
                'RowHeight', {30, 30}, 'BackgroundColor', [1 1 1]);
            uilabel(app.LapPfRow, 'Text', 'Numerator');
            app.LapNumField = uieditfield(app.LapPfRow, 'text', 'Value', '[1 3]', 'FontName', 'Consolas');
            uilabel(app.LapPfRow, 'Text', 'Denominator');
            app.LapDenField = uieditfield(app.LapPfRow, 'text', 'Value', '[1 6 11 6]', 'FontName', 'Consolas');

            bg = uigridlayout(lg, [1 3], 'Padding', 0, 'BackgroundColor', [1 1 1]);
            uibutton(bg, 'Text', 'Hitung', 'BackgroundColor', app.C_HEAD, 'FontColor', [1 1 1], ...
                'FontWeight', 'bold', 'ButtonPushedFcn', @(~,~) app.lapCompute());
            uibutton(bg, 'Text', 'Contoh', 'ButtonPushedFcn', @(~,~) app.lapExample());
            uibutton(bg, 'Text', 'Reset', 'ButtonPushedFcn', @(~,~) app.lapReset());
            uilabel(lg, 'Text', '');
            uilabel(lg, 'Text', '');
            uitextarea(lg, 'Editable', 'off', 'FontSize', 11, 'BackgroundColor', [0.97 0.97 0.99], ...
                'Value', {
                'Panduan penulisan:'
                ' • Variabel waktu: t, variabel Laplace: s'
                ' • Perkalian wajib/otomatis: 2*t  (2t juga diterima)'
                ' • Fungsi: exp, sin, cos, sinh, cosh, sqrt, heaviside / u, dirac / delta'
                ' • Contoh f(t): t*exp(-t),  5*heaviside(t-2),  cos(4*t)'
                ' • Contoh F(s): (s+3)/(s^3+6*s^2+11*s+6),  exp(-2*s)/s'
                ' • Partial fraction: koefisien polinom, mis. [1 3] dan [1 6 11 6]'
                });

            right = card(app, g, 'Hasil');
            rg = uigridlayout(right, [2 1], 'RowHeight', {90, '1x'}, 'BackgroundColor', [1 1 1]);
            app.LapResultLabel = uilabel(rg, 'Text', 'Hasil akan tampil di sini.', ...
                'FontSize', 18, 'HorizontalAlignment', 'center', 'WordWrap', 'on');
            app.LapSteps = uitextarea(rg, 'Editable', 'off', 'FontName', 'Consolas', 'FontSize', 13);
            app.lapModeChanged();
        end

        function lapModeChanged(app)
            isPf = strcmp(app.LapMode.Value, 'pf');
            app.LapExprRow.Visible = ~isPf;
            app.LapPfRow.Visible = isPf;
            lg = app.LapExprRow.Parent;
            if isPf
                lg.RowHeight{4} = 0; lg.RowHeight{5} = 68;
            else
                lg.RowHeight{4} = 30; lg.RowHeight{5} = 0;
                if strcmp(app.LapMode.Value, 'lap')
                    app.LapExprField.Value = 'exp(-2*t)*sin(3*t) + t^2';
                else
                    app.LapExprField.Value = '(s+3)/(s^3+6*s^2+11*s+6)';
                end
            end
        end

        function lapExample(app)
            ex.lap  = {'t*exp(-t)', '5*heaviside(t-2)', '3*cos(4*t) - 2*sin(4*t)', 'exp(-2*t)*sin(3*t) + t^2', 't^3 + 4'};
            ex.ilap = {'(s+3)/(s^3+6*s^2+11*s+6)', '10/(s^2+2*s+5)', '1/(s*(s+1)^2)', 'exp(-2*s)/s', '(2*s+1)/(s^2+4)'};
            ex.pf   = {'[1 3]', '[1 6 11 6]'; '[1 0 1]', '[1 2 1 0]'; '[10]', '[1 2 5]'; '[1 0 0 1]', '[1 3 2]'};
            m = app.LapMode.Value;
            if strcmp(m, 'pf')
                i = randi(size(ex.pf, 1));
                app.LapNumField.Value = ex.pf{i,1}; app.LapDenField.Value = ex.pf{i,2};
            else
                list = ex.(m); app.LapExprField.Value = list{randi(numel(list))};
            end
            app.lapCompute();
        end

        function lapReset(app)
            app.LapExprField.Value = ''; app.LapNumField.Value = ''; app.LapDenField.Value = '';
            app.LapResultLabel.Interpreter = 'none';
            app.LapResultLabel.Text = 'Hasil akan tampil di sini.';
            app.LapSteps.Value = {''};
        end

        function lapCompute(app)
            try
                switch app.LapMode.Value
                    case 'lap'
                        R = ControlEngineeringLab.laplaceSteps(app.LapExprField.Value);
                    case 'ilap'
                        R = ControlEngineeringLab.invLaplaceSteps(app.LapExprField.Value);
                    case 'pf'
                        R = ControlEngineeringLab.partialFraction(app.LapNumField.Value, app.LapDenField.Value);
                end
                app.LapSteps.Value = R.steps;
                app.LapResultLabel.Interpreter = 'latex';
                app.LapResultLabel.Text = ['$$' R.latex '$$'];
            catch err
                app.LapResultLabel.Interpreter = 'none';
                app.LapResultLabel.Text = 'Input tidak valid';
                app.LapSteps.Value = {['Kesalahan: ' err.message]};
                uialert(app.UIFigure, err.message, 'Input Tidak Valid', 'Icon', 'error');
            end
        end

        % ================================================================
        %  4. ROOT LOCUS
        % ================================================================
        function p = buildRootLocus(app, parent)
            [body, p] = makePage(app, parent, 'Root Locus Analysis', 'sub');
            g = uigridlayout(body, [1 2], 'ColumnWidth', {370, '1x'}, ...
                'Padding', 14, 'ColumnSpacing', 14, 'BackgroundColor', app.C_BG);

            left = card(app, g, 'Fungsi Alih Open-Loop  G(s)H(s)');
            lg = uigridlayout(left, [10 2], 'ColumnWidth', {100, '1x'}, ...
                'RowHeight', {28, 28, 34, 70, 22, 34, 28, 28, '1x', 'fit'}, ...
                'BackgroundColor', [1 1 1], 'RowSpacing', 7);
            uilabel(lg, 'Text', 'Numerator');
            app.RLNumField = uieditfield(lg, 'text', 'Value', '[1]', 'FontName', 'Consolas');
            uilabel(lg, 'Text', 'Denominator');
            app.RLDenField = uieditfield(lg, 'text', 'Value', '[1 3 2 0]', 'FontName', 'Consolas');
            b = uibutton(lg, 'Text', 'Plot Root Locus', 'BackgroundColor', app.C_HEAD, ...
                'FontColor', [1 1 1], 'FontWeight', 'bold', 'ButtonPushedFcn', @(~,~) app.rlPlot());
            b.Layout.Column = [1 2];
            app.RLTfLabel = uilabel(lg, 'Text', '', 'Interpreter', 'latex', ...
                'FontSize', 17, 'HorizontalAlignment', 'center');
            app.RLTfLabel.Layout.Column = [1 2];
            l = uilabel(lg, 'Text', 'Gain K', 'FontWeight', 'bold'); l.Layout.Column = [1 2];
            app.RLSlider = uislider(lg, 'Limits', [0 100], 'Value', 5, ...
                'ValueChangedFcn', @(s,~) app.rlSetK(s.Value), ...
                'ValueChangingFcn', @(~,e) app.rlSetK(e.Value, true));
            app.RLSlider.Layout.Column = [1 2];
            uilabel(lg, 'Text', 'Nilai K');
            app.RLKField = uieditfield(lg, 'numeric', 'Value', 5, 'Limits', [0 Inf], ...
                'ValueDisplayFormat', '%.4g', 'ValueChangedFcn', @(s,~) app.rlSetK(s.Value));
            uilabel(lg, 'Text', 'K maks slider');
            app.RLKmaxField = uieditfield(lg, 'numeric', 'Value', 100, 'Limits', [1e-6 Inf], ...
                'ValueChangedFcn', @(s,~) app.rlSetKmax(s.Value));
            app.RLInfo = uitextarea(lg, 'Editable', 'off', 'FontSize', 12, 'FontName', 'Consolas');
            app.RLInfo.Layout.Column = [1 2];
            sg = uigridlayout(lg, [1 2], 'ColumnWidth', {24, '1x'}, 'Padding', 0, 'BackgroundColor', [1 1 1]);
            sg.Layout.Column = [1 2];
            app.RLStatusLamp = uilamp(sg, 'Color', [.6 .6 .6]);
            app.RLStatusLabel = uilabel(sg, 'Text', 'Status: -', 'FontWeight', 'bold', 'FontSize', 15);

            right = uigridlayout(g, [2 2], 'RowHeight', {'1.25x', '1x'}, 'ColumnWidth', {'1x', 380}, ...
                'Padding', 0, 'BackgroundColor', app.C_BG);
            app.RLAx = uiaxes(right); app.RLAx.Layout.Column = [1 2];
            title(app.RLAx, 'Root Locus'); xlabel(app.RLAx, 'Real'); ylabel(app.RLAx, 'Imaginary');
            app.RLStepAx = uiaxes(right);
            title(app.RLStepAx, 'Respons Step Closed-Loop'); xlabel(app.RLStepAx, 'Waktu (s)'); ylabel(app.RLStepAx, 'y(t)');
            app.RLPoleTable = uitable(right, 'ColumnName', {'Pole closed-loop', 'ζ', 'ωn (rad/s)'}, ...
                'ColumnWidth', {170, 80, 100}, 'RowName', {});
            app.rlPlot();
        end

        function rlPlot(app)
            try
                [num, den] = ControlEngineeringLab.parseTf(app.RLNumField.Value, app.RLDenField.Value, true);
            catch err
                uialert(app.UIFigure, err.message, 'Input Tidak Valid', 'Icon', 'error');
                return
            end
            app.RLnum = num; app.RLden = den;
            app.RLTfLabel.Text = ['$$G(s)H(s)=' ControlEngineeringLab.tfLatex(num, den) '$$'];

            G = tf(num, den);
            [r, k] = rlocus(G);
            ax = app.RLAx; cla(ax); hold(ax, 'on'); grid(ax, 'on');
            for i = 1:size(r, 1)
                ri = r(i, isfinite(r(i,:)));
                plot(ax, real(ri), imag(ri), 'LineWidth', 1.6, 'Color', [0.10 0.35 0.75]);
            end
            z = roots(num); pOL = roots(den);
            plot(ax, real(pOL), imag(pOL), 'x', 'MarkerSize', 11, 'LineWidth', 2, 'Color', 'k');
            if ~isempty(z)
                plot(ax, real(z), imag(z), 'o', 'MarkerSize', 9, 'LineWidth', 2, 'Color', 'k');
            end
            xline(ax, 0, ':', 'Color', [.4 .4 .4]); yline(ax, 0, ':', 'Color', [.4 .4 .4]);
            hold(ax, 'off');

            % gain kritis (pole memotong sumbu imajiner)
            kc = ControlEngineeringLab.criticalGains(num, den, k);
            info = {sprintf('Pole open-loop : %s', ControlEngineeringLab.cplxList(pOL))
                    sprintf('Zero open-loop : %s', ControlEngineeringLab.cplxList(z))
                    sprintf('Jumlah cabang  : %d', numel(pOL))};
            nAs = numel(pOL) - numel(z);
            if nAs > 0
                sigma = (sum(real(pOL)) - sum(real(z))) / nAs;
                ang = (2*(0:nAs-1) + 1) * 180 / nAs;
                info{end+1} = sprintf('Asimtot        : %d, σa = %.3g', nAs, sigma);
                info{end+1} = sprintf('Sudut asimtot  : %s°', strjoin(compose('%.0f', ang), ', '));
            end
            if isempty(kc)
                info{end+1} = 'K kritis       : tidak ada perpotongan sumbu jω';
            else
                for i = 1:numel(kc)
                    pc = ControlEngineeringLab.clPoles(num, den, kc(i));
                    info{end+1} = sprintf('K kritis       : %.4g (ω = %.4g rad/s)', kc(i), max(abs(imag(pc(abs(real(pc)) < 1e-3*max(1,abs(pc))))) ));
                end
            end
            app.RLInfo.Value = info;

            % batas tampilan: pole, zero, dan titik potong sumbu jω
            pts = [pOL; z];
            for i = 1:numel(kc), pts = [pts; ControlEngineeringLab.clPoles(num, den, kc(i))]; end %#ok<AGROW>
            app.RLViewPts = pts;
            app.rlView(pts);

            % atur K maks slider otomatis
            kmax = 100;
            if ~isempty(kc), kmax = 2 * max(kc); end
            kmax = ControlEngineeringLab.niceCeil(kmax);
            app.RLKmaxField.Value = kmax;
            app.rlSetKmax(kmax);
            app.rlSetK(min(app.RLKField.Value, kmax));
        end

        function rlView(app, pts)
            re = real(pts); im = imag(pts);
            L = max([1, max(re) - min(re), 2 * max(abs(im))]);
            app.RLAx.XLim = [min(re) - 0.6 * L, max(re) + 0.4 * L];
            app.RLAx.YLim = [-1 1] * max(0.75 * L, 1.2 * max(abs(im)));
        end

        function rlSetKmax(app, kmax)
            app.RLSlider.Limits = [0 kmax];
            app.RLSlider.MajorTicks = linspace(0, kmax, 6);
            if app.RLKField.Value > kmax, app.rlSetK(kmax); end
        end

        function rlSetK(app, K, dragging)
            if isempty(app.RLden), return, end
            if nargin < 3, dragging = false; end
            if K > app.RLSlider.Limits(2)
                app.RLKmaxField.Value = ControlEngineeringLab.niceCeil(K);
                app.rlSetKmax(app.RLKmaxField.Value);
            end
            if ~dragging, app.RLSlider.Value = K; end
            app.RLKField.Value = K;
            pcl = ControlEngineeringLab.clPoles(app.RLnum, app.RLden, K);

            % tandai pole closed-loop di root locus
            ax = app.RLAx;
            delete(findobj(ax, 'Tag', 'clpole'));
            hold(ax, 'on');
            plot(ax, real(pcl), imag(pcl), 's', 'MarkerSize', 9, 'MarkerFaceColor', app.C_ACC, ...
                'MarkerEdgeColor', 'k', 'Tag', 'clpole');
            hold(ax, 'off');
            if any(real(pcl) < ax.XLim(1) | real(pcl) > ax.XLim(2) | abs(imag(pcl)) > ax.YLim(2))
                app.rlView([app.RLViewPts; pcl]);
            end

            % tabel pole
            [zeta, wn] = ControlEngineeringLab.dampInfo(pcl);
            app.RLPoleTable.Data = [ControlEngineeringLab.cplxCells(pcl), ...
                compose('%.3f', zeta), compose('%.3f', wn)];

            % status kestabilan
            st = ControlEngineeringLab.classifyStability(pcl);
            switch st
                case 'stable',   app.RLStatusLamp.Color = [0.15 0.65 0.25]; txt = 'STABIL';
                case 'marginal', app.RLStatusLamp.Color = [0.95 0.70 0.10]; txt = 'BATAS KESTABILAN (marginal)';
                otherwise,       app.RLStatusLamp.Color = [0.85 0.15 0.15]; txt = 'TIDAK STABIL';
            end
            app.RLStatusLabel.Text = sprintf('K = %.4g  →  %s', K, txt);

            % respons step closed-loop
            T = feedback(K * tf(app.RLnum, app.RLden), 1);
            ax2 = app.RLStepAx; cla(ax2);
            if K == 0
                plot(ax2, [0 10], [0 0], 'LineWidth', 1.6);
            else
                try
                    [y, tt] = step(T);
                    if ~strcmp(st, 'stable')
                        [y, tt] = step(T, linspace(0, 20, 2000));
                    end
                    plot(ax2, tt, y, 'LineWidth', 1.6, 'Color', [0.10 0.35 0.75]);
                    if strcmp(st, 'stable')
                        yline(ax2, dcgain(T), '--', 'Color', [.4 .4 .4]);
                        S = stepinfo(T);
                        title(ax2, sprintf('Step CL: Mp=%.1f%%  Ts=%.2fs  ess=%.3g', ...
                            S.Overshoot, S.SettlingTime, 1 - dcgain(T)));
                    else
                        title(ax2, 'Respons Step Closed-Loop (tidak konvergen)');
                    end
                catch
                    title(ax2, 'Respons step tidak dapat dihitung');
                end
            end
            grid(ax2, 'on');
        end

        % ================================================================
        %  5. PID CONTROL PANEL
        % ================================================================
        function p = buildPID(app, parent)
            [body, p] = makePage(app, parent, 'PID Control Panel', 'sub');
            g = uigridlayout(body, [1 2], 'ColumnWidth', {390, '1x'}, ...
                'Padding', 14, 'ColumnSpacing', 14, 'BackgroundColor', app.C_BG);
            left = uigridlayout(g, [3 1], 'RowHeight', {230, 260, 230}, 'Padding', [0 0 6 0], ...
                'RowSpacing', 10, 'BackgroundColor', app.C_BG, 'Scrollable', 'on');

            % a. Plant configuration
            pc = card(app, left, 'a. Plant Configuration');
            pg = uigridlayout(pc, [5 2], 'ColumnWidth', {120, '1x'}, 'RowHeight', {26, 26, 56, 26, 26}, ...
                'BackgroundColor', [1 1 1], 'RowSpacing', 5);
            uilabel(pg, 'Text', 'Numerator');
            app.PIDNumField = uieditfield(pg, 'text', 'Value', '[1]', 'FontName', 'Consolas', ...
                'ValueChangedFcn', @(~,~) app.pidSimulate());
            uilabel(pg, 'Text', 'Denominator');
            app.PIDDenField = uieditfield(pg, 'text', 'Value', '[1 3 2]', 'FontName', 'Consolas', ...
                'ValueChangedFcn', @(~,~) app.pidSimulate());
            app.PIDTfLabel = uilabel(pg, 'Text', '', 'Interpreter', 'latex', 'FontSize', 16, ...
                'HorizontalAlignment', 'center');
            app.PIDTfLabel.Layout.Column = [1 2];
            uilabel(pg, 'Text', 'Waktu simulasi (s)');
            app.PIDTsimField = uieditfield(pg, 'numeric', 'Value', 10, 'Limits', [0.01 1e5], ...
                'ValueChangedFcn', @(~,~) app.pidSimulate());
            uilabel(pg, 'Text', 'Setpoint r');
            app.PIDRefField = uieditfield(pg, 'numeric', 'Value', 1, ...
                'ValueChangedFcn', @(~,~) app.pidSimulate());

            % b. Controller tuning
            cc = card(app, left, 'b. Controller Tuning');
            cg = uigridlayout(cc, [5 4], 'ColumnWidth', {48, '1x', 70, 26}, ...
                'RowHeight', {26, 46, 46, 46, 30}, 'BackgroundColor', [1 1 1], 'RowSpacing', 4);
            uilabel(cg, 'Text', 'Mode');
            app.PIDConfig = uidropdown(cg, 'Items', {'P', 'PI', 'PD', 'PID', 'Custom'}, 'Value', 'PID', ...
                'ValueChangedFcn', @(~,~) app.pidConfigChanged());
            app.PIDConfig.Layout.Column = [2 4];
            names = {'P', 'I', 'D'}; lbl = {'Kp', 'Ki', 'Kd'};
            def = [10 5 1]; lim = [100 100 50];
            for i = 1:3
                n = names{i};
                uilabel(cg, 'Text', lbl{i}, 'FontWeight', 'bold');
                app.PIDSlider.(n) = uislider(cg, 'Limits', [0 lim(i)], 'Value', def(i), ...
                    'ValueChangedFcn', @(s,~) app.pidGainChanged(n, s.Value, 'slider'));
                app.PIDEdit.(n) = uieditfield(cg, 'numeric', 'Value', def(i), 'Limits', [0 Inf], ...
                    'ValueDisplayFormat', '%.4g', ...
                    'ValueChangedFcn', @(s,~) app.pidGainChanged(n, s.Value, 'edit'));
                app.PIDCheck.(n) = uicheckbox(cg, 'Text', '', 'Value', true, ...
                    'ValueChangedFcn', @(~,~) app.pidCheckChanged());
            end
            bb = uigridlayout(cg, [1 2], 'Padding', 0, 'BackgroundColor', [1 1 1]);
            bb.Layout.Column = [1 4];
            uibutton(bb, 'Text', 'Simulasikan', 'BackgroundColor', app.C_HEAD, 'FontColor', [1 1 1], ...
                'FontWeight', 'bold', 'ButtonPushedFcn', @(~,~) app.pidSimulate());
            uibutton(bb, 'Text', 'Simpan ke Riwayat', 'ButtonPushedFcn', @(~,~) app.pidSaveHistory());

            % d. Disturbance
            dc = card(app, left, 'd. Disturbance Testing (gangguan step di input plant)');
            dg = uigridlayout(dc, [4 2], 'ColumnWidth', {150, '1x'}, 'RowHeight', {24, 26, 26, '1x'}, ...
                'BackgroundColor', [1 1 1], 'RowSpacing', 5);
            app.PIDDistOn = uicheckbox(dg, 'Text', 'Aktifkan gangguan', 'Value', true, ...
                'ValueChangedFcn', @(~,~) app.pidSimulate());
            app.PIDDistOn.Layout.Column = [1 2];
            uilabel(dg, 'Text', 'Besar gangguan d');
            app.PIDDistMag = uieditfield(dg, 'numeric', 'Value', 0.5, 'ValueChangedFcn', @(~,~) app.pidSimulate());
            uilabel(dg, 'Text', 'Waktu gangguan td (s)');
            app.PIDDistTime = uieditfield(dg, 'numeric', 'Value', 5, 'Limits', [0 Inf], ...
                'ValueChangedFcn', @(~,~) app.pidSimulate());
            app.PIDDistInfo = uitextarea(dg, 'Editable', 'off', 'FontName', 'Consolas', 'FontSize', 11);
            app.PIDDistInfo.Layout.Column = [1 2];

            % c. Response analysis (kanan)
            right = uigridlayout(g, [2 1], 'RowHeight', {'1x', 170}, 'Padding', 0, ...
                'RowSpacing', 10, 'BackgroundColor', app.C_BG);
            tg = uitabgroup(right);
            t1 = uitab(tg, 'Title', 'c. Respons Step');
            t2 = uitab(tg, 'Title', 'd. Uji Disturbance');
            t3 = uitab(tg, 'Title', 'Perbandingan P / PI / PD / PID');
            t4 = uitab(tg, 'Title', 'Riwayat Percobaan');
            app.PIDAxStep = uiaxes(uigridlayout(t1, [1 1]));
            app.PIDAxDist = uiaxes(uigridlayout(t2, [1 1]));
            app.PIDAxCmp  = uiaxes(uigridlayout(t3, [1 1]));
            hg = uigridlayout(t4, [2 1], 'RowHeight', {'1x', 30});
            app.PIDHistTable = uitable(hg, 'RowName', {}, 'ColumnName', ...
                {'#', 'Mode', 'Kp', 'Ki', 'Kd', 'Tr (s)', 'Ts (s)', 'Tp (s)', 'Mp (%)', 'ess'});
            uibutton(hg, 'Text', 'Hapus Riwayat', 'ButtonPushedFcn', @(~,~) app.pidClearHistory());

            app.PIDTable = uitable(right, 'RowName', {}, 'ColumnName', ...
                {'Sistem', 'Rise Time (s)', 'Settling Time (s)', 'Peak Time (s)', 'Max Overshoot (%)', 'Steady-State Error', 'Status'});
            app.pidSimulate();
        end

        function pidGainChanged(app, n, v, src)
            if strcmp(src, 'edit') && v > app.PIDSlider.(n).Limits(2)
                app.PIDSlider.(n).Limits = [0 ControlEngineeringLab.niceCeil(v)];
            end
            app.PIDSlider.(n).Value = v;
            app.PIDEdit.(n).Value = v;
            app.pidSimulate();
        end

        function pidConfigChanged(app)
            m = app.PIDConfig.Value;
            if strcmp(m, 'Custom'), return, end
            app.PIDCheck.P.Value = true;
            app.PIDCheck.I.Value = contains(m, 'I');
            app.PIDCheck.D.Value = contains(m, 'D');
            app.pidSimulate();
        end

        function pidCheckChanged(app)
            app.PIDConfig.Value = ControlEngineeringLab.configName( ...
                app.PIDCheck.P.Value, app.PIDCheck.I.Value, app.PIDCheck.D.Value);
            app.pidSimulate();
        end

        function pidSimulate(app)
            try
                [num, den] = ControlEngineeringLab.parseTf(app.PIDNumField.Value, app.PIDDenField.Value, false);
            catch err
                uialert(app.UIFigure, err.message, 'Input Plant Tidak Valid', 'Icon', 'error');
                return
            end
            app.PIDTfLabel.Text = ['$$G(s)=' ControlEngineeringLab.tfLatex(num, den) '$$'];
            G = tf(num, den);
            Kp = app.PIDEdit.P.Value; Ki = app.PIDEdit.I.Value; Kd = app.PIDEdit.D.Value;
            on = [app.PIDCheck.P.Value, app.PIDCheck.I.Value, app.PIDCheck.D.Value];
            C = ControlEngineeringLab.buildController(Kp, Ki, Kd, on, app.DERIV_TF);
            r = app.PIDRefField.Value;
            Tsim = app.PIDTsimField.Value;
            t = linspace(0, Tsim, 2000)';

            % c. Respons step: tanpa vs dengan pengendali
            yOL = lsim(G, r * ones(size(t)), t);
            [mOL, sOL] = ControlEngineeringLab.responseMetrics(G, r);
            if all(on == 0)
                yCL = zeros(size(t)); mCL = nan(1,5); sCL = 'Tidak ada pengendali aktif';
            else
                T = feedback(C * G, 1);
                yCL = lsim(T, r * ones(size(t)), t);
                [mCL, sCL] = ControlEngineeringLab.responseMetrics(T, r);
            end
            ax = app.PIDAxStep; cla(ax); hold(ax, 'on');
            plot(ax, t, yOL, '--', 'LineWidth', 1.4, 'Color', [.55 .55 .55], 'DisplayName', 'Plant tanpa pengendali (open-loop)');
            plot(ax, t, yCL, 'LineWidth', 2, 'Color', [0.10 0.35 0.75], 'DisplayName', ['Dengan pengendali ' app.PIDConfig.Value]);
            yline(ax, r, ':', 'Setpoint', 'Color', app.C_ACC, 'HandleVisibility', 'off');
            hold(ax, 'off'); grid(ax, 'on'); legend(ax, 'Location', 'best');
            title(ax, 'Respons Step'); xlabel(ax, 'Waktu (s)'); ylabel(ax, 'y(t)');
            ControlEngineeringLab.safeYlim(ax, [yOL; yCL; r]);

            fmt = @(m) [compose('%.4g', m(1:4)), compose('%.4g', m(5))];
            app.PIDTable.Data = [{'Tanpa pengendali'}, fmt(mOL), {sOL};
                                 {['Dengan ' app.PIDConfig.Value]}, fmt(mCL), {sCL}];
            app.PIDLastRow = [{app.PIDConfig.Value}, compose('%.4g', [Kp*on(1), Ki*on(2), Kd*on(3)]), fmt(mCL)];

            % d. Disturbance
            ax = app.PIDAxDist; cla(ax);
            if app.PIDDistOn.Value && any(on)
                td = app.PIDDistTime.Value; dmag = app.PIDDistMag.Value;
                d = dmag * (t >= td);
                Td = feedback(G, C);          % Y/D = G/(1+CG)
                yD = yCL + lsim(Td, d, t);
                yOLd = yOL + lsim(G, d, t);
                hold(ax, 'on');
                plot(ax, t, yOLd, '--', 'LineWidth', 1.4, 'Color', [.55 .55 .55], 'DisplayName', 'Tanpa pengendali + gangguan');
                plot(ax, t, yCL, ':', 'LineWidth', 1.4, 'Color', [0.10 0.35 0.75], 'DisplayName', 'Dengan pengendali, tanpa gangguan');
                plot(ax, t, yD, 'LineWidth', 2, 'Color', [0.85 0.40 0.05], 'DisplayName', 'Dengan pengendali + gangguan');
                xline(ax, td, '-', sprintf('gangguan d=%.3g', dmag), 'Color', app.C_ACC, 'HandleVisibility', 'off');
                yline(ax, r, ':', 'Color', [.3 .3 .3], 'HandleVisibility', 'off');
                hold(ax, 'off'); legend(ax, 'Location', 'best');
                ControlEngineeringLab.safeYlim(ax, [yOLd; yD; r]);
                app.PIDDistInfo.Value = ControlEngineeringLab.disturbanceReport(t, yD, yCL, td, r);
            else
                app.PIDDistInfo.Value = {'Gangguan nonaktif (atau tidak ada pengendali aktif).'};
                plot(ax, t, yCL, 'LineWidth', 2);
            end
            grid(ax, 'on'); title(ax, 'Respons Sistem terhadap Gangguan');
            xlabel(ax, 'Waktu (s)'); ylabel(ax, 'y(t)');

            % Perbandingan P / PI / PD / PID dengan gain yang sama
            ax = app.PIDAxCmp; cla(ax); hold(ax, 'on');
            plot(ax, t, yOL, '--', 'Color', [.55 .55 .55], 'LineWidth', 1.3, 'DisplayName', 'Open-loop');
            cfg = {'P', [1 0 0]; 'PI', [1 1 0]; 'PD', [1 0 1]; 'PID', [1 1 1]};
            yy = yOL;
            for i = 1:4
                Ci = ControlEngineeringLab.buildController(Kp, Ki, Kd, cfg{i,2}, app.DERIV_TF);
                Ti = feedback(Ci * G, 1);
                yi = lsim(Ti, r * ones(size(t)), t);
                [mi, si] = ControlEngineeringLab.responseMetrics(Ti, r);
                yy = [yy; yi]; %#ok<AGROW>
                plot(ax, t, yi, 'LineWidth', 1.8, 'DisplayName', ...
                    sprintf('%s  (Mp=%.1f%%, ess=%.3g, %s)', cfg{i,1}, mi(4), mi(5), si));
            end
            yline(ax, r, ':', 'Color', app.C_ACC, 'HandleVisibility', 'off');
            hold(ax, 'off'); grid(ax, 'on'); legend(ax, 'Location', 'best');
            title(ax, sprintf('Perbandingan konfigurasi (Kp=%.3g, Ki=%.3g, Kd=%.3g)', Kp, Ki, Kd));
            xlabel(ax, 'Waktu (s)'); ylabel(ax, 'y(t)');
            ControlEngineeringLab.safeYlim(ax, [yy; r]);
        end

        function pidSaveHistory(app)
            if isempty(app.PIDLastRow), return, end
            app.PIDHistory(end+1, :) = [{size(app.PIDHistory, 1) + 1}, app.PIDLastRow];
            app.PIDHistTable.Data = app.PIDHistory;
        end

        function pidClearHistory(app)
            app.PIDHistory = cell(0, 10);
            app.PIDHistTable.Data = app.PIDHistory;
        end

        % ================================================================
        %  6. BLACK BOX (BONUS)
        % ================================================================
        function p = buildBlackBox(app, parent)
            [body, p] = makePage(app, parent, 'Black Box Control System  (Identifikasi Sistem — Bonus)', 'sub');
            g = uigridlayout(body, [1 2], 'ColumnWidth', {460, '1x'}, ...
                'Padding', 14, 'ColumnSpacing', 14, 'BackgroundColor', app.C_BG);
            left = card(app, g, 'Data & Proses Identifikasi');
            lg = uigridlayout(left, [5 2], 'RowHeight', {32, 22, 30, 34, '1x'}, ...
                'ColumnWidth', {'1x', '1x'}, 'BackgroundColor', [1 1 1], 'RowSpacing', 7);
            uibutton(lg, 'Text', 'Muat Data Contoh', 'ButtonPushedFcn', @(~,~) app.bbLoad(''));
            uibutton(lg, 'Text', 'Muat File CSV/MAT...', 'ButtonPushedFcn', @(~,~) app.bbLoadFile());
            app.BBFileLabel = uilabel(lg, 'Text', 'Belum ada data', 'FontColor', [.4 .4 .4]);
            app.BBFileLabel.Layout.Column = [1 2];
            uilabel(lg, 'Text', 'Model yang dicoba');
            app.BBModelDrop = uidropdown(lg, 'Items', {'Otomatis (pilih terbaik)', 'Orde 1 + delay (FOPDT)', 'Orde 2 underdamped'}, ...
                'ItemsData', {'auto', 'fo', 'so'});
            b = uibutton(lg, 'Text', 'Identifikasi Sistem', 'BackgroundColor', app.C_HEAD, ...
                'FontColor', [1 1 1], 'FontWeight', 'bold', 'ButtonPushedFcn', @(~,~) app.bbIdentify());
            b.Layout.Column = [1 2];
            app.BBSteps = uitextarea(lg, 'Editable', 'off', 'FontName', 'Consolas', 'FontSize', 12);
            app.BBSteps.Layout.Column = [1 2];

            right = uigridlayout(g, [2 1], 'RowHeight', {'2x', '1x'}, 'Padding', 0, 'BackgroundColor', app.C_BG);
            app.BBAx = uiaxes(right);
            title(app.BBAx, 'Data Input-Output'); xlabel(app.BBAx, 'Waktu (s)'); grid(app.BBAx, 'on');
            app.BBAxErr = uiaxes(right);
            title(app.BBAxErr, 'Error model  e(t) = y_{data} - y_{model}'); xlabel(app.BBAxErr, 'Waktu (s)'); grid(app.BBAxErr, 'on');
        end

        function bbLoad(app, file)
            if isempty(file)
                file = fullfile(fileparts(mfilename('fullpath')), 'data', 'blackbox_data.csv');
            end
            try
                app.BBData = ControlEngineeringLab.readIOData(file);
            catch err
                uialert(app.UIFigure, err.message, 'Gagal Memuat Data', 'Icon', 'error');
                return
            end
            [~, n, e] = fileparts(file);
            app.BBFileLabel.Text = sprintf('Data: %s%s  (%d sampel, Ts = %.3g s)', n, e, ...
                numel(app.BBData.t), mean(diff(app.BBData.t)));
            D = app.BBData; ax = app.BBAx; cla(ax); hold(ax, 'on');
            plot(ax, D.t, D.u, 'Color', [.5 .5 .5], 'LineWidth', 1.2, 'DisplayName', 'Input u(t)');
            plot(ax, D.t, D.y, '.', 'Color', [0.10 0.35 0.75], 'MarkerSize', 6, 'DisplayName', 'Output y(t) data');
            hold(ax, 'off'); legend(ax, 'Location', 'best'); title(ax, 'Data Input-Output');
            cla(app.BBAxErr);
            app.BBSteps.Value = {'Data dimuat. Klik "Identifikasi Sistem".'};
        end

        function bbLoadFile(app)
            [f, pth] = uigetfile({'*.csv;*.txt;*.mat', 'Data (*.csv, *.txt, *.mat)'}, 'Pilih data input-output');
            figure(app.UIFigure);
            if isequal(f, 0), return, end
            app.bbLoad(fullfile(pth, f));
        end

        function bbIdentify(app)
            if isempty(app.BBData)
                app.bbLoad('');
                if isempty(app.BBData), return, end
            end
            try
                R = ControlEngineeringLab.identifySystem(app.BBData, app.BBModelDrop.Value);
            catch err
                uialert(app.UIFigure, err.message, 'Identifikasi Gagal', 'Icon', 'error');
                return
            end
            D = app.BBData; ax = app.BBAx; cla(ax); hold(ax, 'on');
            plot(ax, D.t, D.u, 'Color', [.6 .6 .6], 'LineWidth', 1.1, 'DisplayName', 'Input u(t)');
            plot(ax, D.t, D.y, '.', 'Color', [0.10 0.35 0.75], 'MarkerSize', 6, 'DisplayName', 'Output data');
            cols = {[0.85 0.40 0.05], [0.15 0.60 0.25]};
            for i = 1:numel(R.models)
                m = R.models{i};
                lw = 1.3 + 1.2 * (i == R.best);
                plot(ax, D.t, m.yhat, 'LineWidth', lw, 'Color', cols{min(i,2)}, ...
                    'DisplayName', sprintf('%s (fit %.1f%%)', m.name, m.fit));
            end
            hold(ax, 'off'); legend(ax, 'Location', 'best');
            title(ax, ['Data vs Model terpilih: ' R.models{R.best}.name]);
            mb = R.models{R.best};
            plot(app.BBAxErr, D.t, D.y - mb.yhat, 'Color', [0.72 0.11 0.18]);
            yline(app.BBAxErr, 0, ':'); grid(app.BBAxErr, 'on');
            title(app.BBAxErr, sprintf('Error model terpilih (RMSE = %.4g)', mb.rmse));
            app.BBSteps.Value = R.steps;
        end

        % ================================================================
        %  7. DEVELOPER PROFILE
        % ================================================================
        function p = buildProfile(app, parent)
            [body, p] = makePage(app, parent, 'Developer Profile', 'sub');
            g = uigridlayout(body, [1 2], 'ColumnWidth', {380, '1x'}, ...
                'Padding', [50 30 50 30], 'ColumnSpacing', 30, 'BackgroundColor', app.C_BG);
            img = fullfile(fileparts(mfilename('fullpath')), 'assets', 'foto_developer.jpg');
            ph = uipanel(g, 'BackgroundColor', [1 1 1], 'BorderType', 'none');
            pg = uigridlayout(ph, [1 1], 'Padding', 12, 'BackgroundColor', [1 1 1]);
            if isfile(img)
                uiimage(pg, 'ImageSource', img, 'ScaleMethod', 'fit');
            else
                uilabel(pg, 'Text', '(foto tidak ditemukan: assets/foto_developer.jpg)', 'HorizontalAlignment', 'center');
            end

            info = uipanel(g, 'BackgroundColor', [1 1 1], 'BorderType', 'none');
            ig = uigridlayout(info, [10 2], 'ColumnWidth', {170, '1x'}, ...
                'RowHeight', {44, 10, 30, 30, 30, 30, 20, 30, 90, '1x'}, ...
                'Padding', [30 26 30 26], 'BackgroundColor', [1 1 1]);
            t = uilabel(ig, 'Text', 'Carollus Tirta Putra Agni', 'FontSize', 28, ...
                'FontWeight', 'bold', 'FontColor', app.C_HEAD);
            t.Layout.Column = [1 2];
            sep = uipanel(ig, 'BackgroundColor', app.C_ACC, 'BorderType', 'none'); sep.Layout.Column = [1 2];
            rows = {'Nama Lengkap', 'Carollus Tirta Putra Agni'
                    'NIM',          '612024013'
                    'Program Studi','Teknik Elektronika'
                    'Angkatan',     '2024'};
            for i = 1:size(rows, 1)
                uilabel(ig, 'Text', rows{i,1}, 'FontSize', 15, 'FontColor', [.4 .4 .4]);
                uilabel(ig, 'Text', [': ' rows{i,2}], 'FontSize', 15, 'FontWeight', 'bold');
            end
            uilabel(ig, 'Text', ''); uilabel(ig, 'Text', '');
            k = uilabel(ig, 'Text', 'Pesan dan Kesan Praktikum Sistem Kendali 1', ...
                'FontSize', 15, 'FontWeight', 'bold', 'FontColor', app.C_HEAD);
            k.Layout.Column = [1 2];
            ta = uitextarea(ig, 'Editable', 'off', 'FontSize', 15, ...
                'BackgroundColor', [0.97 0.97 0.99], ...
                'Value', {'"Asdosnya baik, materinya gampang, bismillah A."'});
            ta.Layout.Column = [1 2];
        end
    end

    % ================================================================
    %  FUNGSI KOMPUTASI (statis, bisa diuji tanpa GUI: lihat test_cel.m)
    % ================================================================
    methods (Static)

        % ---------------- parsing & validasi ----------------
        function v = parseVector(str, name)
            % "[1 2 3]", "1, 2, 3", "1 2 3" -> [1 2 3] (tanpa eval)
            s = regexprep(char(strtrim(string(str))), '[\[\];]', ' ');
            tok = regexp(strtrim(s), '[\s,]+', 'split');
            if isempty(tok) || all(cellfun(@isempty, tok))
                error('%s kosong. Contoh penulisan: [1 2 3]', name);
            end
            v = str2double(tok);
            if any(isnan(v)) || any(~isfinite(v))
                error('%s harus berisi angka saja, contoh: [1 2 3]. Input: "%s"', name, char(str));
            end
        end

        function [num, den] = parseTf(numStr, denStr, strictlyProperOK)
            num = ControlEngineeringLab.parseVector(numStr, 'Numerator');
            den = ControlEngineeringLab.parseVector(denStr, 'Denominator');
            num = num(find(num ~= 0, 1):end);
            den = den(find(den ~= 0, 1):end);
            if isempty(den), error('Denominator tidak boleh nol semua.'); end
            if isempty(num), error('Numerator tidak boleh nol semua.'); end
            if numel(den) < 2 && strictlyProperOK
                error('Denominator minimal orde 1 agar ada pole untuk dianalisis.');
            end
            if numel(num) > numel(den)
                error('Fungsi alih improper: orde numerator (%d) > orde denominator (%d).', ...
                    numel(num)-1, numel(den)-1);
            end
        end

        function f = parseSym(str, var)
            % Validasi + parsing ekspresi f(t) atau F(s) secara aman.
            s = char(strtrim(string(str)));
            if isempty(s), error('Input kosong. Masukkan fungsi, mis. exp(-2*t)'); end
            if ~isempty(regexp(s, '[^A-Za-z0-9_+\-*/\^\(\).,\s]', 'once'))
                error('Karakter tidak diizinkan pada input: "%s"', s);
            end
            s = regexprep(s, '\<u\(', 'heaviside(');
            s = regexprep(s, '\<delta\(', 'dirac(');
            s = regexprep(s, '(\d)\s*([A-Za-z\(])', '$1*$2');      % 2t -> 2*t
            s = regexprep(s, '\)\s*([A-Za-z0-9\(])', ')*$1');      % )( -> )*(
            ids = unique(regexp(s, '[A-Za-z_]\w*', 'match'));
            allowed = {var, 'exp', 'sin', 'cos', 'tan', 'sinh', 'cosh', 'sqrt', ...
                       'heaviside', 'dirac', 'pi', 'log'};
            bad = setdiff(ids, allowed);
            if ~isempty(bad)
                error('Variabel/fungsi tidak dikenali: %s. Gunakan variabel "%s" saja.', strjoin(bad, ', '), var);
            end
            if sum(s == '(') ~= sum(s == ')'), error('Jumlah tanda kurung tidak seimbang.'); end
            try
                f = str2sym(s);
            catch
                error('Ekspresi tidak dapat dibaca: "%s". Periksa penulisan operator.', s);
            end
            if ~isempty(setdiff(symvar(f), sym(var)))
                error('Ekspresi hanya boleh memuat variabel %s.', var);
            end
        end

        % ---------------- Laplace ----------------
        function R = laplaceSteps(str)
            syms t s
            f = ControlEngineeringLab.parseSym(str, 't');
            terms = ControlEngineeringLab.sumTerms(f);
            st = {sprintf('Input  f(t) = %s', char(f)), ''
                  };
            st = st(:);
            st{end+1} = 'Definisi: F(s) = ∫₀^∞ f(t)·e^(−st) dt';
            if numel(terms) > 1
                st{end+1} = 'Sifat linearitas: L{a·f1 + b·f2} = a·F1(s) + b·F2(s)';
                st{end+1} = sprintf('f(t) dipecah menjadi %d suku:', numel(terms));
            end
            st{end+1} = '';
            F = sym(0);
            for i = 1:numel(terms)
                Fi = simplify(laplace(terms(i), t, s));
                F = F + Fi;
                st{end+1} = sprintf('Suku %d: L{ %s } = %s', i, char(terms(i)), char(Fi)); %#ok<AGROW>
                h = ControlEngineeringLab.ruleHint(terms(i), 't');
                for j = 1:numel(h), st{end+1} = ['        ↳ ' h{j}]; end %#ok<AGROW>
            end
            Fs = simplify(F);
            st{end+1} = '';
            st{end+1} = sprintf('Hasil  F(s) = %s', char(Fs));
            % verifikasi balik
            back = simplify(ilaplace(Fs, s, t) - f);
            if isAlways(back == 0, 'Unknown', 'false')
                st{end+1} = 'Verifikasi: L^-1{F(s)} = f(t)  ✓';
            end
            R.F = Fs; R.steps = st;
            R.latex = ['F(s)=' latex(Fs)];
        end

        function R = invLaplaceSteps(str)
            syms t s
            F = ControlEngineeringLab.parseSym(str, 's');
            st = {sprintf('Input  F(s) = %s', char(F)); ''};
            [n, d] = numden(F);
            isRational = true;
            try
                sym2poly(n); sym2poly(d);
            catch
                isRational = false;
            end
            if isRational && ~isempty(symvar(d))
                pf = partfrac(F, s);
                st{end+1} = 'Langkah 1 — faktorkan penyebut & cari pole:';
                st{end+1} = sprintf('   Penyebut = %s', char(prod(factor(d))));
                pd = roots(sym2poly(d));
                st{end+1} = sprintf('   Pole: %s', ControlEngineeringLab.cplxList(pd));
                st{end+1} = 'Langkah 2 — uraikan ke pecahan parsial:';
                st{end+1} = sprintf('   F(s) = %s', char(pf));
                st{end+1} = 'Langkah 3 — invers tiap suku memakai tabel Laplace:';
                terms = ControlEngineeringLab.sumTerms(pf);
            else
                st{end+1} = 'F(s) bukan fungsi rasional murni → invers per suku (linearitas):';
                terms = ControlEngineeringLab.sumTerms(expand(F));
            end
            f = sym(0);
            for i = 1:numel(terms)
                fi = simplify(ilaplace(terms(i), s, t));
                f = f + fi;
                st{end+1} = sprintf('   L^-1{ %s } = %s', char(terms(i)), char(fi)); %#ok<AGROW>
                h = ControlEngineeringLab.ruleHint(terms(i), 's');
                for j = 1:numel(h), st{end+1} = ['        ↳ ' h{j}]; end %#ok<AGROW>
            end
            f = simplify(f);
            st{end+1} = '';
            st{end+1} = sprintf('Hasil  f(t) = %s ,  t ≥ 0', char(f));
            R.f = f; R.steps = st;
            R.latex = ['f(t)=' latex(f)];
        end

        function R = partialFraction(numStr, denStr)
            % Pecahan parsial numerik dengan residue (metode residu / cover-up)
            num = ControlEngineeringLab.parseVector(numStr, 'Numerator');
            den = ControlEngineeringLab.parseVector(denStr, 'Denominator');
            den = den(find(den ~= 0, 1):end);
            if isempty(den), error('Denominator tidak boleh nol semua.'); end
            if numel(den) < 2, error('Denominator harus berorde ≥ 1 (memuat s).'); end
            if all(num == 0), error('Numerator tidak boleh nol semua.'); end
            [r, p, k] = residue(num, den);
            p(abs(imag(p)) < 1e-10) = real(p(abs(imag(p)) < 1e-10));
            r(abs(imag(r)) < 1e-10) = real(r(abs(imag(r)) < 1e-10));
            p(abs(p) < 1e-12) = 0;
            r(abs(r) < 1e-12) = 0;

            sv = sym('s');
            st = {sprintf('F(s) = (%s) / (%s)', ControlEngineeringLab.polyStr(num, 's'), ...
                          ControlEngineeringLab.polyStr(den, 's')); ''};
            st{end+1} = sprintf('Langkah 1 — akar penyebut (pole): %s', ControlEngineeringLab.cplxList(p));
            st{end+1} = 'Langkah 2 — bentuk umum:';
            st{end+1} = '   F(s) = Σ r_i / (s − p_i)^m  +  k(s)';
            st{end+1} = '   r_i = lim (s→p_i) (s − p_i)·F(s)   (cover-up; untuk pole berulang dipakai turunan)';
            st{end+1} = 'Langkah 3 — residu yang diperoleh:';
            mult = ones(size(p));
            for i = 2:numel(p)
                if abs(p(i) - p(i-1)) < 1e-6 * max(1, abs(p(i))), mult(i) = mult(i-1) + 1; end
            end
            termsTxt = {}; latexTerms = {}; ft = {};
            for i = 1:numel(p)
                if mult(i) > 1, pw = sprintf('^%d', mult(i)); else, pw = ''; end
                st{end+1} = sprintf('   r%d = %-18s pole p%d = %-18s (pangkat %d)', i, ...
                    ControlEngineeringLab.cplxStr(r(i)), i, ControlEngineeringLab.cplxStr(p(i)), mult(i)); %#ok<AGROW>
                termsTxt{end+1} = sprintf('%s/(s %s)%s', ControlEngineeringLab.cplxStr(r(i)), ...
                    ControlEngineeringLab.shiftStr(p(i)), pw); %#ok<AGROW>
                latexTerms{end+1} = sprintf('\\frac{%s}{(s%s)%s}', ControlEngineeringLab.cplxStr(r(i)), ...
                    ControlEngineeringLab.shiftStr(p(i)), strrep(pw, '^', '^')); %#ok<AGROW>
                % invers: r * t^(m-1)/(m-1)! * e^(p t)
                m = mult(i);
                ft{end+1} = sprintf('%s·t^%d/%d!·e^(%s·t)', ControlEngineeringLab.cplxStr(r(i)), m-1, m-1, ...
                    ControlEngineeringLab.cplxStr(p(i))); %#ok<AGROW>
            end
            if ~isempty(k)
                st{end+1} = sprintf('   Sisa pembagian polinom k(s) = %s  (fungsi improper)', ControlEngineeringLab.polyStr(k, 's'));
                termsTxt{end+1} = ControlEngineeringLab.polyStr(k, 's');
                latexTerms{end+1} = ControlEngineeringLab.polyLatex(k);
            end
            st{end+1} = '';
            st{end+1} = 'Hasil pecahan parsial:';
            st{end+1} = ['   F(s) = ' strjoin(termsTxt, '  +  ')];
            st{end+1} = '';
            st{end+1} = 'Invers Laplace tiap suku (tabel: r/(s−p)^m ↔ r·t^(m−1)/(m−1)!·e^(pt)):';
            st{end+1} = ['   f(t) = ' strjoin(ft, '  +  ')];
            % bentuk sederhana dari toolbox simbolik sebagai pembanding
            Fsym = poly2sym(sym(num), sv) / poly2sym(sym(den), sv);
            fsym = simplify(ilaplace(Fsym, sv, sym('t')));
            st{end+1} = ['   Disederhanakan: f(t) = ' char(vpa(fsym, 5))];
            R.r = r; R.p = p; R.k = k; R.steps = st;
            R.latex = ['F(s)=' strjoin(latexTerms, '+')];
            R.latex = strrep(R.latex, '+-', '-');
        end

        function terms = sumTerms(f)
            if isSymType(f, 'plus')
                terms = children(f);
                if iscell(terms), terms = [terms{:}]; end
            else
                terms = f;
            end
        end

        function h = ruleHint(term, var)
            % Petunjuk sifat/tabel Laplace yang relevan untuk satu suku.
            h = {};
            str = char(term);
            outside = regexprep(str, '(exp|sin|cos|sinh|cosh|heaviside|dirac|sqrt)\([^()]*\)', 'F');
            if strcmp(var, 't')
                if contains(str, 'dirac'), h{end+1} = 'Tabel: L{δ(t)} = 1'; end
                if contains(str, 'heaviside'), h{end+1} = 'Pergeseran waktu: L{f(t−a)u(t−a)} = e^(−as)F(s)'; end
                if contains(str, 'exp'), h{end+1} = 'Pergeseran frekuensi: L{e^(at)f(t)} = F(s−a)'; end
                if contains(str, 'sinh') || contains(str, 'cosh')
                    h{end+1} = 'Tabel: L{sinh ωt} = ω/(s²−ω²),  L{cosh ωt} = s/(s²−ω²)';
                elseif contains(str, 'sin') || contains(str, 'cos')
                    h{end+1} = 'Tabel: L{sin ωt} = ω/(s²+ω²),  L{cos ωt} = s/(s²+ω²)';
                end
                hasT = ~isempty(regexp(outside, '\<t\>', 'once'));
                if hasT && contains(outside, 'F')
                    h{end+1} = 'Perkalian dengan t^n: L{t^n f(t)} = (−1)^n dⁿF(s)/dsⁿ';
                elseif hasT
                    h{end+1} = 'Tabel: L{t^n} = n!/s^(n+1)';
                end
                if isempty(symvar(term)), h{end+1} = 'Tabel: L{A} = A/s (konstanta = A·u(t))'; end
            else
                if contains(str, 'exp'), h{end+1} = 'Pergeseran waktu: e^(−as)F(s) ↔ f(t−a)u(t−a)'; end
                [~, d] = numden(term);
                try
                    c = sym2poly(d);
                    deg = numel(c) - 1;
                    pr = roots(c);
                    if any(abs(imag(pr)) > 1e-9)
                        h{end+1} = 'Pole kompleks → lengkapi kuadrat: (s+a)²+ω² ↔ e^(−at)·sin/cos(ωt)';
                    elseif deg >= 2 && numel(uniquetol(pr)) < deg
                        h{end+1} = 'Pole berulang: 1/(s+a)^n ↔ t^(n−1)e^(−at)/(n−1)!';
                    elseif deg == 1
                        h{end+1} = 'Tabel: 1/(s+a) ↔ e^(−at)';
                    elseif deg == 0
                        h{end+1} = 'Konstanta/polinom s ↔ impuls δ(t) dan turunannya';
                    end
                catch
                end
            end
        end

        % ---------------- Root Locus ----------------
        function p = clPoles(num, den, K)
            % Persamaan karakteristik: den(s) + K·num(s) = 0
            n = [zeros(1, numel(den) - numel(num)), num];
            p = roots(den + K * n);
        end

        function st = classifyStability(p)
            tol = 1e-7 * max(1, max(abs(p)));
            re = real(p);
            if any(re > tol)
                st = 'unstable';
            elseif any(abs(re) <= tol)
                axisP = p(abs(re) <= tol);
                % pole berulang di sumbu jω -> tidak stabil
                if numel(uniquetol(imag(axisP), 1e-5)) < numel(axisP)
                    st = 'unstable';
                else
                    st = 'marginal';
                end
            else
                st = 'stable';
            end
        end

        function kc = criticalGains(num, den, kgrid)
            % Cari K di mana pole closed-loop memotong sumbu imajiner (bisection).
            kgrid = unique([kgrid(isfinite(kgrid) & kgrid >= 0), linspace(0, 10 * max([kgrid(isfinite(kgrid)), 1]), 400)]);
            f = @(K) max(real(ControlEngineeringLab.clPoles(num, den, K)));
            v = arrayfun(f, kgrid);
            kc = [];
            for i = 2:numel(kgrid)
                if sign(v(i)) ~= sign(v(i-1)) && v(i-1) ~= 0
                    a = kgrid(i-1); b = kgrid(i);
                    for it = 1:60
                        m = (a + b) / 2;
                        if sign(f(m)) == sign(f(a)), a = m; else, b = m; end
                    end
                    kc(end+1) = (a + b) / 2; %#ok<AGROW>
                end
            end
            kc = kc(kc > 1e-9);
        end

        function [zeta, wn] = dampInfo(p)
            wn = abs(p);
            zeta = -real(p) ./ wn;
            zeta(wn == 0) = NaN;
        end

        % ---------------- PID ----------------
        function C = buildController(Kp, Ki, Kd, on, Tf)
            s = tf('s');
            C = tf(0);
            if on(1), C = C + Kp; end
            if on(2), C = C + Ki / s; end
            if on(3), C = C + Kd * s / (Tf * s + 1); end   % D dengan filter orde 1
        end

        function name = configName(P, I, D)
            names = {'P', 'PI', 'PD', 'PID'};
            idx = find([P && ~I && ~D, P && I && ~D, P && ~I && D, P && I && D], 1);
            if isempty(idx), name = 'Custom'; else, name = names{idx}; end
        end

        function [m, status] = responseMetrics(sys, r)
            % m = [Tr Ts Tp Mp ess] untuk input step berbesar r.
            m = nan(1, 5);
            if ~isstable(sys)
                p = pole(sys);
                if ~any(real(p) > 1e-9) && strcmp(ControlEngineeringLab.classifyStability(p), 'marginal')
                    status = 'Batas stabil';
                else
                    status = 'Tidak stabil';
                end
                return
            end
            S = stepinfo(r * sys);
            yss = dcgain(sys) * r;
            m = [S.RiseTime, S.SettlingTime, S.PeakTime, S.Overshoot, r - yss];
            m(abs(m) < 1e-10) = 0;
            status = 'Stabil';
        end

        function rep = disturbanceReport(t, yD, yRef, td, r)
            after = t >= td;
            if ~any(after(1:end-1))
                rep = {'Waktu gangguan td melebihi waktu simulasi. Perkecil td atau perbesar waktu simulasi.'};
                return
            end
            dev = yD - yRef;
            [dmax, im] = max(abs(dev(after)));
            ta = t(after);
            band = 0.02 * max(abs(r), 1e-6);
            outside = find(abs(yD(after) - r) > band);
            rep = {sprintf('Gangguan diberikan pada t = %.3g s', td)
                   sprintf('Simpangan maksimum : %.4g  (pada t = %.3g s)', dmax, ta(im))
                   sprintf('Nilai akhir y(end) : %.4g   (setpoint %.4g)', yD(end), r)};
            if isempty(outside)
                rep{end+1} = 'Keluaran tetap di dalam pita ±2% setpoint.';
            elseif outside(end) < numel(ta)
                rep{end+1} = sprintf('Waktu pulih (±2%%)  : %.3g s setelah gangguan', ta(outside(end)) - td);
            else
                rep{end+1} = sprintf('Tidak kembali ke setpoint (offset %.4g)', yD(end) - r);
                rep{end+1} = '→ tambahkan aksi integral (I) / perpanjang waktu simulasi';
            end
        end

        % ---------------- Black Box (identifikasi manual) ----------------
        function D = readIOData(file)
            [~, ~, e] = fileparts(file);
            if strcmpi(e, '.mat')
                S = load(file);
                if ~all(isfield(S, {'t', 'u', 'y'})), error('File MAT harus berisi variabel t, u, y.'); end
                D.t = S.t(:); D.u = S.u(:); D.y = S.y(:);
            else
                M = readmatrix(file);
                if size(M, 2) < 3, error('File CSV harus memiliki 3 kolom: t, u, y.'); end
                D.t = M(:,1); D.u = M(:,2); D.y = M(:,3);
            end
            ok = all(isfinite([D.t D.u D.y]), 2);
            D.t = D.t(ok); D.u = D.u(ok); D.y = D.y(ok);
            if numel(D.t) < 20, error('Data terlalu sedikit (minimal 20 sampel).'); end
            if any(diff(D.t) <= 0), error('Kolom waktu harus naik monoton.'); end
        end

        function R = identifySystem(D, mode)
            t = D.t; u = D.u; y = D.y; N = numel(t);
            st = {'=== 1. Pengamatan data ==='};
            % deteksi waktu & besar step input
            u0 = u(1);
            k0 = find(abs(u - u0) > 0.5 * max(abs(u - u0)), 1);
            if isempty(k0), error('Input tidak berubah: data bukan uji step.'); end
            tstep = t(k0);
            du = mean(u(k0:end)) - u0;
            w = max(5, 2 * floor(N / 200) + 1);
            ys = smoothdata(y, 'movmean', w);                    % redam noise
            y0 = mean(y(1:max(k0-1, 1)));
            nEnd = max(5, round(0.1 * N));
            yss = mean(y(end-nEnd+1:end));
            dy = yss - y0;
            K = dy / du;
            noise = std(y(end-nEnd+1:end));
            st{end+1} = sprintf('Input step   : u %.4g → %.4g pada t = %.4g s (Δu = %.4g)', u0, u0+du, tstep, du);
            st{end+1} = sprintf('Output       : y0 = %.4g, y∞ = %.4g (rata-rata 10%% data akhir)', y0, yss);
            st{end+1} = sprintf('Noise (std)  : %.3g   → data dihaluskan moving-average %d titik', noise, w);
            st{end+1} = sprintf('Gain statis  : K = Δy/Δu = %.4g', K);

            ta = t(k0:end) - tstep;
            yn = (ys(k0:end) - y0) / dy;                         % respons ternormalisasi 0→1
            [ymax, ipk] = max(yn);
            Mp = ymax - 1;
            st{end+1} = sprintf('Overshoot    : Mp = %.2f %%', 100 * Mp);
            st{end+1} = '';
            st{end+1} = '=== 2. Estimasi orde sistem ===';
            thr = max(0.02, 3 * noise / abs(dy));
            hasOS = Mp > thr;
            if hasOS
                st{end+1} = sprintf('Mp (%.1f%%) > ambang noise (%.1f%%) → respons berosilasi.', 100*Mp, 100*thr);
                st{end+1} = 'Sistem orde 1 tidak mungkin overshoot → minimal ORDE 2 (underdamped).';
            else
                st{end+1} = 'Tidak ada overshoot signifikan → kandidat ORDE 1 (+ waktu tunda).';
            end
            st{end+1} = '';
            st{end+1} = '=== 3. Penentuan parameter model ===';
            models = {};
            if any(strcmp(mode, {'auto', 'fo'}))
                t28 = ControlEngineeringLab.crossTime(ta, yn, 0.283);
                t63 = ControlEngineeringLab.crossTime(ta, yn, 0.632);
                tau = 1.5 * (t63 - t28);
                theta = max(0, t63 - tau);
                G1 = tf(K, [tau 1], 'InputDelay', theta);
                st{end+1} = '[Orde 1 + delay]  G(s) = K·e^(−θs)/(τs+1), metode dua titik (Smith):';
                st{end+1} = sprintf('   t28.3%% = %.4g s, t63.2%% = %.4g s', t28, t63);
                st{end+1} = sprintf('   τ = 1.5(t63−t28) = %.4g s,  θ = t63 − τ = %.4g s', tau, theta);
                st{end+1} = sprintf('   G1(s) = %.4g·e^(−%.3gs) / (%.4gs + 1)', K, theta, tau);
                models{end+1} = ControlEngineeringLab.evalModel('Orde 1 + delay', G1, D, u0, y0);
            end
            if any(strcmp(mode, {'auto', 'so'}))
                if ~hasOS
                    if strcmp(mode, 'so')
                        error('Metode orde 2 underdamped membutuhkan overshoot pada data, sedangkan data tidak overshoot.');
                    end
                else
                    tp = ta(ipk);
                    L = log(Mp);
                    zeta = -L / sqrt(pi^2 + L^2);
                    wn = pi / (tp * sqrt(1 - zeta^2));
                    G2 = tf(K * wn^2, [1 2*zeta*wn wn^2]);
                    st{end+1} = '[Orde 2]  G(s) = K·ωn² / (s² + 2ζωn·s + ωn²):';
                    st{end+1} = sprintf('   Peak time tp = %.4g s, Mp = %.4g', tp, Mp);
                    st{end+1} = sprintf('   ζ  = −ln(Mp)/√(π² + ln²Mp) = %.4f', zeta);
                    st{end+1} = sprintf('   ωn = π / (tp·√(1−ζ²)) = %.4f rad/s', wn);
                    st{end+1} = sprintf('   G2(s) = %.4g / (s² + %.4gs + %.4g)', K*wn^2, 2*zeta*wn, wn^2);
                    models{end+1} = ControlEngineeringLab.evalModel('Orde 2', G2, D, u0, y0);
                end
            end
            st{end+1} = '';
            st{end+1} = '=== 4-5. Perbandingan model vs data & akurasi ===';
            st{end+1} = 'Fit = 100·(1 − ‖y − ŷ‖ / ‖y − ȳ‖)  (NRMSE)';
            fits = cellfun(@(m) m.fit, models);
            for i = 1:numel(models)
                st{end+1} = sprintf('   %-16s RMSE = %.4g,  MAE = %.4g,  Fit = %.2f %%', ...
                    models{i}.name, models{i}.rmse, models{i}.mae, models{i}.fit); %#ok<AGROW>
            end
            [~, best] = max(fits);
            st{end+1} = '';
            st{end+1} = '=== 6. Kesimpulan ===';
            st{end+1} = sprintf('Model terpilih: %s (fit tertinggi %.2f %%).', models{best}.name, fits(best));
            Gb = models{best}.G; [nb, db] = tfdata(Gb, 'v');
            st{end+1} = sprintf('   G(s) = (%s) / (%s)', ControlEngineeringLab.polyStr(nb, 's'), ...
                ControlEngineeringLab.polyStr(db, 's'));
            if Gb.InputDelay > 0
                st{end+1} = sprintf('          × e^(−%.4g s)', Gb.InputDelay);
            end
            R.models = models; R.best = best; R.steps = st;
        end

        function m = evalModel(name, G, D, u0, y0)
            yhat = lsim(G, D.u - u0, D.t) + y0;
            e = D.y - yhat;
            m.name = name; m.G = G; m.yhat = yhat;
            m.rmse = sqrt(mean(e.^2));
            m.mae = mean(abs(e));
            m.fit = 100 * (1 - norm(e) / norm(D.y - mean(D.y)));
        end

        function tc = crossTime(t, y, level)
            i = find(y >= level, 1);
            if isempty(i), error('Respons tidak mencapai %.1f%% nilai akhir.', 100 * level); end
            if i == 1, tc = t(1); return, end
            tc = t(i-1) + (level - y(i-1)) * (t(i) - t(i-1)) / (y(i) - y(i-1));
        end

        % ---------------- format tampilan ----------------
        function s = polyStr(c, v)
            n = numel(c) - 1; parts = {};
            for i = 1:numel(c)
                a = c(i); e = n - i + 1;
                if a == 0, continue, end
                if e == 0, term = sprintf('%.4g', abs(a));
                else
                    if abs(a) == 1, co = ''; else, co = sprintf('%.4g', abs(a)); end
                    if e == 1, term = [co v]; else, term = sprintf('%s%s^%d', co, v, e); end
                end
                if isempty(parts)
                    if a < 0, term = ['-' term]; end
                else
                    if a < 0, term = ['- ' term]; else, term = ['+ ' term]; end
                end
                parts{end+1} = term; %#ok<AGROW>
            end
            if isempty(parts), s = '0'; else, s = strjoin(parts, ' '); end
        end

        function s = polyLatex(c)
            s = regexprep(ControlEngineeringLab.polyStr(c, 's'), 's\^(\d+)', 's^{$1}');
            s = strrep(s, ' ', '');
        end

        function s = tfLatex(num, den)
            s = ['\frac{' ControlEngineeringLab.polyLatex(num) '}{' ControlEngineeringLab.polyLatex(den) '}'];
        end

        function s = cplxStr(z)
            if abs(imag(z)) < 1e-10
                s = sprintf('%.4g', real(z));
            else
                s = sprintf('%.4g%+.4gj', real(z), imag(z));
            end
        end

        function s = shiftStr(p)
            % (s - p) dalam bentuk rapi
            if abs(imag(p)) < 1e-10
                if p == 0, s = ''; elseif p < 0, s = sprintf('+%.4g', -p); else, s = sprintf('-%.4g', p); end
            else
                s = sprintf('-(%s)', ControlEngineeringLab.cplxStr(p));
            end
        end

        function s = cplxList(z)
            if isempty(z), s = '-'; return, end
            s = strjoin(arrayfun(@ControlEngineeringLab.cplxStr, z(:)', 'UniformOutput', false), ',  ');
        end

        function c = cplxCells(z)
            c = arrayfun(@ControlEngineeringLab.cplxStr, z(:), 'UniformOutput', false);
        end

        function v = niceCeil(x)
            if x <= 0, v = 1; return, end
            e = 10^floor(log10(x));
            m = [1 2 2.5 5 10];
            v = e * m(find(m * e >= x, 1));
        end

        function safeYlim(ax, y)
            y = y(isfinite(y));
            if isempty(y), return, end
            lo = min(y); hi = max(y);
            if hi - lo < 1e-9, hi = lo + 1; end
            pad = 0.08 * (hi - lo);
            ylim(ax, [lo - pad, hi + pad]);
        end

        function h = passwordHtml()
            h = ['<html><body style="margin:0;padding:0;overflow:hidden">' ...
                 '<input id="pw" type="password" placeholder="Masukkan password" autocomplete="off" ' ...
                 'style="width:100%;height:30px;box-sizing:border-box;border:1px solid #a8a8a8;' ...
                 'border-radius:3px;padding:0 7px;font-family:Helvetica,Arial,sans-serif;font-size:12px;outline-color:#1a2a4d">' ...
                 '<script>function setup(h){var el=document.getElementById("pw");' ...
                 'el.addEventListener("input",function(){h.Data=el.value;});' ...
                 'el.addEventListener("keydown",function(e){if(e.key==="Enter"){h.Data=el.value;h.sendEventToMATLAB("enter",el.value);}});' ...
                 'h.addEventListener("clear",function(){el.value="";});}</script></body></html>'];
        end
    end
end
