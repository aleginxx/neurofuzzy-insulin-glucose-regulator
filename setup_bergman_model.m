% Bergman Minimal Model Parameters
p1 = 0.028;    
p2 = 0.025;     
p3 = 5e-5;      

Gb = 90;    
Ib = 15;      

% Simulation settings
tspan = [0 400];    % long enough for last scenario
G0 = 90;            % Start at basal glucose
X0 = 0;             % Initial insulin effect
I = Ib;             % Constant insulin infusion

% Simulation Scenarios
scenarios = {
    @(t) (t>=50)*10, ...                                   % 1. step 10 at T=50
    @(t) (t>=50)*20, ...                                   % 2. step 20 at T=50
    @(t) (t>=50)*30, ...                                   % 3. step 30 at T=50
    @(t) (t>=50)*40, ...                                   % 4. step 40 at T=50
    @(t) (t>=50)*60, ...                                   % 5. step 60 at T=50
    @(t) (t>=50)*80, ...                                   % 6. step 80 at T=50
    @(t) (t>=50)*30 + (t>=200)*60 + (t>=350)*50, ...       % 7. multi-step: 30, then 60, then 50
    @(t) 0, ...                                            % 8. no disturbance (but noise later)
    @(t) (t>=50)*30, ...                                   % 9. step 30 + noise
    @(t) (t>=50)*60, ...                                   % 10. step 60 + noise
    @(t) 0 ...                                             % 11. white noise
};

% White noise 
noiseAmp = 5;  

% Run simulation
for k = 1:11
    inputFcn = scenarios{k};

    bergman_ode = @(t,y) [
        - (y(2) + p1)*(y(1) - Gb) + inputFcn(t) + ...
          ((k>=8) * noiseAmp * randn),   
        - p2*y(2) + p3*(I - Ib)
    ];

    [t,Y] = ode45(bergman_ode, tspan, [G0, X0]);

    G_final = Y(end,1);
    X_final = Y(end,2);

    G_dev = G_final - Gb;
    I_dev = X_final / p3;   % back-calc insulin deviation

    fprintf('Scenario %2d:\n', k);
    fprintf('   Final Glucose deviation = %+8.3f mg/dL\n', G_dev);
    fprintf('   Final Insulin deviation = %+8.3f microU/mL\n\n', I_dev);

    figure(k);
    subplot(2,1,1);
    plot(t,Y(:,1),'LineWidth',1.5);
    xlabel('Time (min)'); ylabel('Glucose (mg/dL)');
    title(sprintf('Scenario %d - Glucose',k)); grid on;

    subplot(2,1,2);
    plot(t,X_final/p3 + Ib,'LineWidth',1.5);
    xlabel('Time (min)'); ylabel('Insulin (microU/mL)');
    title(sprintf('Scenario %d - Insulin',k)); grid on;

    filename = sprintf('No_Controller_Scenario_%d.png', k);
    exportgraphics(gcf, filename, 'Resolution',300);
end
