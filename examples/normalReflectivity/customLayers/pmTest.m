
% Test of new Paramonte sampler....

pmp = pmPars();

pmp.delayedRejectionCount = [];
pmp.name = "arwelHughes";
pmp.scalefactor = 0.1;
pmp.chainSize = 30000;
pmp.covMat = [];
pmp.mpi = false; % no need for this. MPI-parallelism is now automatically detected.


controls = controlsClass();
[problem,results,sampler] = runParamonte_test(problem,controls,pmp);