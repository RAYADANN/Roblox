# perf-v3 28.11: CollisionFidelity → Box (Edit, ReplicatedStorage.Assets)
810 MeshPart, у всех было `Default`; у всех CanCollide = CanQuery = CanTouch = false (декор/превью, физики нет).
Knives 32, KnifeSkins 519, VictoryStage_A 101, VictoryStage_B 53, VictoryStage 101, KnifeFx 4.
Откат (command bar, Edit):
for _, d in game.ReplicatedStorage.Assets:GetDescendants() do
  if d:IsA("MeshPart") and not d.CanCollide and not d.CanQuery and not d.CanTouch then d.CollisionFidelity = Enum.CollisionFidelity.Default end
end
