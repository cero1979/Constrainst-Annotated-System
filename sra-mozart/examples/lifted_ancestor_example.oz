functor
import
   SRA at '../oz/SRA.ozf'
   RT at '../oz/SRALifted.ozf'
   System
   Application
define
   B = {SRA.makeChain [bot l m h top] bot top}

   X = {RT.var x}
   Y = {RT.var y}
   Z = {RT.var z}

   Program =
      [{RT.rule parent(alice bob) h nil}
       {RT.rule parent(bob carl) h nil}
       {RT.rule ancestor(X Y) m [{RT.body parent(X Y) l}]}
       {RT.rule ancestor(X Z) m [{RT.body parent(X Y) l}
                                 {RT.body ancestor(Y Z) l}]}]

   Result = {RT.saturate B Program}
   Store = Result.store
in
   {System.show liftedAncestor(rounds:Result.rounds store:Store)}
   {System.show queries(aliceBob:{RT.lookup B Store ancestor(alice bob)}
                        bobCarl:{RT.lookup B Store ancestor(bob carl)}
                        aliceCarl:{RT.lookup B Store ancestor(alice carl)})}
   {Application.exit 0}
end
