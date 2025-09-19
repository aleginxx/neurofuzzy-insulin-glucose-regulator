function fuzzy_glucose_control()
clc; clear; close all;

%% Model parameters
Gb   = 90;          % glucose setpoint
Ib   = 15;          % insulin setpoint
p1   = 0.028;       % glucose decay (not due to insulin)
p2   = 0.025;       % insulin action decay
p3   = 1e-1;        % 1insulin sensitivity
dt   = 0.1;         % simulation time step
Tend = 500;         % total simulation time
t    = (0:dt:Tend).'; 

% Sensor noise
noiseStd   = 3;  
  
I_min      = 0;
I_max      = 200;
riseRate   = 5;          
fallRate   = 5;        

% Initial conditions
G0 = 200;   
X0 = 0;

% Filtering / robustness params
alpha    = 0.2;   % EMA filter coefficient for glucose 
dead_e   = 5;     % deadband for error
dead_de  = 1;     % deadband for derivative
tau_u    = 2.0;   % actuator lag time constant 

%% Sugeno Fuzzy Controller
FZ = struct();
% Error MF breakpoints 
FZ.e.N = [-100 -50   0];
FZ.e.Z = [ -20   0  10];
FZ.e.P = [   0  50 200];

% dError MF breakpoints
FZ.de.N = [-50 -25   0];
FZ.de.Z = [-10   0  10];
FZ.de.P = [  0  25  50];

% Sugeno singletons
FZ.u.Low    = -10;   % decrease insulin if glucose < setpoint
FZ.u.Medium = 0;     % around setpoint

%% Simulation Scenarios
Scenarios = {
    struct('name','No disturbance','meals',[0],'mealTimes',[50],'noise',false)
    struct('name','Light meal 10','meals',[10],'mealTimes',[50],'noise',false)
    struct('name','Light meal 20','meals',[20],'mealTimes',[50],'noise',false)
    struct('name','Medium meal 30','meals',[30],'mealTimes',[50],'noise',false)
    struct('name','Medium meal 40','meals',[40],'mealTimes',[50],'noise',false)
    struct('name','Heavy meal 60','meals',[60],'mealTimes',[50],'noise',false)
    struct('name','Heavy meal 80','meals',[80],'mealTimes',[50],'noise',false)
    struct('name','Daily meals [30,60,50]',...
           'meals',[30 60 50],'mealTimes',[50 200 350],'noise',false)
    struct('name','Noise only','meals',[0],'mealTimes',[50],'noise',true)
    struct('name','Noise + Medium meal 30','meals',[30],'mealTimes',[50],'noise',true)
    struct('name','Noise + Heavy meal 60','meals',[60],'mealTimes',[50],'noise',true)
};

results = cell(numel(Scenarios),1);

%% Run simulation
for s = 1:numel(Scenarios)
    sc = Scenarios{s};
    fprintf('Running Fuzzy Scenario %d: %s\n', s, sc.name);

    % run fuzzy simulation
    OUT = runScenarioMulti(sc.meals, sc.mealTimes, sc.noise);

    results{s} = OUT;

    figure('Name',sprintf('Fuzzy Scenario %d: %s',s,sc.name),'Color','w');
    subplot(2,1,1);
    plot(t,OUT.G,'b','LineWidth',1.5);
    hold on; yline(Gb,'r--','Gb=90');
    xlabel('Time (min)'); ylabel('Glucose (mg/dL)');
    title(['Glucose - ' sc.name]); grid on;

    subplot(2,1,2);
    plot(t,OUT.I,'b','LineWidth',1.5);
    hold on; yline(Ib,'r--','Ib=15');
    xlabel('Time (min)'); ylabel('Insulin (µU/mL)');
    title(['Insulin - ' sc.name]); grid on;

    filename = sprintf('Fuzzy_Scenario_%02d_%s.png', s, regexprep(sc.name,'\s+','_'));
    exportgraphics(gcf, filename, 'Resolution',300);

end

%% Scenario for mulyiplr meals
    function OUT = runScenarioMulti(mealSteps, mealTimes, useNoiseFlag)
        % Preallocate
        G = zeros(numel(t),1); X = zeros(numel(t),1); I = zeros(numel(t),1);
        G(1) = G0;  X(1) = X0;  I(1) = Ib;

        Gf = G0;  
        e_prev = G0 - Gb;

        for k = 1:numel(t)-1
            D = 0;
            for m = 1:length(mealSteps)
                if t(k) >= mealTimes(m)
                    D = D + mealSteps(m);
                end
            end

            Gm = G(k);
            if useNoiseFlag
                Gm = Gm + noiseStd*randn;
            end

            Gf = alpha*Gm + (1-alpha)*Gf;   % exponential moving average

            e  = Gf - Gb;
            de = e - e_prev;

            if abs(e) < dead_e, e = 0; end
            if abs(de) < dead_de, de = 0; end

            u_cmd = fuzzySugeno(e, de, FZ);

            u_total = Ib + u_cmd;

            u_sat = min(max(u_total, I_min), I_max);

            Iref_next = I(k) + (dt/tau_u)*(u_sat - I(k));

            maxRise = riseRate * dt;
            maxFall = fallRate * dt;
            du = Iref_next - I(k);
            du = min(max(du, -maxFall), maxRise);
            I(k+1) = I(k) + du;

            % Bergman model
            dG = - (X(k) + p1) * (G(k) - Gb) + D;
            dX = - p2*X(k) + p3 * (I(k) - Ib);
            G(k+1) = G(k) + dt * dG;
            X(k+1) = X(k) + dt * dX;

            e_prev = e;
        end

        OUT.G = G;
        OUT.I = I;
    end

%% Controller
    function u = fuzzySugeno(e, de, FZ)
        % Gains (tuned lower for noise robustness)
        Kp = 0.25;   % was 0.5
        Kd = 0.05;   % derivative damping

        % Triangular memberships
        mu_e = [trimf(e,FZ.e.N), trimf(e,FZ.e.Z), trimf(e,FZ.e.P)];
        mu_d = [trimf(de,FZ.de.N), trimf(de,FZ.de.Z), trimf(de,FZ.de.P)];

        % Rule firing strengths
        w = zeros(3,3);
        for i=1:3
            for j=1:3
                w(i,j) = mu_e(i)*mu_d(j);
            end
        end

        % Sugeno consequents
        U = [FZ.u.Low,    FZ.u.Medium, Kp*e - Kd*de;   % e=N
             FZ.u.Low,    FZ.u.Medium, Kp*e - Kd*de;   % e=Z
             FZ.u.Medium, Kp*e - Kd*de, Kp*e - Kd*de]; % e=P

        % Weighted average
        num = sum(sum(w .* U));
        den = sum(w,'all') + eps;
        u   = num/den;
    end

%% Define trianguar MFs
    function m = trimf(x, abc)
        a = abc(1); b = abc(2); c = abc(3);
        if (x <= a) || (x >= c), m = 0;
        elseif x == b, m = 1;
        elseif x > a && x < b, m = (x-a)/(b-a);
        else, m = (c-x)/(c-b);
        end
    end
end
