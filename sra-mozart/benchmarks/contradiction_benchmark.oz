functor
import
   SRA at '../oz/SRA.ozf'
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

   fun {AnalyzeConflicts B Store FalseAtom CountAnns}
      fun {Scan Facts Conflicts Counts}
         case Facts of nil then
            summary(booleanConflicts:{Length Conflicts}
                    falseAnn:{SRA.lookup B Store FalseAtom}
                    gradeCounts:Counts
                    conflicts:{Reverse Conflicts})
         [] F|Rest then
            case F.atom of neg(_) then {Scan Rest Conflicts Counts}
            else
               if F.atom == FalseAtom orelse {Not {NonBottom B F.ann}} then
                  {Scan Rest Conflicts Counts}
               else
                  NegAnn = {SRA.lookup B Store {SRA.neg F.atom}}
               in
                  if {NonBottom B NegAnn} then
                     Grade = {B.meet F.ann NegAnn}
                  in
                     if {NonBottom B Grade} then
                        Conflict = conflict(atom:F.atom pos:F.ann neg:NegAnn grade:Grade)
                     in
                        {Scan Rest Conflict|Conflicts {IncCount Grade Counts}}
                     else
                        {Scan Rest Conflicts Counts}
                     end
                  else
                     {Scan Rest Conflicts Counts}
                  end
               end
            end
         end
      end
   in
      {Scan Store nil {InitCounts CountAnns}}
   end

   fun {MatrixProgram PosLevels NegLevels}
      fun {NegLoop Pos Negs Acc}
         case Negs of nil then Acc
         [] N|Rest then
            A = c(Pos N)
         in
            {NegLoop Pos Rest
             {SRA.rule {SRA.neg A} N nil}|{SRA.rule A Pos nil}|Acc}
         end
      end

      fun {PosLoop Poss Acc}
         case Poss of nil then Acc
         [] P|Rest then {PosLoop Rest {NegLoop P NegLevels Acc}}
         end
      end
   in
      {Reverse {PosLoop PosLevels nil}}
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

   B = {SRA.makeChain [bot l m h top] bot top}
   FalseAtom = false
   Levels = [l m h top]

   MatrixBase = {MatrixProgram Levels Levels}
   MatrixProgramIC = {SRA.addIntegrityRules B MatrixBase FalseAtom}
   MatrixResult = {SRA.saturate B MatrixProgramIC}
   MatrixSummary = {AnalyzeConflicts B MatrixResult.store FalseAtom Levels}

   ScaleBase =
      {Append
       {Append
        {Append
         {Append
          {Append
           {Append {PosOnly 1 40 h}
            {NegOnly 1 40 h}}
           {Conflicts 1 30 l h low}}
          {Conflicts 1 30 m h medium}}
         {Conflicts 1 30 h h high}}
        {Conflicts 1 10 top top critical}}
       {Conflicts 1 10 l m weak}}

   ScaleProgramIC = {SRA.addIntegrityRules B ScaleBase FalseAtom}
   ScaleResult = {SRA.saturate B ScaleProgramIC}
   ScaleSummary = {AnalyzeConflicts B ScaleResult.store FalseAtom Levels}
in
   {System.show contradictionMatrix(pairs:MatrixSummary.booleanConflicts
                                    falseAnn:MatrixSummary.falseAnn
                                    gradeCounts:MatrixSummary.gradeCounts
                                    booleanCollapse:conflict)}
   {System.show contradictionScale(totalRules:{Length ScaleBase}
                                   storeFacts:{Length ScaleResult.store}
                                   booleanConflicts:ScaleSummary.booleanConflicts
                                   falseAnn:ScaleSummary.falseAnn
                                   gradeCounts:ScaleSummary.gradeCounts
                                   booleanCollapse:conflict)}
   {Application.exit 0}
end
