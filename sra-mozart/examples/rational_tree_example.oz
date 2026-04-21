functor
import
   SRA at '../oz/SRA.ozf'
   System
   Application
define
   B = {SRA.makeChain [bot low high top] bot top}
   local X Y Program Result Store in
      X = f(X)
      Y = g(X Y)

      Program =
         [{SRA.rule cyclic(X) high nil}
          {SRA.rule nested(Y) low [{SRA.body cyclic(X) low}]}]

      Result = {SRA.saturate B Program}
      Store = Result.store

      if {SRA.lookup B Store cyclic(X)} \= high then
         raise rationalTreeTestFailed(cyclicLookup) end
      end

      if {SRA.lookup B Store nested(Y)} \= low then
         raise rationalTreeTestFailed(nestedLookup) end
      end

      {System.show rationalTreeResult(rounds:Result.rounds store:Store)}
      {Application.exit 0}
   end
end
