#include "CombatLabComponent.h"

UCombatLabComponent::UCombatLabComponent()
{
	PrimaryComponentTick.bCanEverTick = true;
}

void UCombatLabComponent::ApplyInput(ENeonCombatInput NewInput)
{
	switch (NewInput)
	{
	case ENeonCombatInput::Light: PendingInput = Neon::Input::Light; break;
	case ENeonCombatInput::Heavy: PendingInput = Neon::Input::Heavy; break;
	case ENeonCombatInput::Launch: PendingInput = Neon::Input::Launch; break;
	case ENeonCombatInput::Dash: PendingInput = Neon::Input::Dash; break;
	default: PendingInput = Neon::Input::None; break;
	}
}

void UCombatLabComponent::ResetLab()
{
	Lab = Neon::CombatLab();
	PendingInput = Neon::Input::None;
	Accumulator = 0.0f;
	SyncState();
}

void UCombatLabComponent::TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
	Super::TickComponent(DeltaTime, TickType, ThisTickFunction);

	const float FixedStep = 1.0f / static_cast<float>(Neon::CombatLab::TickRate);
	Accumulator += DeltaTime;
	int32 Steps = 0;
	while (Accumulator >= FixedStep && Steps < FMath::Max(1, MaxSubStepsPerTick))
	{
		Accumulator -= FixedStep;
		++Steps;
		const Neon::Input Command = PendingInput;
		PendingInput = Neon::Input::None;
		Lab.Tick(Command, bContact);
	}
	if (Steps >= FMath::Max(1, MaxSubStepsPerTick))
	{
		Accumulator = 0.0f;
	}
	SyncState();
}

void UCombatLabComponent::SyncState()
{
	DummyHP = Lab.DummyHP;
	Flow = Lab.Flow;
	Combo = Lab.Combo;
	Frame = Lab.Frame;
	Freeze = Lab.Freeze;
	bAirborne = Lab.Airborne;
	switch (Lab.Current)
	{
	case Neon::Move::Jab: CurrentMove = TEXT("Jab"); break;
	case Neon::Move::Cross: CurrentMove = TEXT("Cross"); break;
	case Neon::Move::Launcher: CurrentMove = TEXT("Launcher"); break;
	case Neon::Move::AirLight: CurrentMove = TEXT("AirLight"); break;
	case Neon::Move::Heavy: CurrentMove = TEXT("Heavy"); break;
	case Neon::Move::Dash: CurrentMove = TEXT("Dash"); break;
	default: CurrentMove = TEXT("Idle"); break;
	}
}
