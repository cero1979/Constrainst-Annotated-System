functor
import
   SRA at '../oz/SRA.ozf'
   RT at '../oz/SRALifted.ozf'
   System
   Application
define
   proc {AssertEq Label Got Expected}
      if Got == Expected then skip
      else
         raise testFailed(label:Label got:Got expected:Expected) end
      end
   end

   Chain = {SRA.makeChain [bot l m h top] bot top}

   X = {RT.var x}
   Y = {RT.var y}
   Z = {RT.var z}

   AncestorProgram =
      [{RT.rule parent(alice bob) h nil}
       {RT.rule parent(bob carl) h nil}
       {RT.rule ancestor(X Y) m [{RT.body parent(X Y) l}]}
       {RT.rule ancestor(X Z) m [{RT.body parent(X Y) l}
                                 {RT.body ancestor(Y Z) l}]}]

   AncestorResult = {RT.saturate Chain AncestorProgram}
   AncestorIndexedResult = {RT.saturateIndexed Chain AncestorProgram}
   AncestorStore = AncestorResult.store
   AncestorIndexedStore = AncestorIndexedResult.store

   {AssertEq ancestor_alice_bob {RT.lookup Chain AncestorStore ancestor(alice bob)} m}
   {AssertEq ancestor_bob_carl {RT.lookup Chain AncestorStore ancestor(bob carl)} m}
   {AssertEq ancestor_alice_carl {RT.lookup Chain AncestorStore ancestor(alice carl)} m}
   {AssertEq ancestor_indexed_equiv
      {RT.storeEqual AncestorStore AncestorIndexedStore}
      true}

   RepeatedProgram =
      [{RT.rule pair(a a) h nil}
       {RT.rule pair(a b) h nil}
       {RT.rule same(X) m [{RT.body pair(X X) l}]}]
   RepeatedStore = {RT.saturate Chain RepeatedProgram}.store
   RepeatedIndexedStore = {RT.saturateIndexed Chain RepeatedProgram}.store

   {AssertEq repeated_same_a {RT.lookup Chain RepeatedStore same(a)} m}
   {AssertEq repeated_same_b {RT.lookup Chain RepeatedStore same(b)} bot}
   {AssertEq repeated_indexed_equiv
      {RT.storeEqual RepeatedStore RepeatedIndexedStore}
      true}

   ICProgram =
      [{RT.rule value(a) m nil}
       {RT.rule {RT.neg value(a)} h nil}]
   ICResult = {RT.saturateIC Chain ICProgram false}
   ICIndexedResult = {RT.saturateICIndexed Chain ICProgram false}
   ICStore = ICResult.store
   ICIndexedStore = ICIndexedResult.store

   {AssertEq lifted_false {RT.lookup Chain ICStore false} m}
   {AssertEq lifted_false_indexed {RT.lookup Chain ICIndexedStore false} m}
   {AssertEq lifted_ic_indexed_equiv {RT.storeEqual ICStore ICIndexedStore} true}

   RTChain = {SRA.makeChain [bot low high top] bot top}
   local C CycProgram CycStore CycIndexedStore in
      C = f(C)
      CycProgram =
         [{RT.rule source(C) high nil}
          {RT.rule seen(X) high [{RT.body source(X) low}]}]
      CycStore = {RT.saturate RTChain CycProgram}.store
      CycIndexedStore = {RT.saturateIndexed RTChain CycProgram}.store
      {AssertEq cyclic_source {RT.lookup RTChain CycStore source(C)} high}
      {AssertEq cyclic_seen {RT.lookup RTChain CycStore seen(C)} high}
      {AssertEq cyclic_indexed_equiv {RT.storeEqual CycStore CycIndexedStore} true}
   end

   {System.show testSRALifted(ok
                              ancestorRounds:AncestorResult.rounds
                              ancestorStore:AncestorStore
                              falseAnn:{RT.lookup Chain ICStore false})}
   {Application.exit 0}
end
