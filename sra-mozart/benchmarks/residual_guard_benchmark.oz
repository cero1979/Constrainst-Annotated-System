functor
import
   SRA at '../oz/SRA.ozf'
   System
   Application
define
   fun {Length Xs}
      case Xs of nil then 0
      [] _|Rest then 1+{Length Rest}
      end
   end

   fun {Append Xs Ys}
      case Xs of nil then Ys
      [] X|Rest then X|{Append Rest Ys}
      end
   end

   fun {ActiveRules N}
      fun {Loop I Acc}
         if I > N then Acc
         else
            {Loop I+1
             {SRA.rule node(I) h [{SRA.body node(I-1) l}]}|Acc}
         end
      end
   in
      {Loop 1 nil}
   end

   fun {InactiveRules N}
      fun {Loop I Acc}
         if I > N then Acc
         else
            {Loop I+1
             {SRA.rule dormant(I) h [{SRA.body missing(I) l}]}|Acc}
         end
      end
   in
      {Loop 1 nil}
   end

   fun {SameInterpretation B Program Left Right}
      fun {Loop Atoms}
         case Atoms of nil then true
         [] A|Rest then
            {SRA.lookup B Left A} == {SRA.lookup B Right A}
            andthen {Loop Rest}
         end
      end
   in
      {Loop {SRA.atomsOfProgram Program}}
   end

   Chain = {SRA.makeChain [bot l m h top] bot top}

   proc {RunSchedulerCase N}
      Program =
         {SRA.rule node(0) h nil}
         |{Append {ActiveRules N} {InactiveRules 4*N}}
      RoundResult = {SRA.saturate Chain Program}
      ResidualResult = {SRA.saturateResidual Chain Program}
      Rules = {Length Program}
      FullRuleEvaluations = Rules*(RoundResult.rounds+1)
      Same =
         {SameInterpretation Chain Program
          RoundResult.store ResidualResult.store}
   in
      {System.show
       exportResidualScheduler(
          active:N
          inactive:4*N
          rules:Rules
          fullRounds:RoundResult.rounds
          fullRuleEvaluations:FullRuleEvaluations
          residualRuleActivations:ResidualResult.ruleActivations
          residualUpdates:ResidualResult.residualUpdates
          supportUpdates:ResidualResult.supportUpdates
          sameStore:Same)}
   end

   SourceB = {SRA.makeSourceBilattice [s1 s2 s3]}
   S1 = ann(pos:[s1] neg:nil)
   S2 = ann(pos:[s2] neg:nil)
   S3 = ann(pos:[s3] neg:nil)
   Demand = ann(pos:[s1 s2 s3] neg:nil)
   SourceProgram =
      [{SRA.rule claim S1 nil}
       {SRA.rule claim S2 nil}
       {SRA.rule claim S3 nil}
       {SRA.rule approved Demand [{SRA.body claim Demand}]}]
   SourceRound = {SRA.saturate SourceB SourceProgram}
   SourceResidual = {SRA.saturateResidual SourceB SourceProgram}
   Missing0 = {SRA.ominus SourceB Demand SourceB.bottom}
   Missing1 = {SRA.ominus SourceB Demand S1}
   Missing2 = {SRA.ominus SourceB Demand {SourceB.join S1 S2}}
   Missing3 = {SRA.ominus SourceB Demand
               {SourceB.join {SourceB.join S1 S2} S3}}
in
   {System.show
    exportResidualObligation(
       initial:Missing0
       afterS1:Missing1
       afterS2:Missing2
       afterS3:Missing3
       partialUpdates:SourceResidual.partialUpdates
       residualUpdates:SourceResidual.residualUpdates
       sameStore:{SameInterpretation SourceB SourceProgram
                  SourceRound.store SourceResidual.store}
       approved:{SRA.lookup SourceB SourceResidual.store approved})}

   {RunSchedulerCase 20}
   {RunSchedulerCase 40}
   {RunSchedulerCase 80}
   {RunSchedulerCase 160}
   {Application.exit 0}
end
