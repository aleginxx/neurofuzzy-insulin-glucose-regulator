%% Simulink output : no disturbance, meal input = 0
G1 = out.simout_G.signals.values;
I1 = out.simout_I.signals.values;
t1 = out.simout_G.time;

train_data{1} = [G1-90, [0; diff(G1)./diff(t1)], I1];
save('simRun1_no_disturbance.mat','G1','I1','t1');

%% Simulink output : step input = 0-10 at t = 50
G2 = out.simout_G.signals.values;
I2 = out.simout_I.signals.values;
t2 = out.simout_G.time;

train_data{2} = [G2-90, [0; diff(G2)./diff(t2)], I2];
save('simRun2_light_meal.mat','G2','I2','t2');

%% Simulink output : step input = 0-20 at t = 50
G3 = out.simout_G.signals.values;
I3 = out.simout_I.signals.values;
t3 = out.simout_G.time;

train_data{3} = [G3-90, [0; diff(G3)./diff(t3)], I3];
save('simRun3_light_meal.mat','G3','I3','t3');

%% Simulink output : step input = 0-30 at t = 50
G4 = out.simout_G.signals.values;
I4 = out.simout_I.signals.values;
t4 = out.simout_G.time;

train_data{4} = [G4-90, [0; diff(G4)./diff(t4)], I4];
save('simRun4_medium_meal.mat','G4','I4','t4');

%% Simulink output : step input = 0-40 at t = 50
G5 = out.simout_G.signals.values;
I5 = out.simout_I.signals.values;
t5 = out.simout_G.time;

train_data{5} = [G5-90, [0; diff(G5)./diff(t5)], I5];
save('simRun5_medium_meal.mat','G5','I5','t5');

%% Simulink output : step input = 0-60 at t = 50
G6 = out.simout_G.signals.values;
I6 = out.simout_I.signals.values;
t6 = out.simout_G.time;

train_data{6} = [G6-90, [0; diff(G6)./diff(t6)], I6];
save('simRun6_heavy_meal.mat','G6','I6','t6');

%% Simulink output : step input = 0-80 at t = 50
G7 = out.simout_G.signals.values;
I7 = out.simout_I.signals.values;
t7 = out.simout_G.time;

train_data{7} = [G7-90, [0; diff(G7)./diff(t7)], I7];
save('simRun7_heavy_meal.mat','G7','I7','t7');

%% Simulink output : multiple step input
% Breakfast step input = 30 at t = 50
% Lunch     step input = 60 at t = 200
% Dinner    step input = 50 at t = 350

G8 = out.simout_G.signals.values;
I8 = out.simout_I.signals.values;
t8 = out.simout_G.time;

train_data{8} = [G8-90, [0; diff(G8)./diff(t8)], I8];
save('simRun8_daily_meals.mat','G8','I8','t8');

%% Simulink output : added white noise, meal input = 0
G9 = out.simout_G.signals.values;
I9 = out.simout_I.signals.values;
t9 = out.simout_G.time;

train_data{9} = [G9-90, [0; diff(G9)./diff(t9)], I9];
save('simRun9_white_noise_no_disturbance.mat','G9','I9','t9');

%% Simulink output : added white noise, step input = 0-30 at t = 50
G10 = out.simout_G.signals.values;
I10 = out.simout_I.signals.values;
t10 = out.simout_G.time;

train_data{10} = [G10-90, [0; diff(G10)./diff(t10)], I10];
save('simRun10_white_noise_medium_meal.mat','G10','I10','t10');

%% Simulink output : added white noise, step input = 0-60 at t = 50
G11 = out.simout_G.signals.values;
I11 = out.simout_I.signals.values;
t11 = out.simout_G.time;

train_data{11} = [G11-90, [0; diff(G11)./diff(t11)], I11];
save('simRun11_white_noise_heavy_meal.mat','G11','I11','t11');

%% Append all data to one array
files = dir('*.mat');
all_data = [];


for k = 1:length(files)
    %fprintf('%d: %s\n', k, files(k).name);
    S = load(files(k).name);

    tokens = regexp(files(k).name, 'simRun(\d+)', 'tokens');
    runNum = tokens{1}{1};

    Gname = ['G' runNum];
    Iname = ['I' runNum];
    tname = ['t' runNum];  

    %fprintf('%d: G is %s, I is %s and t is %t\n', k, Gname, Iname, tname);
    
    G = S.(Gname);
    I = S.(Iname);
    t = S.(tname);

    G_err = G - 90;
    dG = [0; diff(G)./diff(t)];

    data = [G_err, dG, I];

    all_data = [all_data; data];
end

%% Plot all .mat files
files = dir('simRun*.mat');

for k = 1:length(files)
    % Load file
    S = load(files(k).name);

    tokens = regexp(files(k).name, 'simRun(\d+)', 'tokens');
    runNum = tokens{1}{1};

    Gname = ['G' runNum];
    Iname = ['I' runNum];
    tname = ['t' runNum];

    G = S.(Gname);
    I = S.(Iname);
    t = S.(tname);

    figure('Name', files(k).name, 'NumberTitle', 'off');

    subplot(2,1,1);
    plot(t, G, 'LineWidth', 1.5);
    hold on;
    yline(90, '--r', 'Setpoint 90');
    xlabel('Time (min)');
    ylabel('Glucose (mg/dL)');
    title(['Simulation ' runNum ' - Glucose']);
    grid on;

    subplot(2,1,2);
    plot(t, I, 'LineWidth', 1.5);
    xlabel('Time (min)');
    ylabel('Insulin (mU/L)');
    title(['Simulation ' runNum ' - Insulin']);
    grid on;

    filename = sprintf('PID_Scenario_%s.png', runNum);
    exportgraphics(gcf, filename, 'Resolution',300);
end
