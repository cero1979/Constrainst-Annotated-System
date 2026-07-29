functor
export
   makeChain: MakeChain
   makeSourceBilattice: MakeSourceBilattice
   belnapFour: BelnapFour
   fact: Fact
   rule: Rule
   body: Body
   neg: Neg
   addIntegrityRules: AddIntegrityRules
   addLocalizedIntegrityRules: AddLocalizedIntegrityRules
   normalize: Normalize
   step: Step
   saturate: Saturate
   lookup: Lookup
   entails: Entails
   ominus: Ominus
   bodyResiduals: BodyResiduals
   saturateResidual: SaturateResidual
   truthStatus: TruthStatus
   atomsOfProgram: AtomsOfProgram
define
   fun {Fact Atom Ann}
      fact(atom:Atom ann:Ann)
   end

   fun {Body Atom Ann}
      body(atom:Atom ann:Ann)
   end

   fun {Rule Head Ann BodyLits}
      rule(head:Head ann:Ann body:BodyLits)
   end

   fun {Neg Atom}
      neg(Atom)
   end

   fun {Member X Xs}
      case Xs of nil then false
      [] Y|Yr then
         if X == Y then true else {Member X Yr} end
      end
   end

   fun {AddUnique X Xs}
      if {Member X Xs} then Xs else X|Xs end
   end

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

   fun {SameFact F G}
      F.atom == G.atom andthen F.ann == G.ann
   end

   fun {FactMember F Store}
      case Store of nil then false
      [] G|Rest then
         if {SameFact F G} then true else {FactMember F Rest} end
      end
   end

   fun {StoreEqual A B}
      fun {AllIn Xs Ys}
         case Xs of nil then true
         [] X|Xr then
            if {FactMember X Ys} then {AllIn Xr Ys} else false end
         end
      end
   in
      {AllIn A B} andthen {AllIn B A}
   end

   fun {Lookup B Store Atom}
      case Store of nil then B.bottom
      [] F|Rest then
         if F.atom == Atom then F.ann else {Lookup B Rest Atom} end
      end
   end

   fun {Normalize B Store}
      fun {Insert Fact Acc}
         case Acc of nil then [Fact]
         [] G|Rest then
            if G.atom == Fact.atom then
               fact(atom:G.atom ann:{B.join G.ann Fact.ann})|Rest
            else
               G|{Insert Fact Rest}
            end
         end
      end

      fun {Loop Xs Acc}
         case Xs of nil then {Reverse Acc}
         [] X|Xr then {Loop Xr {Insert X Acc}}
         end
      end
   in
      {Loop Store nil}
   end

   fun {BodyEnabled B Store Lit}
      {B.le Lit.ann {Lookup B Store Lit.atom}}
   end

   fun {AllBodyEnabled B Store Lits}
      case Lits of nil then true
      [] Lit|Rest then
         if {BodyEnabled B Store Lit} then
            {AllBodyEnabled B Store Rest}
         else
            false
         end
      end
   end

   fun {BodySupport B Store BodyLits Acc}
      case BodyLits of nil then Acc
      [] Lit|Rest then
         {BodySupport B Store Rest {B.meet Acc {Lookup B Store Lit.atom}}}
      end
   end

   fun {RuleSupport B Store R}
      if {AllBodyEnabled B Store R.body} then
         Support = {BodySupport B Store R.body R.ann}
      in
         if Support == B.bottom then unit else {Fact R.head Support} end
      else
         unit
      end
   end

   fun {Step B Program Store}
      fun {Loop Rules Acc}
         case Rules of nil then Acc
         [] R|Rest then
            S = {RuleSupport B Store R}
         in
            case S of unit then {Loop Rest Acc}
            else {Loop Rest S|Acc}
            end
         end
      end
   in
      {Normalize B {Append Store {Loop Program nil}}}
   end

   fun {Saturate B Program}
      fun {Loop Store Round}
         Next = {Step B Program Store}
      in
         if {StoreEqual Store Next} then
            result(store:Store rounds:Round)
         else
            {Loop Next Round+1}
         end
      end
   in
      {Loop nil 0}
   end

   fun {Entails B Store Atom Ann}
      {B.le Ann {Lookup B Store Atom}}
   end

   fun {AtomsOfBody BodyLits Acc}
      case BodyLits of nil then Acc
      [] Lit|Rest then {AtomsOfBody Rest {AddUnique Lit.atom Acc}}
      end
   end

   fun {AtomsOfProgram Program}
      fun {Loop Rules Acc}
         case Rules of nil then Acc
         [] R|Rest then
            {Loop Rest {AtomsOfBody R.body {AddUnique R.head Acc}}}
         end
      end
   in
      {Reverse {Loop Program nil}}
   end

   fun {AddIntegrityRules B Program FalseAtom}
      Atoms = {AtomsOfProgram Program}
      fun {Loop Xs Acc}
         case Xs of nil then {Append Program {Reverse Acc}}
         [] A|Rest then
            case A of neg(_) then {Loop Rest Acc}
            else
               NegA = {Neg A}
               R = {Rule FalseAtom B.top [{Body A B.bottom} {Body NegA B.bottom}]}
            in
               {Loop Rest R|Acc}
            end
         end
      end
   in
      {Loop Atoms nil}
   end

   fun {AddLocalizedIntegrityRules B Program FalseAtom}
      Atoms = {AtomsOfProgram Program}
      fun {Loop Xs Acc}
         case Xs of nil then {Append Program {Reverse Acc}}
         [] A|Rest then
            case A of neg(_) then {Loop Rest Acc}
            else
               NegA = {Neg A}
               Local = conflict(A)
               LocalRule = {Rule Local B.top [{Body A B.bottom} {Body NegA B.bottom}]}
               GlobalRule = {Rule FalseAtom B.top [{Body Local B.bottom}]}
            in
               {Loop Rest GlobalRule|LocalRule|Acc}
            end
         end
      end
   in
      {Loop Atoms nil}
   end

   fun {LeastIn B Candidates}
      fun {NoStrictLower X Ys}
         case Ys of nil then true
         [] Y|Rest then
            if {B.le Y X} andthen Y \= X then false else {NoStrictLower X Rest} end
         end
      end

      fun {Find Xs}
         case Xs of nil then B.bottom
         [] X|Rest then
            if {NoStrictLower X Candidates} then X else {Find Rest} end
         end
      end
   in
      {Find Candidates}
   end

   fun {Ominus B Mu Rho}
      fun {Collect Values Acc}
         case Values of nil then Acc
         [] Gamma|Rest then
            if {B.le Mu {B.join Rho Gamma}} then
               {Collect Rest Gamma|Acc}
            else
               {Collect Rest Acc}
            end
         end
      end
   in
      {LeastIn B {Collect B.values nil}}
   end

   fun {BodyResiduals B Store BodyLits}
      case BodyLits of nil then nil
      [] Lit|Rest then
         residual(atom:Lit.atom
                  required:Lit.ann
                  missing:{Ominus B Lit.ann {Lookup B Store Lit.atom}})
         |{BodyResiduals B Store Rest}
      end
   end

   fun {InitialResiduals B BodyLits}
      case BodyLits of nil then nil
      [] Lit|Rest then
         residual(atom:Lit.atom required:Lit.ann missing:Lit.ann)
         |{InitialResiduals B Rest}
      end
   end

   fun {RuleStates B Program}
      case Program of nil then nil
      [] R|Rest then
         rstate(rule:R residuals:{InitialResiduals B R.body})
         |{RuleStates B Rest}
      end
   end

   fun {InitialAgenda B Program}
      case Program of nil then nil
      [] R|Rest then
         if R.body == nil andthen R.ann \= B.bottom then
            {Fact R.head R.ann}|{InitialAgenda B Rest}
         else
            {InitialAgenda B Rest}
         end
      end
   end

   fun {AllResidualsBottom B Residuals}
      case Residuals of nil then true
      [] R|Rest then
         R.missing == B.bottom andthen {AllResidualsBottom B Rest}
      end
   end

   fun {UpdateResiduals B Residuals Atom Ann}
      case Residuals of nil then
         residualUpdate(residuals:nil affected:false updates:0 partial:0)
      [] R|Rest then
         Tail = {UpdateResiduals B Rest Atom Ann}
      in
         if R.atom == Atom then
            Missing = {Ominus B R.missing Ann}
            Partial =
               if Missing \= R.missing andthen Missing \= B.bottom
               then 1 else 0 end
         in
            residualUpdate(
               residuals:residual(atom:R.atom
                                  required:R.required
                                  missing:Missing)|Tail.residuals
               affected:true
               updates:Tail.updates+1
               partial:Tail.partial+Partial)
         else
            residualUpdate(
               residuals:R|Tail.residuals
               affected:Tail.affected
               updates:Tail.updates
               partial:Tail.partial)
         end
      end
   end

   fun {UpdateRuleStates B States Atom Ann Store}
      fun {Loop Remaining StateAcc EventAcc Updates Partial Activations}
         case Remaining of nil then
            stateUpdate(states:{Reverse StateAcc}
                        events:{Reverse EventAcc}
                        residualUpdates:Updates
                        partialUpdates:Partial
                        ruleActivations:Activations)
         [] S|Rest then
            U = {UpdateResiduals B S.residuals Atom Ann}
            NextState = rstate(rule:S.rule residuals:U.residuals)
         in
            if U.affected andthen {AllResidualsBottom B U.residuals} then
               Derived = {RuleSupport B Store S.rule}
            in
               case Derived of unit then
                  {Loop Rest NextState|StateAcc EventAcc
                   Updates+U.updates Partial+U.partial Activations+1}
               else
                  {Loop Rest NextState|StateAcc Derived|EventAcc
                   Updates+U.updates Partial+U.partial Activations+1}
               end
            else
               {Loop Rest NextState|StateAcc EventAcc
                Updates+U.updates Partial+U.partial Activations}
            end
         end
      end
   in
      {Loop States nil nil 0 0 0}
   end

   fun {SaturateResidual B Program}
      fun {Loop Agenda Store States SupportUpdates ResidualUpdates
           PartialUpdates RuleActivations}
         case Agenda of nil then
            result(store:Store
                   supportUpdates:SupportUpdates
                   residualUpdates:ResidualUpdates
                   partialUpdates:PartialUpdates
                   ruleActivations:RuleActivations)
         [] F|Rest then
            Old = {Lookup B Store F.atom}
            New = {B.join Old F.ann}
         in
            if New == Old then
               {Loop Rest Store States SupportUpdates ResidualUpdates
                PartialUpdates RuleActivations}
            else
               NewStore = {Normalize B {Fact F.atom New}|Store}
               U = {UpdateRuleStates B States F.atom New NewStore}
            in
               {Loop {Append Rest U.events} NewStore U.states
                SupportUpdates+1
                ResidualUpdates+U.residualUpdates
                PartialUpdates+U.partialUpdates
                RuleActivations+U.ruleActivations}
            end
         end
      end
   in
      {Loop {InitialAgenda B Program} nil {RuleStates B Program} 0 0 0 0}
   end

   fun {TruthStatus B Store Atom}
      {B.join {Lookup B Store Atom}
       {B.truthNeg {Lookup B Store {Neg Atom}}}}
   end

   fun {MakeChain Values Bottom Top}
      fun {IndexOf X Xs I}
         case Xs of nil then ~1
         [] Y|Rest then
            if X == Y then I else {IndexOf X Rest I+1} end
         end
      end

      fun {Index X}
         {IndexOf X Values 0}
      end

      fun {Le X Y}
         {Index X} =< {Index Y}
      end

      fun {Meet X Y}
         if {Le X Y} then X else Y end
      end

      fun {Join X Y}
         if {Le X Y} then Y else X end
      end
   in
      bilattice(values:Values bottom:Bottom top:Top le:Le meet:Meet join:Join)
   end

   fun {MakeSourceBilattice Universe}
      fun {SetMember X Xs}
         case Xs of nil then false
         [] Y|Rest then
            if X == Y then true else {SetMember X Rest} end
         end
      end

      fun {Subset Xs Ys}
         case Xs of nil then true
         [] X|Rest then
            if {SetMember X Ys} then {Subset Rest Ys} else false end
         end
      end

      fun {CanonBy Test}
         fun {Loop Us}
            case Us of nil then nil
            [] U|Rest then
               if {Test U} then U|{Loop Rest} else {Loop Rest} end
            end
         end
      in
         {Loop Universe}
      end

      fun {Union Xs Ys}
         {CanonBy fun {$ U} {SetMember U Xs} orelse {SetMember U Ys} end}
      end

      fun {Inter Xs Ys}
         {CanonBy fun {$ U} {SetMember U Xs} andthen {SetMember U Ys} end}
      end

      fun {Subsets Xs}
         case Xs of nil then [nil]
         [] X|Rest then
            Tail = {Subsets Rest}
            fun {AddX Sets}
               case Sets of nil then nil
               [] S|Sr then (X|S)|{AddX Sr}
               end
            end
         in
            {Append Tail {AddX Tail}}
         end
      end

      Subs = {Subsets Universe}

      fun {AllValues Ps Ns Acc}
         case Ps of nil then Acc
         [] P|Pr then
            fun {LoopNs Ys Acc2}
               case Ys of nil then Acc2
               [] N|Nr then {LoopNs Nr ann(pos:P neg:N)|Acc2}
               end
            end
         in
            {AllValues Pr Ns {LoopNs Ns Acc}}
         end
      end

      Values = {AllValues Subs Subs nil}
      Bottom = ann(pos:nil neg:nil)
      Top = ann(pos:Universe neg:Universe)
      TruthBottom = ann(pos:nil neg:Universe)
      TruthTop = ann(pos:Universe neg:nil)

      fun {LeK X Y}
         {Subset X.pos Y.pos} andthen {Subset X.neg Y.neg}
      end

      fun {MeetK X Y}
         ann(pos:{Inter X.pos Y.pos} neg:{Inter X.neg Y.neg})
      end

      fun {JoinK X Y}
         ann(pos:{Union X.pos Y.pos} neg:{Union X.neg Y.neg})
      end

      fun {LeT X Y}
         {Subset X.pos Y.pos} andthen {Subset Y.neg X.neg}
      end

      fun {MeetT X Y}
         ann(pos:{Inter X.pos Y.pos} neg:{Union X.neg Y.neg})
      end

      fun {JoinT X Y}
         ann(pos:{Union X.pos Y.pos} neg:{Inter X.neg Y.neg})
      end

      fun {TruthNeg X}
         ann(pos:X.neg neg:X.pos)
      end
   in
      bilattice(values:Values bottom:Bottom top:Top
                truthBottom:TruthBottom truthTop:TruthTop
                le:LeK meet:MeetK join:JoinK
                truthLe:LeT truthMeet:MeetT truthJoin:JoinT truthNeg:TruthNeg
                universe:Universe)
   end

   local
      Values = [bot t f top]

      fun {LeFour X Y}
         case X#Y
         of bot#_ then true
         [] _#top then true
         [] t#t then true
         [] f#f then true
         [] top#top then true
         else false
         end
      end

      fun {MeetFour X Y}
         if {LeFour X Y} then X
         elseif {LeFour Y X} then Y
         else bot
         end
      end

      fun {JoinFour X Y}
         if {LeFour X Y} then Y
         elseif {LeFour Y X} then X
         else top
         end
      end

      fun {TruthLeFour X Y}
         case X#Y
         of f#_ then true
         [] _#t then true
         [] bot#bot then true
         [] top#top then true
         else false
         end
      end

      fun {TruthMeetFour X Y}
         if {TruthLeFour X Y} then X
         elseif {TruthLeFour Y X} then Y
         else f
         end
      end

      fun {TruthJoinFour X Y}
         if {TruthLeFour X Y} then Y
         elseif {TruthLeFour Y X} then X
         else t
         end
      end

      fun {TruthNegFour X}
         case X
         of t then f
         [] f then t
         [] bot then bot
         [] top then top
         end
      end
   in
      BelnapFour = bilattice(values:Values bottom:bot top:top
                             truthBottom:f truthTop:t
                             le:LeFour meet:MeetFour join:JoinFour
                             truthLe:TruthLeFour
                             truthMeet:TruthMeetFour
                             truthJoin:TruthJoinFour
                             truthNeg:TruthNegFour)
   end
end
