#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "CombatLab.h"
#include "CombatLabComponent.generated.h"

// Blueprint-/Netzwerk-fähige Eingabe für den C++-Kampfkern.
UENUM(BlueprintType)
enum class ENeonCombatInput : uint8
{
	None,
	Light,
	Heavy,
	Launch,
	Dash
};

// Kapselt Neon::CombatLab als UActorComponent mit festem 60-Hz-Schritt.
// Kontakt (Contact) kommt aus der Trefferabfrage des Hosts/Pawns (z. B. Sweep).
UCLASS(ClassGroup = (Neon), meta = (BlueprintSpawnableComponent))
class NEONBREAKERS_API UCombatLabComponent : public UActorComponent
{
	GENERATED_BODY()

public:
	UCombatLabComponent();

	virtual void TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;

	UFUNCTION(BlueprintCallable, Category = "Neon|Combat")
	void ApplyInput(ENeonCombatInput NewInput);

	UFUNCTION(BlueprintCallable, Category = "Neon|Combat")
	void SetContact(bool bInContact) { bContact = bInContact; }

	UFUNCTION(BlueprintCallable, Category = "Neon|Combat")
	void ResetLab();

	UFUNCTION(BlueprintPure, Category = "Neon|Combat")
	int32 GetTickRate() const { return Neon::CombatLab::TickRate; }

	UPROPERTY(BlueprintReadOnly, Category = "Neon|Combat")
	int32 DummyHP = 1000;

	UPROPERTY(BlueprintReadOnly, Category = "Neon|Combat")
	int32 Flow = 100;

	UPROPERTY(BlueprintReadOnly, Category = "Neon|Combat")
	int32 Combo = 0;

	UPROPERTY(BlueprintReadOnly, Category = "Neon|Combat")
	int32 Frame = 0;

	UPROPERTY(BlueprintReadOnly, Category = "Neon|Combat")
	int32 Freeze = 0;

	UPROPERTY(BlueprintReadOnly, Category = "Neon|Combat")
	bool bAirborne = false;

	UPROPERTY(BlueprintReadOnly, Category = "Neon|Combat")
	FString CurrentMove = TEXT("Idle");

	UPROPERTY(EditAnywhere, Category = "Neon|Combat")
	int32 MaxSubStepsPerTick = 8;

private:
	Neon::CombatLab Lab;
	Neon::Input PendingInput = Neon::Input::None;
	bool bContact = false;
	float Accumulator = 0.0f;

	void SyncState();
};
