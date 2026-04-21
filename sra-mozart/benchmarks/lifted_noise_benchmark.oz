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

   fun {Length Xs}
      case Xs of nil then 0
      [] _|Rest then 1+{Length Rest}
      end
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

   B = {SRA.makeChain [bot l m h top] bot top}
   X = {RT.var x}
   Y = {RT.var y}
   Z = {RT.var z}

   ChainSize = 10
   NoiseSize = 200

   Rules =
      [{RT.rule ancestor(X Y) m [{RT.body parent(X Y) l}]}
       {RT.rule ancestor(X Z) m [{RT.body parent(X Y) l}
                                 {RT.body ancestor(Y Z) l}]}]

   Program = {Append {Append {ParentFacts 1 ChainSize} {NoiseFacts 1 NoiseSize}} Rules}

   Naive = {RT.saturate B Program}
   Indexed = {RT.saturateIndexed B Program}

   NaiveLoad = {RT.candidateLoad Program Naive.store false}
   IndexedLoad = {RT.candidateLoad Program Indexed.store true}
in
   {System.show benchmark(name:lifted_noise
                          chainSize:ChainSize
                          noiseFacts:NoiseSize
                          facts:{Length Naive.store}
                          naiveRounds:Naive.rounds
                          indexedRounds:Indexed.rounds
                          sameStore:{RT.storeEqual Naive.store Indexed.store}
                          naiveCandidateLoad:NaiveLoad
                          indexedCandidateLoad:IndexedLoad)}
   {Application.exit 0}
end
