functor
import
   SRA at '../oz/SRA.ozf'
   System
   Application
define
   B = {SRA.makeChain [bot l m h top] bot top}

   Program =
      [{SRA.rule p h nil}
       {SRA.rule q m nil}
       {SRA.rule r m [{SRA.body p l} {SRA.body q l}]}
       {SRA.rule s l [{SRA.body r l}]}
       {SRA.rule {SRA.neg s} m [{SRA.body q l}]}]

   ProgramIC = {SRA.addIntegrityRules B Program false}
   Result = {SRA.saturate B ProgramIC}
   Store = Result.store
in
   {System.show sraResult(rounds:Result.rounds store:Store)}
   {System.show annotation(false:{SRA.lookup B Store false}
                           s:{SRA.lookup B Store s}
                           negS:{SRA.lookup B Store {SRA.neg s}})}
   {Application.exit 0}
end
