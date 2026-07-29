functor
import
   SRA at '../oz/SRA.ozf'
   System
   Application
define
   proc {Assert Label Condition}
      if Condition then skip
      else
         raise testFailed(label:Label) end
      end
   end

   proc {AssertEq Label Got Expected}
      if Got == Expected then skip
      else
         raise testFailed(label:Label got:Got expected:Expected) end
      end
   end

   Chain = {SRA.makeChain [bot l m h top] bot top}

   Program =
      [{SRA.rule p h nil}
       {SRA.rule q m nil}
       {SRA.rule r m [{SRA.body p l} {SRA.body q l}]}
       {SRA.rule s l [{SRA.body r l}]}
       {SRA.rule {SRA.neg s} m [{SRA.body q l}]}]

   ProgramIC = {SRA.addIntegrityRules Chain Program false}
   Result = {SRA.saturate Chain ProgramIC}
   ResidualResult = {SRA.saturateResidual Chain ProgramIC}
   Store = Result.store
   ResidualStore = ResidualResult.store
   ProgramLIC = {SRA.addLocalizedIntegrityRules Chain Program false}
   LocalResult = {SRA.saturate Chain ProgramLIC}
   LocalStore = LocalResult.store

   {AssertEq chain_p {SRA.lookup Chain Store p} h}
   {AssertEq chain_q {SRA.lookup Chain Store q} m}
   {AssertEq chain_r {SRA.lookup Chain Store r} m}
   {AssertEq chain_s {SRA.lookup Chain Store s} l}
   {AssertEq chain_neg_s {SRA.lookup Chain Store {SRA.neg s}} m}
   {AssertEq chain_false {SRA.lookup Chain Store false} l}
   {AssertEq residual_chain_p {SRA.lookup Chain ResidualStore p} h}
   {AssertEq residual_chain_q {SRA.lookup Chain ResidualStore q} m}
   {AssertEq residual_chain_r {SRA.lookup Chain ResidualStore r} m}
   {AssertEq residual_chain_s {SRA.lookup Chain ResidualStore s} l}
   {AssertEq residual_chain_neg_s
      {SRA.lookup Chain ResidualStore {SRA.neg s}} m}
   {AssertEq residual_chain_false
      {SRA.lookup Chain ResidualStore false} l}
   {AssertEq local_conflict_s {SRA.lookup Chain LocalStore conflict(s)} l}
   {AssertEq local_false {SRA.lookup Chain LocalStore false} l}
   {Assert chain_entails_s_l {SRA.entails Chain Store s l}}
   {Assert chain_not_entails_s_m
      if {SRA.entails Chain Store s m} then false else true end}

   {AssertEq ominus_h_l {SRA.ominus Chain h l} h}
   {AssertEq ominus_m_h {SRA.ominus Chain m h} bot}

   Four = SRA.belnapFour
   FourProgram =
      [{SRA.rule a t nil}
       {SRA.rule b f nil}
       {SRA.rule c top [{SRA.body a bot} {SRA.body b bot}]}]
   FourResult = {SRA.saturate Four FourProgram}
   FourStore = FourResult.store

   {AssertEq four_a {SRA.lookup Four FourStore a} t}
   {AssertEq four_b {SRA.lookup Four FourStore b} f}
   {AssertEq four_c {SRA.lookup Four FourStore c} bot}
   {AssertEq four_residual_top_t {SRA.ominus Four top t} f}
   {AssertEq four_residual_top_f {SRA.ominus Four top f} t}

   SourceB = {SRA.makeSourceBilattice [s1 s2]}
   Demand = ann(pos:[s1 s2] neg:nil)
   Support = ann(pos:[s1] neg:nil)
   Residual = ann(pos:[s2] neg:nil)
   SourceProgram =
      [{SRA.rule claim ann(pos:[s1] neg:nil) nil}
       {SRA.rule {SRA.neg claim} ann(pos:[s2] neg:nil) nil}]
   SourceResult = {SRA.saturate SourceB SourceProgram}
   SourceStore = SourceResult.store

   {AssertEq source_residual_partial {SRA.ominus SourceB Demand Support} Residual}
   {AssertEq source_body_residual
      {SRA.bodyResiduals SourceB [{SRA.fact claim Support}]
       [{SRA.body claim Demand}]}
      [residual(atom:claim required:Demand missing:Residual)]}
   {AssertEq source_truth_status
      {SRA.truthStatus SourceB SourceStore claim}
      ann(pos:[s1] neg:[s2])}
   {Assert source_truth_order
      {SourceB.truthLe ann(pos:nil neg:[s1 s2]) ann(pos:[s1] neg:[s2])}}

   BottomGuardBlocked =
      [{SRA.rule b h nil}
       {SRA.rule blocked h [{SRA.body b l} {SRA.body c bot}]}]
   BottomGuardReleased =
      [{SRA.rule b h nil}
       {SRA.rule c l nil}
       {SRA.rule released h [{SRA.body b l} {SRA.body c bot}]}]
   BlockedFull = {SRA.saturate Chain BottomGuardBlocked}
   BlockedResidual = {SRA.saturateResidual Chain BottomGuardBlocked}
   ReleasedFull = {SRA.saturate Chain BottomGuardReleased}
   ReleasedResidual = {SRA.saturateResidual Chain BottomGuardReleased}

   {AssertEq bottom_guard_absent_full
      {SRA.lookup Chain BlockedFull.store blocked} bot}
   {AssertEq bottom_guard_absent_residual
      {SRA.lookup Chain BlockedResidual.store blocked} bot}
   {AssertEq bottom_guard_supported_full
      {SRA.lookup Chain ReleasedFull.store released} l}
   {AssertEq bottom_guard_supported_residual
      {SRA.lookup Chain ReleasedResidual.store released} l}

   {System.show testSRA(ok store:Store localizedStore:LocalStore rounds:Result.rounds
                        residualMetrics:ResidualResult
                        fourStore:FourStore fourRounds:FourResult.rounds)}
   {Application.exit 0}
end
