functor
import
   SRA at '../oz/SRA.ozf'
   RT at '../oz/SRALifted.ozf'
   System
   Application
define
   fun {Append Xs Ys}
      case Xs of nil then Ys
      [] X|Xr then X|{Append Xr Ys}
      end
   end

   fun {Reverse Xs}
      fun {Loop Ys Acc}
         case Ys of nil then Acc
         [] Y|Yr then {Loop Yr Y|Acc}
         end
      end
   in
      {Loop Xs nil}
   end

   fun {Length Xs}
      case Xs of nil then 0
      [] _|Rest then 1+{Length Rest}
      end
   end

   fun {NonBottom B Ann}
      Ann \= B.bottom
   end

   fun {IncCount Ann Counts}
      case Counts of nil then [count(ann:Ann n:1)]
      [] C|Rest then
         if C.ann == Ann then
            count(ann:Ann n:C.n+1)|Rest
         else
            C|{IncCount Ann Rest}
         end
      end
   end

   fun {InitCounts Anns}
      case Anns of nil then nil
      [] A|Rest then count(ann:A n:0)|{InitCounts Rest}
      end
   end

   fun {CountFor Ann Counts}
      case Counts of nil then 0
      [] count(ann:A n:N)|Rest then
         if A == Ann then N else {CountFor Ann Rest} end
      [] _|Rest then
         {CountFor Ann Rest}
      end
   end

   proc {ShowScaleRows Rows}
      case Rows of nil then skip
      [] Row|Rest then
         {System.show
          exportScale(k:Row.k
                      rules:Row.rules
                      storeFacts:Row.storeFacts
                      rounds:Row.rounds
                      conflicts:Row.conflicts
                      falseAnn:Row.falseAnn
                      l:{CountFor l Row.gradeCounts}
                      m:{CountFor m Row.gradeCounts}
                      h:{CountFor h Row.gradeCounts}
                      top:{CountFor top Row.gradeCounts})}
         {ShowScaleRows Rest}
      end
   end

   proc {ShowPortfolioScaleRows Rows}
      case Rows of nil then skip
      [] Row|Rest then
         {System.show
          exportPortfolioScale(blocks:Row.blocks
                               applicants:Row.applicants
                               rounds:Row.rounds
                               storeFacts:Row.storeFacts
                               falseAnn:Row.falseAnn
                               localConflicts:Row.localConflicts
                               approveCount:Row.approveCount
                               reviewCount:Row.reviewCount
                               denyCount:Row.denyCount)}
         {ShowPortfolioScaleRows Rest}
      end
   end

   proc {ShowPortfolioRows Rows}
      case Rows of nil then skip
      [] Row|Rest then
         {System.show
          exportPortfolioRow(applicant:Row.applicant
                             conflict:Row.conflict
                             conflictAnn:Row.conflictAnn
                             approve:Row.approve
                             review:Row.review
                             deny:Row.deny)}
         {ShowPortfolioRows Rest}
      end
   end

   proc {ShowIndexRows Rows}
      case Rows of nil then skip
      [] Row|Rest then
         {System.show
          exportIndexing(noise:Row.noise
                         chain:Row.chain
                         facts:Row.facts
                         naiveRounds:Row.naiveRounds
                         indexedRounds:Row.indexedRounds
                         naiveLoad:Row.naiveLoad
                         indexedLoad:Row.indexedLoad
                         sameStore:Row.sameStore)}
         {ShowIndexRows Rest}
      end
   end

   proc {ShowAdversarialRows Rows}
      case Rows of nil then skip
      [] Row|Rest then
         {System.show
          exportAdversarialIndexing(noise:Row.noise
                                    valid:Row.valid
                                    facts:Row.facts
                                    naiveLoad:Row.naiveLoad
                                    indexedLoad:Row.indexedLoad
                                    sameStore:Row.sameStore)}
         {ShowAdversarialRows Rest}
      end
   end

   proc {ShowRationalStressRows Rows}
      case Rows of nil then skip
      [] Row|Rest then
         if Row.name == simpleCycle then
            {System.show
             exportRationalStress(name:Row.name
                                  rounds:Row.rounds
                                  storeFacts:Row.storeFacts
                                  primaryAnn:Row.streamAnn
                                  secondaryAnn:Row.loopAnn
                                  falseAnn:bot)}
         elseif Row.name == mutualCycle then
            {System.show
             exportRationalStress(name:Row.name
                                  rounds:Row.rounds
                                  storeFacts:Row.storeFacts
                                  primaryAnn:Row.mutualAnn
                                  secondaryAnn:Row.projectionAnn
                                  falseAnn:bot)}
         else
            {System.show
             exportRationalStress(name:Row.name
                                  rounds:Row.rounds
                                  storeFacts:Row.storeFacts
                                  primaryAnn:Row.posAnn
                                  secondaryAnn:Row.negAnn
                                  falseAnn:Row.falseAnn)}
         end
         {ShowRationalStressRows Rest}
      end
   end

   proc {ShowIrisRows Rows}
      case Rows of nil then skip
      [] Row|Rest then
         {System.show
          exportIrisRow(id:Row.id
                        species:Row.species
                        baseline:Row.baseline
                        outcome:Row.outcome
                        posAnn:Row.posAnn
                        negAnn:Row.negAnn
                        conflictAnn:Row.conflictAnn
                        approveAnn:Row.approveAnn
                        reviewAnn:Row.reviewAnn
                        rejectAnn:Row.rejectAnn)}
         {ShowIrisRows Rest}
      end
   end

   proc {ShowIrisBaselineSpecies Rows}
      case Rows of nil then skip
      [] Row|Rest then
         {System.show
          exportIrisBaselineSpecies(species:Row.species
                                    outcome:Row.outcome
                                    n:Row.n)}
         {ShowIrisBaselineSpecies Rest}
      end
   end

   proc {ShowIrisSraSpecies Rows}
      case Rows of nil then skip
      [] Row|Rest then
         {System.show
          exportIrisSraSpecies(species:Row.species
                               outcome:Row.outcome
                               n:Row.n)}
         {ShowIrisSraSpecies Rest}
      end
   end

   fun {AnalyzeConflicts B Store FalseAtom CountAnns}
      fun {Scan Facts N Counts}
         case Facts of nil then
            summary(booleanConflicts:N
                    falseAnn:{SRA.lookup B Store FalseAtom}
                    gradeCounts:Counts)
         [] F|Rest then
            case F.atom of neg(_) then {Scan Rest N Counts}
            else
               if F.atom == FalseAtom orelse {Not {NonBottom B F.ann}} then
                  {Scan Rest N Counts}
               else
                  NegAnn = {SRA.lookup B Store {SRA.neg F.atom}}
               in
                  if {NonBottom B NegAnn} then
                     Grade = {B.meet F.ann NegAnn}
                  in
                     if {NonBottom B Grade} then
                        {Scan Rest N+1 {IncCount Grade Counts}}
                     else
                        {Scan Rest N Counts}
                     end
                  else
                     {Scan Rest N Counts}
                  end
               end
            end
         end
      end
   in
      {Scan Store 0 {InitCounts CountAnns}}
   end

   fun {Conflicts Start Count PosAnn NegAnn Tag}
      fun {Loop I Left Acc}
         if Left == 0 then Acc
         else
            A = item(Tag I)
         in
            {Loop I+1 Left-1
             {SRA.rule {SRA.neg A} NegAnn nil}|{SRA.rule A PosAnn nil}|Acc}
         end
      end
   in
      {Loop Start Count nil}
   end

   fun {PosOnly Start Count Ann}
      fun {Loop I Left Acc}
         if Left == 0 then Acc
         else
            A = item(posOnly I)
         in
            {Loop I+1 Left-1 {SRA.rule A Ann nil}|Acc}
         end
      end
   in
      {Loop Start Count nil}
   end

   fun {NegOnly Start Count Ann}
      fun {Loop I Left Acc}
         if Left == 0 then Acc
         else
            A = item(negOnly I)
         in
            {Loop I+1 Left-1 {SRA.rule {SRA.neg A} Ann nil}|Acc}
         end
      end
   in
      {Loop Start Count nil}
   end

   fun {ScaleProgram K}
      {Append
       {Append
        {Append
         {Append
          {Append {PosOnly 1 K h}
           {NegOnly 1 K h}}
          {Conflicts 1 K l h low}}
         {Conflicts 1 K m h medium}}
        {Conflicts 1 K h h high}}
       {Conflicts 1 K top top critical}}
   end

   fun {ParentFacts I N}
      if I >= N then nil
      else
         {RT.rule parent(I I+1) h nil}|{ParentFacts I+1 N}
      end
   end

   fun {NoiseFacts I N}
      if I > N then nil
      else
         {RT.rule noise(I) h nil}|{NoiseFacts I+1 N}
      end
   end

   fun {LiftedProgram ChainSize NoiseSize X Y Z}
      Rules =
         [{RT.rule ancestor(X Y) m [{RT.body parent(X Y) l}]}
          {RT.rule ancestor(X Z) m [{RT.body parent(X Y) l}
                                    {RT.body ancestor(Y Z) l}]}]
   in
      {Append {Append {ParentFacts 1 ChainSize} {NoiseFacts 1 NoiseSize}} Rules}
   end

   fun {RunIndexRows NoiseSizes}
      X = {RT.var x}
      Y = {RT.var y}
      Z = {RT.var z}
      ChainSize = 10
      fun {Loop Ns Acc}
         case Ns of nil then {Reverse Acc}
         [] N|Rest then
            Program = {LiftedProgram ChainSize N X Y Z}
            Naive = {RT.saturate B Program}
            Indexed = {RT.saturateIndexed B Program}
            NaiveLoad = {RT.candidateLoad Program Naive.store false}
            IndexedLoad = {RT.candidateLoad Program Indexed.store true}
            Row = indexing(noise:N
                           chain:ChainSize
                           facts:{Length Naive.store}
                           naiveRounds:Naive.rounds
                           indexedRounds:Indexed.rounds
                           sameStore:{RT.storeEqual Naive.store Indexed.store}
                           naiveLoad:NaiveLoad
                           indexedLoad:IndexedLoad)
         in
            {Loop Rest Row|Acc}
         end
      end
   in
      {Loop NoiseSizes nil}
   end

   fun {RunResidualSummary Demands Supports}
      fun {ScanSupports Demand Ss Total Eliminated Counts}
         case Ss of nil then summary(total:Total eliminated:Eliminated counts:Counts)
         [] S|Rest then
            R = {SRA.ominus B Demand S}
            Counts1 = {IncCount R Counts}
            Eliminated1 = if R == B.bottom then Eliminated+1 else Eliminated end
         in
            {ScanSupports Demand Rest Total+1 Eliminated1 Counts1}
         end
      end

      fun {ScanDemands Ds Total Eliminated Counts}
         case Ds of nil then
            residual(total:Total eliminated:Eliminated residualCounts:Counts)
         [] D|Rest then
            S = {ScanSupports D Supports 0 0 {InitCounts [bot l m h top]}}

            fun {MergeCounts Left Right}
               case Left of nil then Right
               [] C|Cr then
                  fun {AddN Counts}
                     case Counts of nil then [C]
                     [] R|Rr then
                        if R.ann == C.ann then
                           count(ann:R.ann n:R.n+C.n)|Rr
                        else
                           R|{AddN Rr}
                        end
                     end
                  end
               in
                  {MergeCounts Cr {AddN Right}}
               end
            end
         in
            {ScanDemands Rest Total+S.total Eliminated+S.eliminated {MergeCounts S.counts Counts}}
         end
      end
   in
      {ScanDemands Demands 0 0 {InitCounts [bot l m h top]}}
   end

   fun {RunSourceResidualSummary}
      SourceB = {SRA.makeSourceBilattice [s1 s2 s3]}

      fun {NonBottomValues Vs Acc}
         case Vs of nil then {Reverse Acc}
         [] V|Rest then
            if V == SourceB.bottom then
               {NonBottomValues Rest Acc}
            else
               {NonBottomValues Rest V|Acc}
            end
         end
      end

      fun {ScanSupports Demand Ss Total Eliminated Unchanged Partial}
         case Ss of nil then
            summary(total:Total
                    eliminated:Eliminated
                    unchanged:Unchanged
                    partial:Partial)
         [] S|Rest then
            R = {SRA.ominus SourceB Demand S}
            Eliminated1 = if R == SourceB.bottom then Eliminated+1 else Eliminated end
            Unchanged1 = if R == Demand then Unchanged+1 else Unchanged end
            Partial1 =
               if R \= SourceB.bottom andthen R \= Demand then
                  Partial+1
               else
                  Partial
               end
         in
            {ScanSupports Demand Rest Total+1 Eliminated1 Unchanged1 Partial1}
         end
      end

      fun {ScanDemands Ds Total Eliminated Unchanged Partial}
         case Ds of nil then
            Demand = ann(pos:[s1 s2] neg:[s3])
            Support = ann(pos:[s1] neg:nil)
            Residual = {SRA.ominus SourceB Demand Support}
         in
            sourceResidual(total:Total
                           eliminated:Eliminated
                           unchanged:Unchanged
                           partial:Partial
                           sample:sample(demand:Demand
                                         support:Support
                                         residual:Residual))
         [] D|Rest then
            S = {ScanSupports D SourceB.values 0 0 0 0}
         in
            {ScanDemands Rest
             Total+S.total
             Eliminated+S.eliminated
             Unchanged+S.unchanged
             Partial+S.partial}
         end
      end
   in
      {ScanDemands {NonBottomValues SourceB.values nil} 0 0 0 0}
   end

   fun {BilatticeTruthCase}
      SourceB = {SRA.makeSourceBilattice [s1 s2]}
      EmptyStore = nil
      PositiveProgram =
         [{SRA.rule claim ann(pos:[s1] neg:nil) nil}]
      NegativeProgram =
         [{SRA.rule {SRA.neg claim} ann(pos:[s2] neg:nil) nil}]
      MixedProgram =
         [{SRA.rule claim ann(pos:[s1] neg:nil) nil}
          {SRA.rule {SRA.neg claim} ann(pos:[s2] neg:nil) nil}]
      UnknownStatus = {SRA.truthStatus SourceB EmptyStore claim}
      Positive = {SRA.saturate SourceB PositiveProgram}
      Negative = {SRA.saturate SourceB NegativeProgram}
      Mixed = {SRA.saturate SourceB MixedProgram}
      PositiveStatus = {SRA.truthStatus SourceB Positive.store claim}
      NegativeStatus = {SRA.truthStatus SourceB Negative.store claim}
      MixedStatus = {SRA.truthStatus SourceB Mixed.store claim}
   in
      truthCase(unknownStatus:UnknownStatus
                positiveStatus:PositiveStatus
                negativeStatus:NegativeStatus
                mixedStatus:MixedStatus
                falseBelowMixed:{SourceB.truthLe SourceB.truthBottom MixedStatus}
                mixedBelowTrue:{SourceB.truthLe MixedStatus SourceB.truthTop}
                negativeBelowUnknown:{SourceB.truthLe NegativeStatus UnknownStatus}
                mixedBelowPositive:{SourceB.truthLe MixedStatus PositiveStatus}
                knowledgeConflict:conflict(pos:{SRA.lookup SourceB Mixed.store claim}
                                           neg:{SRA.lookup SourceB Mixed.store {SRA.neg claim}}))
   end

   fun {EdgeFacts I N}
      if I > N then nil
      else
         {RT.rule edge(valid I) h nil}|{EdgeFacts I+1 N}
      end
   end

   fun {EdgeNoiseFacts I N}
      if I > N then nil
      else
         {RT.rule edge(noise I) h nil}|{EdgeNoiseFacts I+1 N}
      end
   end

   fun {RunAdversarialIndexRows NoiseSizes}
      V = {RT.var v}
      ValidFacts = 50
      Rule = {RT.rule reachable(V) m [{RT.body edge(valid V) l}]}

      fun {Loop Ns Acc}
         case Ns of nil then {Reverse Acc}
         [] N|Rest then
            Program = {Append {Append {EdgeFacts 1 ValidFacts} {EdgeNoiseFacts 1 N}} [Rule]}
            Naive = {RT.saturate B Program}
            Indexed = {RT.saturateIndexed B Program}
            Row = adversarialIndexing(noise:N
                                      valid:ValidFacts
                                      facts:{Length Naive.store}
                                      naiveLoad:{RT.candidateLoad Program Naive.store false}
                                      indexedLoad:{RT.candidateLoad Program Indexed.store true}
                                      sameStore:{RT.storeEqual Naive.store Indexed.store})
         in
            {Loop Rest Row|Acc}
         end
      end
   in
      {Loop NoiseSizes nil}
   end

   fun {CaseStudy}
      Program =
         [{SRA.rule eligible(alice) h nil}
          {SRA.rule {SRA.neg eligible(alice)} m nil}
          {SRA.rule verified(alice) l nil}
          {SRA.rule eligible(bob) h nil}
          {SRA.rule verified(bob) h nil}
          {SRA.rule approve(bob) h [{SRA.body eligible(bob) h}
                                    {SRA.body verified(bob) h}]}
          {SRA.rule approve(alice) h [{SRA.body eligible(alice) h}
                                      {SRA.body verified(alice) h}]}
          {SRA.rule deny(alice) m [{SRA.body {SRA.neg eligible(alice)} l}]}
          {SRA.rule review(alice) m [{SRA.body eligible(alice) l}
                                     {SRA.body {SRA.neg eligible(alice)} l}]}]
      ProgramIC = {SRA.addIntegrityRules B Program FalseAtom}
      Result = {SRA.saturate B ProgramIC}
      Store = Result.store
   in
      caseStudy(rounds:Result.rounds
                storeFacts:{Length Store}
                falseAnn:{SRA.lookup B Store FalseAtom}
                approveBob:{SRA.lookup B Store approve(bob)}
                approveAlice:{SRA.lookup B Store approve(alice)}
                denyAlice:{SRA.lookup B Store deny(alice)}
                reviewAlice:{SRA.lookup B Store review(alice)})
   end

   fun {DecisionRules Person}
      [{SRA.rule approve(Person) h [{SRA.body eligible(Person) h}
                                    {SRA.body verified(Person) h}]}
       {SRA.rule deny(Person) m [{SRA.body {SRA.neg eligible(Person)} l}]}
       {SRA.rule review(Person) m [{SRA.body eligible(Person) l}
                                   {SRA.body {SRA.neg eligible(Person)} l}]}
       {SRA.rule review(Person) l [{SRA.body verified(Person) l}
                                   {SRA.body {SRA.neg verified(Person)} l}]}]
   end

   fun {AllDecisionRules People}
      case People of nil then nil
      [] P|Rest then
         {Append {DecisionRules P} {AllDecisionRules Rest}}
      end
   end

   fun {LocalConflict Store Person}
      EligiblePos = {SRA.lookup B Store eligible(Person)}
      EligibleNeg = {SRA.lookup B Store {SRA.neg eligible(Person)}}
      VerifiedPos = {SRA.lookup B Store verified(Person)}
      VerifiedNeg = {SRA.lookup B Store {SRA.neg verified(Person)}}
   in
      ({NonBottom B EligiblePos} andthen {NonBottom B EligibleNeg})
      orelse
      ({NonBottom B VerifiedPos} andthen {NonBottom B VerifiedNeg})
   end

   fun {CountConflicted People Store}
      case People of nil then 0
      [] P|Rest then
         (if {LocalConflict Store P} then 1 else 0 end)
         + {CountConflicted Rest Store}
      end
   end

   fun {CountDecision People Store MakeAtom}
      case People of nil then 0
      [] P|Rest then
         (if {NonBottom B {SRA.lookup B Store {MakeAtom P}}} then 1 else 0 end)
         + {CountDecision Rest Store MakeAtom}
      end
   end

   fun {LocalConflictAnn Store Person}
      EligibleConflict = {SRA.lookup B Store conflict(eligible(Person))}
      VerifiedConflict = {SRA.lookup B Store conflict(verified(Person))}
   in
      {B.join EligibleConflict VerifiedConflict}
   end

   fun {HasLocalizedConflict Store Person}
      {NonBottom B {LocalConflictAnn Store Person}}
   end

   fun {PortfolioRows People Store}
      case People of nil then nil
      [] P|Rest then
         portfolio(applicant:P
                   conflict:{HasLocalizedConflict Store P}
                   conflictAnn:{LocalConflictAnn Store P}
                   approve:{SRA.lookup B Store approve(P)}
                   review:{SRA.lookup B Store review(P)}
                   deny:{SRA.lookup B Store deny(P)})
         | {PortfolioRows Rest Store}
      end
   end

   fun {CountLocalizedConflicts People Store}
      case People of nil then 0
      [] P|Rest then
         (if {HasLocalizedConflict Store P} then 1 else 0 end)
         + {CountLocalizedConflicts Rest Store}
      end
   end

   fun {PortfolioPeople Block}
      [person(alice Block)
       person(bob Block)
       person(carol Block)
       person(diego Block)
       person(eva Block)
       person(frank Block)
       person(grace Block)
       person(hugo Block)]
   end

   fun {PortfolioFacts Block}
      Alice = person(alice Block)
      Bob = person(bob Block)
      Carol = person(carol Block)
      Diego = person(diego Block)
      Eva = person(eva Block)
      Frank = person(frank Block)
      Grace = person(grace Block)
      Hugo = person(hugo Block)
   in
      [{SRA.rule eligible(Alice) h nil}
       {SRA.rule {SRA.neg eligible(Alice)} m nil}
       {SRA.rule verified(Alice) l nil}
       {SRA.rule eligible(Bob) h nil}
       {SRA.rule verified(Bob) h nil}
       {SRA.rule eligible(Carol) m nil}
       {SRA.rule {SRA.neg eligible(Carol)} h nil}
       {SRA.rule verified(Carol) h nil}
       {SRA.rule eligible(Diego) h nil}
       {SRA.rule verified(Diego) m nil}
       {SRA.rule eligible(Eva) l nil}
       {SRA.rule verified(Eva) h nil}
       {SRA.rule {SRA.neg verified(Eva)} l nil}
       {SRA.rule {SRA.neg eligible(Frank)} h nil}
       {SRA.rule verified(Frank) h nil}
       {SRA.rule eligible(Grace) h nil}
       {SRA.rule verified(Grace) h nil}
       {SRA.rule eligible(Hugo) m nil}
       {SRA.rule verified(Hugo) m nil}]
   end

   fun {PortfolioPeopleUpTo BlockCount}
      if BlockCount =< 0 then nil
      else
         {Append {PortfolioPeople BlockCount} {PortfolioPeopleUpTo BlockCount-1}}
      end
   end

   fun {PortfolioProgram BlockCount}
      if BlockCount =< 0 then nil
      else
         People = {PortfolioPeople BlockCount}
      in
         {Append {PortfolioFacts BlockCount}
          {Append {AllDecisionRules People} {PortfolioProgram BlockCount-1}}}
      end
   end

   fun {PortfolioCase}
      People = {PortfolioPeopleUpTo 1}
      Program = {PortfolioProgram 1}
      ProgramIC = {SRA.addIntegrityRules B Program FalseAtom}
      ProgramLIC = {SRA.addLocalizedIntegrityRules B Program FalseAtom}
      Result = {SRA.saturate B ProgramIC}
      LocalResult = {SRA.saturate B ProgramLIC}
      Store = LocalResult.store
   in
      portfolioCase(rounds:LocalResult.rounds
                    storeFacts:{Length Store}
                    falseAnn:{SRA.lookup B Store FalseAtom}
                    directFalseAnn:{SRA.lookup B Result.store FalseAtom}
                    sameFalse:{SRA.lookup B Store FalseAtom} == {SRA.lookup B Result.store FalseAtom}
                    localizedConflicts:{CountLocalizedConflicts People Store}
                    booleanConflicts:{CountConflicted People Result.store}
                    approveCount:{CountDecision People Store fun {$ P} approve(P) end}
                    reviewCount:{CountDecision People Store fun {$ P} review(P) end}
                    denyCount:{CountDecision People Store fun {$ P} deny(P) end}
                    rows:{PortfolioRows People Store})
   end

   fun {RunPortfolioScaleRows BlockCounts}
      fun {Loop Ks Acc}
         case Ks of nil then {Reverse Acc}
         [] K|Rest then
            People = {PortfolioPeopleUpTo K}
            Program = {PortfolioProgram K}
            LocalProgram = {SRA.addLocalizedIntegrityRules B Program FalseAtom}
            Result = {SRA.saturate B LocalProgram}
            Store = Result.store
            Row = portfolioScale(blocks:K
                                 applicants:{Length People}
                                 rounds:Result.rounds
                                 storeFacts:{Length Store}
                                 falseAnn:{SRA.lookup B Store FalseAtom}
                                 localConflicts:{CountLocalizedConflicts People Store}
                                 approveCount:{CountDecision People Store fun {$ P} approve(P) end}
                                 reviewCount:{CountDecision People Store fun {$ P} review(P) end}
                                 denyCount:{CountDecision People Store fun {$ P} deny(P) end})
         in
            {Loop Rest Row|Acc}
         end
      end
   in
      {Loop BlockCounts nil}
   end

   fun {IrisSliceRows}
      [iris(id:0 species:setosa sl:5.1 sw:3.5 pl:1.4 pw:0.2)
       iris(id:10 species:setosa sl:5.4 sw:3.7 pl:1.5 pw:0.2)
       iris(id:25 species:setosa sl:5.0 sw:3.0 pl:1.6 pw:0.2)
       iris(id:40 species:setosa sl:5.0 sw:3.5 pl:1.3 pw:0.3)
       iris(id:68 species:versicolor sl:6.2 sw:2.2 pl:4.5 pw:1.5)
       iris(id:70 species:versicolor sl:5.9 sw:3.2 pl:4.8 pw:1.8)
       iris(id:77 species:versicolor sl:6.7 sw:3.0 pl:5.0 pw:1.7)
       iris(id:83 species:versicolor sl:6.0 sw:2.7 pl:5.1 pw:1.6)
       iris(id:91 species:versicolor sl:6.1 sw:3.0 pl:4.6 pw:1.4)
       iris(id:100 species:virginica sl:6.3 sw:3.3 pl:6.0 pw:2.5)
       iris(id:109 species:virginica sl:7.2 sw:3.6 pl:6.1 pw:2.5)
       iris(id:114 species:virginica sl:5.8 sw:2.8 pl:5.1 pw:2.4)
       iris(id:118 species:virginica sl:7.7 sw:2.6 pl:6.9 pw:2.3)
       iris(id:119 species:virginica sl:6.0 sw:2.2 pl:5.0 pw:1.5)
       iris(id:127 species:virginica sl:6.1 sw:3.0 pl:4.9 pw:1.8)
       iris(id:141 species:virginica sl:6.9 sw:3.1 pl:5.1 pw:2.3)
       iris(id:149 species:virginica sl:5.9 sw:3.0 pl:5.1 pw:1.8)]
   end

   fun {IrisSpecimen Row}
      iris(Row.id)
   end

   fun {IrisFactIf Cond Atom Ann}
      if Cond then [{SRA.rule Atom Ann nil}] else nil end
   end

   fun {IrisFactsForRow Row}
      S = {IrisSpecimen Row}
   in
      {Append
       {Append
        {Append
         {Append
          {Append {IrisFactIf Row.pw >= 1.8 pwVir(S) h}
           {IrisFactIf Row.pl >= 5.1 plVir(S) m}}
          {IrisFactIf Row.sl >= 6.5 slVir(S) l}}
         {IrisFactIf Row.pw < 1.7 pwNonVir(S) h}}
        {IrisFactIf Row.pl < 5.1 plNonVir(S) m}}
       {IrisFactIf Row.sl < 6.0 slNonVir(S) l}}
   end

   fun {IrisBaseFacts Rows}
      case Rows of nil then nil
      [] Row|Rest then
         {Append {IrisFactsForRow Row} {IrisBaseFacts Rest}}
      end
   end

   fun {IrisRules Rows}
      case Rows of nil then nil
      [] Row|Rest then
         S = {IrisSpecimen Row}
         Rules =
            [{SRA.rule virginica(S) h [{SRA.body pwVir(S) h}]}
             {SRA.rule virginica(S) m [{SRA.body plVir(S) m}]}
             {SRA.rule virginica(S) l [{SRA.body slVir(S) l}]}
             {SRA.rule {SRA.neg virginica(S)} h [{SRA.body pwNonVir(S) h}]}
             {SRA.rule {SRA.neg virginica(S)} m [{SRA.body plNonVir(S) m}]}
             {SRA.rule {SRA.neg virginica(S)} l [{SRA.body slNonVir(S) l}]}
             {SRA.rule approveVirginica(S) h [{SRA.body pwVir(S) h}
                                             {SRA.body plVir(S) m}]}
             {SRA.rule rejectVirginica(S) m [{SRA.body pwNonVir(S) h}
                                            {SRA.body plNonVir(S) m}]}
             {SRA.rule reviewVirginica(S) l [{SRA.body conflict(virginica(S)) l}]}]
      in
         {Append Rules {IrisRules Rest}}
      end
   end

   fun {IrisCrispOutcome Row}
      HasPositive = (Row.pw >= 1.8) orelse (Row.pl >= 5.1) orelse (Row.sl >= 6.5)
      HasNegative = (Row.pw < 1.7) orelse (Row.pl < 5.1) orelse (Row.sl < 6.0)
   in
      if HasPositive andthen HasNegative then conflict
      elseif HasPositive then approve
      elseif HasNegative then reject
      else undecided
      end
   end

   fun {IrisOutcome Row Store}
      S = {IrisSpecimen Row}
      Approve = {NonBottom B {SRA.lookup B Store approveVirginica(S)}}
      Review = {NonBottom B {SRA.lookup B Store reviewVirginica(S)}}
      Reject = {NonBottom B {SRA.lookup B Store rejectVirginica(S)}}
   in
      if Approve andthen Review then approveReview
      elseif Approve then approve
      elseif Review then review
      elseif Reject then reject
      else undecided
      end
   end

   fun {CountIrisOutcome Rows Store Outcome}
      case Rows of nil then 0
      [] Row|Rest then
         (if {IrisOutcome Row Store} == Outcome then 1 else 0 end)
         + {CountIrisOutcome Rest Store Outcome}
      end
   end

   fun {CountIrisBaselineOutcome Rows Outcome}
      case Rows of nil then 0
      [] Row|Rest then
         (if {IrisCrispOutcome Row} == Outcome then 1 else 0 end)
         + {CountIrisBaselineOutcome Rest Outcome}
      end
   end

   fun {CountIrisSpeciesOutcome Rows Store Species Outcome}
      case Rows of nil then 0
      [] Row|Rest then
         (if Row.species == Species andthen {IrisOutcome Row Store} == Outcome then 1 else 0 end)
         + {CountIrisSpeciesOutcome Rest Store Species Outcome}
      end
   end

   fun {CountIrisSpeciesBaseline Rows Species Outcome}
      case Rows of nil then 0
      [] Row|Rest then
         (if Row.species == Species andthen {IrisCrispOutcome Row} == Outcome then 1 else 0 end)
         + {CountIrisSpeciesBaseline Rest Species Outcome}
      end
   end

   fun {IrisSpeciesOutcomeCounts Rows Store}
      Species = [setosa versicolor virginica]
      Outcomes = [approve approveReview review reject undecided]

      fun {LoopSpecies Ss Acc}
         case Ss of nil then {Reverse Acc}
         [] S|RestS then
            fun {LoopOutcomes Os AccO}
               case Os of nil then AccO
               [] O|RestO then
                  Count = {CountIrisSpeciesOutcome Rows Store S O}
               in
                  if Count == 0 then
                     {LoopOutcomes RestO AccO}
                  else
                     {LoopOutcomes RestO speciesOutcome(species:S outcome:O n:Count)|AccO}
                  end
               end
            end
         in
            {LoopSpecies RestS {LoopOutcomes Outcomes Acc}}
         end
      end
   in
      {LoopSpecies Species nil}
   end

   fun {IrisSpeciesBaselineCounts Rows}
      Species = [setosa versicolor virginica]
      Outcomes = [approve conflict reject undecided]

      fun {LoopSpecies Ss Acc}
         case Ss of nil then {Reverse Acc}
         [] S|RestS then
            fun {LoopOutcomes Os AccO}
               case Os of nil then AccO
               [] O|RestO then
                  Count = {CountIrisSpeciesBaseline Rows S O}
               in
                  if Count == 0 then
                     {LoopOutcomes RestO AccO}
                  else
                     {LoopOutcomes RestO baselineSpecies(species:S outcome:O n:Count)|AccO}
                  end
               end
            end
         in
            {LoopSpecies RestS {LoopOutcomes Outcomes Acc}}
         end
      end
   in
      {LoopSpecies Species nil}
   end

   fun {IrisRowResults Rows Store}
      case Rows of nil then nil
      [] Row|Rest then
         S = {IrisSpecimen Row}
      in
         irisRow(id:Row.id
                species:Row.species
                baseline:{IrisCrispOutcome Row}
                outcome:{IrisOutcome Row Store}
                posAnn:{SRA.lookup B Store virginica(S)}
                negAnn:{SRA.lookup B Store {SRA.neg virginica(S)}}
                conflictAnn:{SRA.lookup B Store conflict(virginica(S))}
                approveAnn:{SRA.lookup B Store approveVirginica(S)}
                reviewAnn:{SRA.lookup B Store reviewVirginica(S)}
                rejectAnn:{SRA.lookup B Store rejectVirginica(S)})
         | {IrisRowResults Rest Store}
      end
   end

   fun {IrisSliceCase}
      Rows = {IrisSliceRows}
      Program = {Append {IrisBaseFacts Rows} {IrisRules Rows}}
      ProgramLIC = {SRA.addLocalizedIntegrityRules B Program FalseAtom}
      Result = {SRA.saturate B ProgramLIC}
      Store = Result.store
   in
      irisSlice(total:{Length Rows}
                rounds:Result.rounds
                storeFacts:{Length Store}
                falseAnn:{SRA.lookup B Store FalseAtom}
                baseline:baseline(approve:{CountIrisBaselineOutcome Rows approve}
                                  conflict:{CountIrisBaselineOutcome Rows conflict}
                                  reject:{CountIrisBaselineOutcome Rows reject}
                                  undecided:{CountIrisBaselineOutcome Rows undecided}
                                  bySpecies:{IrisSpeciesBaselineCounts Rows})
                sra:sra(approve:{CountIrisOutcome Rows Store approve}
                        approveReview:{CountIrisOutcome Rows Store approveReview}
                        review:{CountIrisOutcome Rows Store review}
                        reject:{CountIrisOutcome Rows Store reject}
                        undecided:{CountIrisOutcome Rows Store undecided}
                        bySpecies:{IrisSpeciesOutcomeCounts Rows Store})
                rows:{IrisRowResults Rows Store})
   end

   fun {RationalStress}
      local X P1 R1 A Y P2 R2 C P3 P3IC R3 in
         X = f(X)
         P1 = [{SRA.rule stream(X) h nil}
               {SRA.rule loop(X) m [{SRA.body stream(X) l}]}]
         R1 = {SRA.saturate B P1}

         A = f(Y)
         Y = g(A)
         P2 = [{SRA.rule mutual(A Y) h nil}
               {SRA.rule projection(Y) m [{SRA.body mutual(A Y) l}]}]
         R2 = {SRA.saturate B P2}

         C = cons(a C)
         P3 = [{SRA.rule cyclicConflict(C) h nil}
               {SRA.rule {SRA.neg cyclicConflict(C)} m nil}]
         P3IC = {SRA.addIntegrityRules B P3 FalseAtom}
         R3 = {SRA.saturate B P3IC}

         [rt(name:simpleCycle rounds:R1.rounds storeFacts:{Length R1.store}
             streamAnn:{SRA.lookup B R1.store stream(X)}
             loopAnn:{SRA.lookup B R1.store loop(X)})
          rt(name:mutualCycle rounds:R2.rounds storeFacts:{Length R2.store}
             mutualAnn:{SRA.lookup B R2.store mutual(A Y)}
             projectionAnn:{SRA.lookup B R2.store projection(Y)})
          rt(name:cyclicConflict rounds:R3.rounds storeFacts:{Length R3.store}
             falseAnn:{SRA.lookup B R3.store FalseAtom}
             posAnn:{SRA.lookup B R3.store cyclicConflict(C)}
             negAnn:{SRA.lookup B R3.store {SRA.neg cyclicConflict(C)}})]
      end
   end

   fun {RunScaleRows Ks}
      fun {Loop Sizes Acc}
         case Sizes of nil then {Reverse Acc}
         [] K|Rest then
            Base = {ScaleProgram K}
            ProgramIC = {SRA.addIntegrityRules B Base FalseAtom}
            Result = {SRA.saturate B ProgramIC}
            Summary = {AnalyzeConflicts B Result.store FalseAtom Levels}
            Row = scale(k:K
                        rules:{Length Base}
                        storeFacts:{Length Result.store}
                        rounds:Result.rounds
                        conflicts:Summary.booleanConflicts
                        falseAnn:Summary.falseAnn
                        gradeCounts:Summary.gradeCounts)
         in
            {Loop Rest Row|Acc}
         end
      end
   in
      {Loop Ks nil}
   end

   B = {SRA.makeChain [bot l m h top] bot top}
   Levels = [l m h top]
   FalseAtom = false

   local X Y RTProgram RTResult ScaleRows ResidualChain ResidualSource TruthCase CaseStudyResult PortfolioResult PortfolioScaleRows IrisResult IndexRows AdversarialRows RationalStressRows in
      X = f(X)
      Y = g(X Y)
      RTProgram =
         [{SRA.rule cyclic(X) h nil}
          {SRA.rule nested(Y) l [{SRA.body cyclic(X) l}]}]
      RTResult = {SRA.saturate B RTProgram}

      ScaleRows = {RunScaleRows [5 10 20 40]}
      ResidualChain = {RunResidualSummary [l m h top] [bot l m h top]}
      ResidualSource = {RunSourceResidualSummary}
      TruthCase = {BilatticeTruthCase}
      CaseStudyResult = {CaseStudy}
      PortfolioResult = {PortfolioCase}
      PortfolioScaleRows = {RunPortfolioScaleRows [1 2 4 8]}
      IrisResult = {IrisSliceCase}
      IndexRows = {RunIndexRows [0 50 100 200 400]}
      AdversarialRows = {RunAdversarialIndexRows [0 50 100 200]}
      RationalStressRows = {RationalStress}

      {System.show q2ContradictionScale(rows:ScaleRows)}
      {System.show q2Residual(ResidualChain)}
      {System.show q2ResidualSource(ResidualSource)}
      {System.show q2BilatticeTruth(TruthCase)}
      {System.show q2CaseStudy(CaseStudyResult)}
      {System.show q2PortfolioCase(PortfolioResult)}
      {System.show q2PortfolioScale(rows:PortfolioScaleRows)}
      {System.show q2IrisSlice(IrisResult)}
      {System.show q2Indexing(rows:IndexRows)}
      {System.show q2AdversarialIndexing(rows:AdversarialRows)}
      {System.show q2RationalTree(rounds:RTResult.rounds
                                  storeFacts:{Length RTResult.store}
                                  cyclicAnn:{SRA.lookup B RTResult.store cyclic(X)}
                                  nestedAnn:{SRA.lookup B RTResult.store nested(Y)})}
      {System.show q2RationalStress(rows:RationalStressRows)}

      {ShowScaleRows ScaleRows}
      {System.show
       exportResidualChain(total:ResidualChain.total
                           eliminated:ResidualChain.eliminated
                           bot:{CountFor bot ResidualChain.residualCounts}
                           l:{CountFor l ResidualChain.residualCounts}
                           m:{CountFor m ResidualChain.residualCounts}
                           h:{CountFor h ResidualChain.residualCounts}
                           top:{CountFor top ResidualChain.residualCounts})}
      {System.show
       exportResidualSource(total:ResidualSource.total
                            eliminated:ResidualSource.eliminated
                            unchanged:ResidualSource.unchanged
                            partial:ResidualSource.partial
                            sampleDemand:ResidualSource.sample.demand
                            sampleSupport:ResidualSource.sample.support
                            sampleResidual:ResidualSource.sample.residual)}
      {System.show
       exportTruthCase(unknownStatus:TruthCase.unknownStatus
                       positiveStatus:TruthCase.positiveStatus
                       negativeStatus:TruthCase.negativeStatus
                       mixedStatus:TruthCase.mixedStatus
                       falseBelowMixed:TruthCase.falseBelowMixed
                       mixedBelowTrue:TruthCase.mixedBelowTrue
                       negativeBelowUnknown:TruthCase.negativeBelowUnknown
                       mixedBelowPositive:TruthCase.mixedBelowPositive)}
      {System.show
       exportCaseStudy(approveAlice:CaseStudyResult.approveAlice
                       approveBob:CaseStudyResult.approveBob
                       denyAlice:CaseStudyResult.denyAlice
                       reviewAlice:CaseStudyResult.reviewAlice
                       falseAnn:CaseStudyResult.falseAnn
                       rounds:CaseStudyResult.rounds
                       storeFacts:CaseStudyResult.storeFacts)}
      {System.show
       exportPortfolioSummary(approveCount:PortfolioResult.approveCount
                              denyCount:PortfolioResult.denyCount
                              reviewCount:PortfolioResult.reviewCount
                              booleanConflicts:PortfolioResult.booleanConflicts
                              localizedConflicts:PortfolioResult.localizedConflicts
                              falseAnn:PortfolioResult.falseAnn
                              rounds:PortfolioResult.rounds
                              storeFacts:PortfolioResult.storeFacts)}
      {ShowPortfolioRows PortfolioResult.rows}
      {ShowPortfolioScaleRows PortfolioScaleRows}
      {System.show
       exportIrisSummary(total:IrisResult.total
                         rounds:IrisResult.rounds
                         storeFacts:IrisResult.storeFacts
                         falseAnn:IrisResult.falseAnn
                         baselineApprove:IrisResult.baseline.approve
                         baselineConflict:IrisResult.baseline.conflict
                         baselineReject:IrisResult.baseline.reject
                         baselineUndecided:IrisResult.baseline.undecided
                         sraApprove:IrisResult.sra.approve
                         sraApproveReview:IrisResult.sra.approveReview
                         sraReview:IrisResult.sra.review
                         sraReject:IrisResult.sra.reject
                         sraUndecided:IrisResult.sra.undecided)}
      {ShowIrisBaselineSpecies IrisResult.baseline.bySpecies}
      {ShowIrisSraSpecies IrisResult.sra.bySpecies}
      {ShowIrisRows IrisResult.rows}
      {ShowIndexRows IndexRows}
      {ShowAdversarialRows AdversarialRows}
      {System.show
       exportRationalTree(rounds:RTResult.rounds
                          storeFacts:{Length RTResult.store}
                          cyclicAnn:{SRA.lookup B RTResult.store cyclic(X)}
                          nestedAnn:{SRA.lookup B RTResult.store nested(Y)})}
      {ShowRationalStressRows RationalStressRows}
   end

   {Application.exit 0}
end
