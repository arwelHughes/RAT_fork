clear all;
close all;

% Set the path to the ParaMonte package:
cd(fileparts(mfilename('fullpath'))); % Change working directory to source code directory.
addpath('../../../../'); % Add the ParaMonte library root directory to the search path.

% temporary variables for illustration:
    pmPars.delayedRejectionCount = [];
    pmPars.name = "arwelHughes";
    pmPars.scalefactor = 0.1;
    pmPars.chainSize = 30000;
    pmPars.covMat = [];
    pmPars.mpi = false; % no need for this. MPI-parallelism is now automatically detected.
    testPars = [0, 0];
    fitNames = [];
    covMat = [];
    ndim = 2;
    getLogFunc = @(x) -sum(x.^2);

%%%%
%%%% Setup the sampler.
%%%%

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

% full specs documentation: https://www.cdslab.org/paramonte/generic/2/usage/sampling/paradram/specifications/

name = pmPars.name;
sampler.spec.outputSplashMode = "quiet"; % pmpd.reportEnabled = false;
sampler.spec.outputFileName = sprintf("./paramonte_out/%s",name); %pmpd.spec.outputFileName = sprintf("./paramonte_out/%s",name);%,datestr(now,30));
sampler.spec.domainCubeLimitLower = scaledMins; % pmpd.spec.domainLowerLimitVec = scaledMins;%problemStruct.fitLimits(:,1);
sampler.spec.domainCubeLimitUpper = scaledMaxs; % pmpd.spec.domainUpperLimitVec = scaledMaxs;%problemStruct.fitLimits(:,2);
sampler.spec.outputStatus = "retry"; % pmpd.spec.overwriteRequested = true;
sampler.spec.proposalScale = pmPars.scalefactor; %pmpd.spec.scaleFactor = pmPars.scalefactor; %1e-4;
sampler.spec.outputSampleRefinementCount = pmPars.chainSize; %pmpd.spec.sampleRefinementCount = pmPars.chainSize;
sampler.spec.domainAxisName = fitNames; %pmpd.spec.variableNameList = fitNames;

%%%%  Set ``mpiname`` to your choice of MPI library
%%%%  ("intel", "openmpi", "mpich", ...) for MPI-parallel applications below.
%%%%  This setting is optional for most MPI-parallel simulations because the
%%%%  ParaMonte library will automatically infer the MPI library usage and type.
%%%%  If the sampler has trouble finding the right MPI-library, help the sampler
%%%%  find the invoke right MPI library build of the ParaMonte library by
%%%%  explicitly specifying its name blow.

%pmpd.mpiEnabled = pmPars.mpi;
% No need to explicitly request mpi-parallelism anoymore.
% mpiexec call from the command line is automatically detected.
% run the branch only if you need a specific MPI library to
% choose among possible installations on the system.
% The default will be picked if none is specified.
if pmPars.mpi
    mpichoices = pm.lib.mpi.choices; % "impi" standing for intel mpi, "mpich" standing for MPICH MPI, "openmpi" standing for OpenMPI.
    sampler.mpiname = mpichoices(1);
end

sampler.spec.outputSplashMode = "silent"; % pmpd.reportEnabled = false;
sampler.spec.parallelism = "multiChain"; %pmpd.spec.parallelizationModel = 'multiChain';
sampler.spec.outputChainSize = pmPars.chainSize; % pmpd.spec.chainSize = pmPars.chainSize; %10000;

%%%%
%%%% Run the sampler.
%%%%

% pmpd.runSampler ( logFunc.NDIM  ... number of dimensions of the objective function
%                 , @logFunc.get  ... the objective function
%                 );

%return
sampler.run(getLogFunc, ndim);

%%%%
%%%% Ensure postprocessing is done by only one parallel process if distributed (MPI) parallelism is enabled.
%%%%

if  pm.lib.mpi.runtime.rankp1() == 1

    %%%%
    %%%% Postprocess the output chain file.
    %%%%

    chain = sampler.readChain();
    chain = chain{1};

    %%%%
    %%%% Make plots of proposal adaptation.
    %%%%

    p = pm.vis.PlotScatter(chain.df, "coly", "proposalAdaptation");
    p.make("axes", {"yscale", "log"});
    p.savefig("Paradram.himmelblau.proposalAdaptation.png", "-m3");

    chain.vis.proposalAdaptation.line.make()
    chain.vis.proposalAdaptation.line.savefig("Paradram.himmelblau.proposalAdaptation.line.png", "-m3");

    chain.vis.proposalAdaptation.scatter.make()
    chain.vis.proposalAdaptation.scatter.savefig("Paradram.himmelblau.proposalAdaptation.scatter.png", "-m3");

    %%%%
    %%%% Make triplet (corner) plots from the chain file.
    %%%%

    chain.vis.triplex.lshc2.make();
    chain.vis.triplex.lshc2.savefig("Paradram.himmelblau.triplex.lshc2.png", "-m3");

    chain.vis.triplex.lshc3.make();
    chain.vis.triplex.lshc3.savefig("Paradram.himmelblau.triplex.lshc3.png", "-m3");

    chain.vis.triplex.lshcf.make();
    chain.vis.triplex.lshcf.savefig("Paradram.himmelblau.triplex.lshcf.png", "-m3");

    %%%%
    %%%% The number `chain.slfc` corresponds to the data column with header "sampleLogFunc"`.
    %%%%

    p = pm.vis.PlotLineScatter(chain.df, "colx", chain.slfc + 1, "coly", chain.slfc + 2);
    p.make("colc", "sampleLogFunc");
    p.savefig("Paradram.himmelblau.domain.2d.png", "-m3");

    p = pm.vis.PlotScatter3(chain.df, "colx", chain.slfc + 1, "coly", chain.slfc + 2, "colz", chain.slfc, "colc", chain.slfc);
    p.make();
    p.savefig("Paradram.himmelblau.domain.3d.png", "-m3");

    p = pm.vis.TileLine(chain.df, "tileshape", [2, 1]);
    p.make("coly", chain.slfc + [1 : 2], "colc", "sampleLogFunc");
    p.savefig("Paradram.himmelblau.traceplot.png", "-m3");

    %%%%
    %%%% Postprocess the output restart file.
    %%%%

    restart = sampler.readRestart();
    restart = restart{1};

    p = pm.vis.PlotEllipse3(restart.proposalCov, restart.proposalMean, transpose(restart.uniqueStateVisitCount));
    p.make("axes", {"zscale", "log"});
    p.savefig("Paradram.himmelblau.proposalCov.png", "-m3");

    %%%%
    %%%% Postprocess the output report file.
    %%%%

    report = sampler.readReport();
    report = report{1};

    for parcond = ["sameeff", "zeroeff"]
        report.stats.parallelism.speedup.scaling.strong.(parcond).vis.lineScatter.make();
        report.stats.parallelism.speedup.scaling.strong.(parcond).vis.lineScatter.savefig("Paradram.himmelblau.parallelism.speedup.scaling.strong." + parcond + ".png", "-m3");
        %p = pm.vis.PlotLineScatter(report.stats.parallelism.speedup.scaling.strong.(parcond).df, "colx", "1", "coly", "2", "colc", "2");
        %p.make("axes", {"xscale", "log"}, "plot", {"linewidth", 2}, "scatter", {"size", 7});
        %p.savefig("Paradram.himmelblau.parallelism.speedup.scaling.strong." + parcond + ".png", "-m3");
    end

end