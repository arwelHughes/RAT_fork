function [project,results,sampler] = runParamonte(project,inputControls,pmPars)

global logFunc;

% Check the input classes to make sure they are of correct type
if ~isa(pmPars,'pmPars')
    error('Third input must be a ''pmPars'' object');
elseif ~isa(project,'projectClass')
    error('First input must be a ''projectClass'' object');
elseif ~isa(inputControls,'controlsClass')
    error('Second input must be a ''controlsClass'' object');
end


rng('default');

% Split problem using the routines from RAT..
[problemStruct,controls] = parseClassToStructs(project,inputControls);

%controls.parallel = coderEnums.parallelOptions.Points;

% Make an instance of the paramonte objective function class
logFunc = pmLogFunction();

fitNames = getFitNames(problemStruct);
fitPriors = getFittedPriors(fitNames, problemStruct.priorNames, ...
                            problemStruct.priorValues, problemStruct.fitLimits);

nDims = length(problemStruct.fitParams);
testPars = problemStruct.fitParams;

% Scale the parameters
problemStruct = scalePars(problemStruct);

% Also need to scale the priors...
%scaledPriors = scalePriors(problemStruct,fitPriors);

logFunc.problemStruct = problemStruct;
logFunc.priors = fitPriors; %scaledPriors;
logFunc.controls = controls;
logFunc.NDIM = nDims;
logFunc.scaled = true;

% Create a paramonte object
sampler = pm.sampling.Paradram();
sampler.spec.randomSeed = 28457353; % make sampling reproducible.
sampler.spec.outputRestartFileFormat = "ascii";

scaledMins = zeros(length(testPars),1);
scaledMaxs = ones(length(testPars),1);


if ~isempty(pmPars.covMat)
    sampler.spec.proposalCov = covMat; % pmpd.spec.proposalStartCovMat = covMat; % Note SCALED covmat
end

if ~isempty(pmPars.delayedRejectionCount)
    sampler.spec.proposalDelayedRejectionCount = pmPars.delayedRejectionCount; % pmpd.spec.delayedRejectionCount = pmPars.delayedRejectionCount;
end

% name = pmPars.name;
% pmpd.reportEnabled = false;
% pmpd.spec.outputFileName = sprintf("./paramonte_out/%s",name);%,datestr(now,30)); 
% pmpd.spec.domainLowerLimitVec = scaledMins;%problemStruct.fitLimits(:,1);
% pmpd.spec.domainUpperLimitVec = scaledMaxs;%problemStruct.fitLimits(:,2);
% pmpd.spec.overwriteRequested = true;
% pmpd.spec.scaleFactor = pmPars.scalefactor; %1e-4;
% pmpd.spec.sampleRefinementCount = pmPars.chainSize;
% %pmpd.spec.adaptiveUpdatePeriod = 8*nDims;
% %pmpd.spec.outputFileName = fullfile(pwd,'out','pdramRun');
% %pmpd.spec.overwriteRequested = true;
% %pmpd.spec.proposalStartCovMat = covMat;
% %pmpd.spec.greedyAdaptationCount = pmPars.greedyAdaptationCount;
% pmpd.spec.variableNameList = fitNames;
% 
% pmpd.mpiEnabled = pmPars.mpi;
% pmpd.reportEnabled = false;
% pmpd.spec.parallelizationModel = 'multiChain';
% pmpd.spec.chainSize = pmPars.chainSize; %10000;

name = pmPars.name;
sampler.spec.outputSplashMode = "quiet"; % pmpd.reportEnabled = false;
sampler.spec.outputFileName = sprintf("./paramonte_out/%s",name); %pmpd.spec.outputFileName = sprintf("./paramonte_out/%s",name);%,datestr(now,30));
sampler.spec.domainCubeLimitLower = scaledMins; % pmpd.spec.domainLowerLimitVec = scaledMins;%problemStruct.fitLimits(:,1);
sampler.spec.domainCubeLimitUpper = scaledMaxs; % pmpd.spec.domainUpperLimitVec = scaledMaxs;%problemStruct.fitLimits(:,2);
sampler.spec.outputStatus = "retry"; % pmpd.spec.overwriteRequested = true;
sampler.spec.proposalScale = pmPars.scalefactor; %pmpd.spec.scaleFactor = pmPars.scalefactor; %1e-4;
sampler.spec.outputSampleRefinementCount = pmPars.chainSize; %pmpd.spec.sampleRefinementCount = pmPars.chainSize;
sampler.spec.domainAxisName = fitNames; %pmpd.spec.variableNameList = fitNames;

sampler.spec.outputSplashMode = "silent"; % pmpd.reportEnabled = false;
sampler.spec.parallelism = "multiChain"; %pmpd.spec.parallelizationModel = 'multiChain';
sampler.spec.outputChainSize = pmPars.chainSize; % pmpd.spec.chainSize = pmPars.chainSize; %10000;
sampler.spec.targetAcceptanceRate = 0.2;


% pmpd.runSampler ( logFunc.NDIM  ... number of dimensions of the objective function
%                 , @logFunc.get  ... the objective function
%                 );

sampler.run(@logFunc.getLogFunc, logFunc.NDIM);
%sampler.readChainMarkov() % Return a list of the unrolled output chain file(s) contents as Markov Chains

[project,results] = processParamonteRuns(project,inputControls,sampler,pmPars.chainTrim);    
        

% pmpd.readChain();
% 
% chainTable = pmpd.chainList{1}.df;
% 
% % Get out the chain, and unscale it.....
% scaledChain = chainTable{2:end,8:end};
% 
% limits = problemStruct.fitLimits;
% rows = size(scaledChain,1);
% 
% for i = 1:rows
%     thesePars = scaledChain(i,:)';
%     unscaledPars = (thesePars.*(limits(:,2)-limits(:,1)))+limits(:,1);
%     unscaledChain(i,:) = unscaledPars';
% end
% 
% numberOfContrasts = problemStruct.numberOfContrasts;
% data = cell(1,numberOfContrasts);
% for i = 1:numberOfContrasts
%     thisData = problemStruct.data{i};
%     if ~isempty(thisData)
%         data{i} = thisData(:,:);
%     end
% end
% 
% output.results.mean = mean(unscaledChain);
% output.chain = unscaledChain;
% output.s2chain = [];
% output.sschain = [];
% output.bestParams = mean(unscaledChain);
% output.data = data;
% 
% [problemStruct,result,bayesResults] = processBayes(output,problemStruct,controls);

% pmpdOut = pmpd;

clear logFunc pm 

end




