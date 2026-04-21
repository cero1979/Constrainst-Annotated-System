functor
export
   var: Var
   fact: Fact
   rule: Rule
   body: Body
   neg: Neg
   unify: Unify
   applySubst: ApplySubst
   normalize: Normalize
   step: Step
   stepIndexed: StepIndexed
   stepIC: StepIC
   stepICIndexed: StepICIndexed
   saturate: Saturate
   saturateIndexed: SaturateIndexed
   saturateIC: SaturateIC
   saturateICIndexed: SaturateICIndexed
   saturateMax: SaturateMax
   saturateIndexedMax: SaturateIndexedMax
   saturateICMax: SaturateICMax
   saturateICIndexedMax: SaturateICIndexedMax
   lookup: Lookup
   entails: Entails
   storeEqual: StoreEqual
   candidateLoad: CandidateLoad
define
   fun {Var Name}
      var(Name)
   end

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

   fun {LookupBind Subst Name}
      case Subst of nil then none
      [] bind(name:N term:T)|Rest then
         if N == Name then some(T) else {LookupBind Rest Name} end
      end
   end

   fun {Deref Subst Term}
      case Term of var(Name) then
         case {LookupBind Subst Name} of none then Term
         [] some(Value) then
            if Value == Term then Term else {Deref Subst Value} end
         end
      else
         Term
      end
   end

   fun {BindVar Name Term Subst}
      case {LookupBind Subst Name} of none then
         case Term of var(Other) then
            if Name == Other then ok(Subst)
            else ok(bind(name:Name term:Term)|Subst)
            end
         else
            ok(bind(name:Name term:Term)|Subst)
         end
      [] some(Value) then
         {UnifyLoop Value Term Subst}
      end
   end

   fun {UnifyArgs Xs Ys Subst}
      case Xs#Ys of nil#nil then ok(Subst)
      [] (X|Xr)#(Y|Yr) then
         case {UnifyLoop X Y Subst} of no then no
         [] ok(S1) then {UnifyArgs Xr Yr S1}
         end
      else
         no
      end
   end

   fun {UnifyLoop Left Right Subst}
      L = {Deref Subst Left}
      R = {Deref Subst Right}
   in
      if L == R then ok(Subst)
      else
         case L of var(Name) then {BindVar Name R Subst}
         else
            case R of var(Name) then {BindVar Name L Subst}
            else
               if {RecordLike L} andthen {RecordLike R}
                  andthen {Label L} == {Label R} andthen {Width L} == {Width R} then
                  {UnifyArgs {Record.toList L} {Record.toList R} Subst}
               else
                  no
               end
            end
         end
      end
   end

   fun {Unify Left Right Subst}
      {UnifyLoop Left Right Subst}
   end

   fun {RecordLike Term}
      Type = {Value.type Term}
   in
      Type == atom orelse Type == tuple orelse Type == record
   end

   fun {ApplySubst Subst Term}
      case Term of var(_) then {Deref Subst Term}
      else
         if {Not {RecordLike Term}} then Term
         elseif {Not {ContainsVar Term}} then Term
         elseif {Width Term} == 0 then Term
         else
            {List.toTuple {Label Term} {ApplySubstList Subst {Record.toList Term}}}
         end
      end
   end

   fun {ApplySubstList Subst Terms}
      case Terms of nil then nil
      [] T|Rest then {ApplySubst Subst T}|{ApplySubstList Subst Rest}
      end
   end

   fun {SeenTerm Term Seen}
      case Seen of nil then false
      [] T|Rest then
         if Term == T then true else {SeenTerm Term Rest} end
      end
   end

   fun {ContainsVarLoop Term Seen}
      if {SeenTerm Term Seen} then false
      else
         case Term of var(_) then true
         else
            fun {Loop Args}
               case Args of nil then false
               [] A|Rest then
                  if {ContainsVarLoop A Term|Seen} then true else {Loop Rest} end
               end
            end
         in
            if {Not {RecordLike Term}} then false
            elseif {Width Term} == 0 then false
            else {Loop {Record.toList Term}} end
         end
      end
   end

   fun {ContainsVar Term}
      {ContainsVarLoop Term nil}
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
      fun {Insert F Acc}
         case Acc of nil then [F]
         [] G|Rest then
            if G.atom == F.atom then
               fact(atom:G.atom ann:{B.join G.ann F.ann})|Rest
            else
               G|{Insert F Rest}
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

   fun {MatchLiteral B Store Lit State}
      fun {Loop Facts Acc}
         case Facts of nil then Acc
         [] F|Rest then
            if {B.le Lit.ann F.ann} then
               case {Unify Lit.atom F.atom State.subst} of no then
                  {Loop Rest Acc}
               [] ok(S1) then
                  NewSupport = {B.meet State.support F.ann}
                  NewState = state(subst:S1 support:NewSupport)
               in
                  {Loop Rest NewState|Acc}
               end
            else
               {Loop Rest Acc}
            end
         end
      end
   in
      {Loop Store nil}
   end

   fun {CouldMatch Pattern FactAtom}
      case Pattern of var(_) then true
      else
         if {RecordLike Pattern} andthen {RecordLike FactAtom} then
            {Label Pattern} == {Label FactAtom} andthen {Width Pattern} == {Width FactAtom}
         else
            Pattern == FactAtom
         end
      end
   end

   fun {CandidateFacts Store Pattern}
      fun {Loop Facts Acc}
         case Facts of nil then {Reverse Acc}
         [] F|Rest then
            if {CouldMatch Pattern F.atom} then
               {Loop Rest F|Acc}
            else
               {Loop Rest Acc}
            end
         end
      end
   in
      {Loop Store nil}
   end

   fun {Length Xs}
      case Xs of nil then 0
      [] _|Rest then 1+{Length Rest}
      end
   end

   fun {CandidateLoadLit Store Lit Indexed}
      if Indexed then
         {Length {CandidateFacts Store Lit.atom}}
      else
         {Length Store}
      end
   end

   fun {CandidateLoadBody Store BodyLits Indexed Acc}
      case BodyLits of nil then Acc
      [] Lit|Rest then
         {CandidateLoadBody Store Rest Indexed Acc+{CandidateLoadLit Store Lit Indexed}}
      end
   end

   fun {CandidateLoadRules Program Store Indexed Acc}
      case Program of nil then Acc
      [] R|Rest then
         {CandidateLoadRules Rest Store Indexed
          Acc+{CandidateLoadBody Store R.body Indexed 0}}
      end
   end

   fun {CandidateLoad Program Store Indexed}
      {CandidateLoadRules Program Store Indexed 0}
   end

   fun {MatchLiteralIndexed B Store Lit State}
      {MatchLiteral B {CandidateFacts Store Lit.atom} Lit State}
   end

   fun {MatchBody B Store BodyLits States}
      case BodyLits of nil then States
      [] Lit|Rest then
         fun {Expand Ss Acc}
            case Ss of nil then Acc
            [] S|Sr then
               {Expand Sr {Append {MatchLiteral B Store Lit S} Acc}}
            end
         end
      in
         {MatchBody B Store Rest {Expand States nil}}
      end
   end

   fun {MatchBodyIndexed B Store BodyLits States}
      case BodyLits of nil then States
      [] Lit|Rest then
         fun {Expand Ss Acc}
            case Ss of nil then Acc
            [] S|Sr then
               {Expand Sr {Append {MatchLiteralIndexed B Store Lit S} Acc}}
            end
         end
      in
         {MatchBodyIndexed B Store Rest {Expand States nil}}
      end
   end

   fun {DeriveFromRule B Store R}
      Initial = [state(subst:nil support:B.top)]
      States = {MatchBody B Store R.body Initial}
      fun {Loop Ss Acc}
         case Ss of nil then Acc
         [] S|Rest then
            Head = {ApplySubst S.subst R.head}
         in
            if {ContainsVar Head} then
               {Loop Rest Acc}
            else
               Ann = {B.meet R.ann S.support}
            in
               {Loop Rest fact(atom:Head ann:Ann)|Acc}
            end
         end
      end
   in
      {Loop States nil}
   end

   fun {DeriveFromRuleIndexed B Store R}
      Initial = [state(subst:nil support:B.top)]
      States = {MatchBodyIndexed B Store R.body Initial}
      fun {Loop Ss Acc}
         case Ss of nil then Acc
         [] S|Rest then
            Head = {ApplySubst S.subst R.head}
         in
            if {ContainsVar Head} then
               {Loop Rest Acc}
            else
               Ann = {B.meet R.ann S.support}
            in
               {Loop Rest fact(atom:Head ann:Ann)|Acc}
            end
         end
      end
   in
      {Loop States nil}
   end

   fun {Step B Program Store}
      fun {Loop Rules Acc}
         case Rules of nil then Acc
         [] R|Rest then
            {Loop Rest {Append {DeriveFromRule B Store R} Acc}}
         end
      end
   in
      {Normalize B {Append Store {Loop Program nil}}}
   end

   fun {StepIndexed B Program Store}
      fun {Loop Rules Acc}
         case Rules of nil then Acc
         [] R|Rest then
            {Loop Rest {Append {DeriveFromRuleIndexed B Store R} Acc}}
         end
      end
   in
      {Normalize B {Append Store {Loop Program nil}}}
   end

   fun {Contradictions B Store FalseAtom}
      fun {ScanPos A PosAnn Facts Acc}
         case Facts of nil then Acc
         [] F|Rest then
            case F.atom of neg(NegA) then
               if A == NegA then
                  CAnn = {B.meet B.top {B.meet PosAnn F.ann}}
               in
                  {ScanPos A PosAnn Rest fact(atom:FalseAtom ann:CAnn)|Acc}
               else
                  {ScanPos A PosAnn Rest Acc}
               end
            else
               {ScanPos A PosAnn Rest Acc}
            end
         end
      end

      fun {Loop Facts Acc}
         case Facts of nil then Acc
         [] F|Rest then
            case F.atom of neg(_) then {Loop Rest Acc}
            else {Loop Rest {ScanPos F.atom F.ann Store Acc}}
            end
         end
      end
   in
      {Loop Store nil}
   end

   fun {StepIC B Program Store FalseAtom}
      Next = {Step B Program Store}
   in
      {Normalize B {Append Next {Contradictions B Next FalseAtom}}}
   end

   fun {StepICIndexed B Program Store FalseAtom}
      Next = {StepIndexed B Program Store}
   in
      {Normalize B {Append Next {Contradictions B Next FalseAtom}}}
   end

   fun {SaturateLoop StepFun B Program Store Round Max}
      if Max \= unit andthen Round >= Max then
         result(status:maxRounds store:Store rounds:Round)
      else
         Next = {StepFun B Program Store}
      in
         if {StoreEqual Store Next} then
            result(status:stable store:Store rounds:Round)
         else
            {SaturateLoop StepFun B Program Next Round+1 Max}
         end
      end
   end

   fun {Saturate B Program}
      {SaturateLoop Step B Program nil 0 unit}
   end

   fun {SaturateIndexed B Program}
      {SaturateLoop StepIndexed B Program nil 0 unit}
   end

   fun {SaturateMax B Program Max}
      {SaturateLoop Step B Program nil 0 Max}
   end

   fun {SaturateIndexedMax B Program Max}
      {SaturateLoop StepIndexed B Program nil 0 Max}
   end

   fun {SaturateIC B Program FalseAtom}
      fun {ICStep B0 Program0 Store0}
         {StepIC B0 Program0 Store0 FalseAtom}
      end
   in
      {SaturateLoop ICStep B Program nil 0 unit}
   end

   fun {SaturateICIndexed B Program FalseAtom}
      fun {ICStep B0 Program0 Store0}
         {StepICIndexed B0 Program0 Store0 FalseAtom}
      end
   in
      {SaturateLoop ICStep B Program nil 0 unit}
   end

   fun {SaturateICMax B Program FalseAtom Max}
      fun {ICStep B0 Program0 Store0}
         {StepIC B0 Program0 Store0 FalseAtom}
      end
   in
      {SaturateLoop ICStep B Program nil 0 Max}
   end

   fun {SaturateICIndexedMax B Program FalseAtom Max}
      fun {ICStep B0 Program0 Store0}
         {StepICIndexed B0 Program0 Store0 FalseAtom}
      end
   in
      {SaturateLoop ICStep B Program nil 0 Max}
   end

   fun {Entails B Store Atom Ann}
      {B.le Ann {Lookup B Store Atom}}
   end
end
