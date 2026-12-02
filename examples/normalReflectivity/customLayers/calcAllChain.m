

%Calculates the reflectivity and SLD for the whole chain.....
clear allRefs allSlds

chain = results.chain;
[problemStruct,controlsStruct] = parseClassToStructs(problem,controls);
nSamples = size(chain,1);
controlsStruct.calcSLD = 1;

% for i = 1:nSamples
% 
%     theseVals = chain(i,:);
%     problemStruct.fitParams = theseVals;
%     problemStruct_unp = unpackParams(problemStruct);    % Puts the fitpars in the right place...
%     thisResult = reflectivityCalculation_mex(problemStruct_unp,controlsStruct);
% 
%     allRefs{i} = thisResult.reflectivity;
%     allSlds{i} = thisResult.sldProfiles;
% 
% end

result = reflectivityCalculation(problemStruct,controlsStruct);
pI = refPercentileConfidenceIntervals(chain,problemStruct,controlsStruct,result);



%% Normalised residuals....
% Calculate normalized residuals using the best-fit reflectivity.
%% Normalised residuals and diagnostic statistics

data = results.shiftedData;
ref  = results.reflectivity;

nContrasts = numel(data);

res = cell(nContrasts,1);
resStats = zeros(nContrasts,7);

for i = 1:nContrasts

    thisData = data{i};
    thisRef  = ref{i};

    % Normalised residuals
    z = (thisData(:,2) - thisRef(:,2)) ./ thisData(:,3);

    % Remove invalid values
    z = z(isfinite(z));

    res{i} = z;

    % Residual statistics
    n = numel(z);

    meanRes = mean(z);
    stdRes  = std(z);
    rmsRes  = sqrt(mean(z.^2));
    medianAbs = median(abs(z));

    frac1 = mean(abs(z) <= 1);
    frac2 = mean(abs(z) <= 1.96);

    % Lag-1 autocorrelation (in data-point order)
    if n > 1
        C = corrcoef(z(1:end-1), z(2:end));
        lag1 = C(1,2);
    else
        lag1 = NaN;
    end

    resStats(i,:) = [n meanRes stdRes rmsRes ...
                     medianAbs frac1 frac2];

    fprintf('\nContrast %d\n',i);
    fprintf('  Number of points:       %d\n',n);
    fprintf('  Mean residual:          %.3f\n',meanRes);
    fprintf('  Standard deviation:     %.3f\n',stdRes);
    fprintf('  RMS residual:           %.3f\n',rmsRes);
    fprintf('  Median absolute:        %.3f\n',medianAbs);
    fprintf('  Fraction within +/-1:   %.1f%%\n',100*frac1);
    fprintf('  Fraction within +/-1.96: %.1f%%\n',100*frac2);
    fprintf('  Lag-1 autocorrelation:  %.3f\n',lag1);

end

% Summary table
contrast = (1:nContrasts)';
statsTable = table(contrast, resStats(:,1), resStats(:,2), ...
    resStats(:,3), resStats(:,4), resStats(:,5), ...
    100*resStats(:,6), 100*resStats(:,7), ...
    'VariableNames', {'Contrast','N','Mean','StdDev', ...
    'RMS','MedianAbs','Within1_percent','Within196_percent'});

disp(statsTable);

%% Plot normalised residuals

figure(2); clf
hold on

for i = 1:nContrasts
    plot(data{i}(:,1), ...
         (data{i}(:,2)-ref{i}(:,2))./data{i}(:,3), ...
         'DisplayName',sprintf('Contrast %d',i));
end

set(gca,'XScale','log');

yline(0,'k-');
yline(1,'k:');
yline(-1,'k:');
yline(1.96,'r--');
yline(-1.96,'r--');

xlabel('Q');
ylabel('Normalised residual');
legend('Location','best');
grid on
hold off



%%


%% Residual distribution diagnostics

figure(3); clf

for i = 1:nContrasts

    subplot(nContrasts,2,2*i-1)

    histogram(res{i}, 'Normalization','pdf');
    hold on

    % Standard normal reference distribution
    x = linspace(-5,5,200);
    plot(x,normpdf(x),'r--','LineWidth',1.5);

    xline(0,'k-');
    xlabel('Normalised residual');
    ylabel('Probability density');
    title(sprintf('Contrast %d: histogram',i));
    hold off

    subplot(nContrasts,2,2*i)

    qqplot(res{i});
    title(sprintf('Contrast %d: normal Q-Q plot',i));

end







% data = results.shiftedData;
% figure(500); clf
% 
% for n = 1:3
%     mult = 2^(4*n);
%     thisData = data{n};
%     subplot(1,2,1);
% 
%     dataX = thisData(:,1);
%     dataY = thisData(:,2)./mult;
%     dataErr = thisData(:,3)./mult;
%     errorbar(dataX, dataY, dataErr, 'o');
%     hold on
% 
%     for i = 1:nSamples
%         thisFit = allRefs{i}{n};
%         plot(thisFit(:,1), thisFit(:,2)./mult, '-', 'Color', [0.7 0.7 0.7]);
%         drawnow limitrate
%         hold on
% 
%         subplot(1,2,2);
%         thisSld = allSlds{i}{n};
%         plot(thisSld(:,1), thisSld(:,2), '-', 'Color', [0.7 0.7 0.7]);
%         hold on
%         drawnow limitrate
%     end
% end
% 
% subplot(1,2,1);
% set(gca,'YScale','log','XScale','log')