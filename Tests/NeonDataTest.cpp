#include "NeonData.h"
#include <cassert>
#include <iostream>

using namespace Neon;

int main()
{
    static_assert(CharacterCount == 5, "Roster must contain five fighters");
    static_assert(WeaponCount == 5, "Five weapons required");
    static_assert(BuffCount == 4, "Four map buffs required");
    static_assert(StormPhaseCount == 5, "Five storm phases required");
    static_assert(MaxFighters == 12, "Twelve fighters per match");

    assert(TotalSpecialCount() == 15);
    for (const CharacterDef& Character : Characters)
    {
        assert(FindCharacter(Character.Name) == &Character);
        assert(Character.Overdrive.Ticks % 60 == 0);
        assert(Character.Overdrive.FinisherDamage > 0);
        for (const SpecialDef& Special : Character.Specials)
        {
            assert(Special.Cost >= 15 && Special.Cost <= 30);
            assert(Special.CooldownFrames % 60 == 0);
            assert(Special.Damage >= 0);
        }
    }

    const CharacterDef* Kai = FindCharacter("Kai");
    const CharacterDef* Mora = FindCharacter("Mora");
    const CharacterDef* Yuna = FindCharacter("Yuna");
    const CharacterDef* Jinx = FindCharacter("Jinx");
    const CharacterDef* Ren = FindCharacter("Ren");
    assert(Kai && Mora && Yuna && Jinx && Ren);
    assert(std::string_view(Kai->Specials[1].Name) == "Volt Upper");
    assert(std::string_view(Mora->Specials[1].Kind) == "grab");
    assert(std::string_view(Yuna->Overdrive.Finisher) == "Falling Constellation");
    assert(std::string_view(Jinx->Specials[2].Kind) == "roll_kick");
    assert(std::string_view(Ren->Overdrive.Finisher) == "Silent Frame");

    const WeaponDef* Bat = FindWeapon("bat");
    const WeaponDef* Knuckles = FindWeapon("knuckles");
    const WeaponDef* Sign = FindWeapon("sign");
    const WeaponDef* Lamp = FindWeapon("lamp");
    assert(Bat && Knuckles && Sign && Lamp);
    assert(Bat->Durability == 10 && Bat->Knockback == 5.0f);
    assert(Knuckles->GuardMultiplier == 1.4f);
    assert(Sign->Durability == 10 && Sign->Reach == 2.4f);
    assert(Lamp->Durability == 6 && Lamp->Speed == 0.88f);
    assert(Lamp->Reach > Bat->Reach);

    assert(FindBuff("adrenalin")->Duration == 20.0f);
    assert(FindBuff("ghost")->Duration == 20.0f);
    assert(FindBuff("iron")->Duration == 15.0f);
    assert(FindBuff("magnet")->Duration == 30.0f);
    assert(MaxActiveBuffs == 1);

    for (std::size_t i = 1; i < StormPhaseCount; ++i)
    {
        assert(StormPhases[i].Radius < StormPhases[i - 1].Radius);
        assert(StormPhases[i].DPS > StormPhases[i - 1].DPS);
    }
    assert(StormPhases[0].Radius < StormStartRadius);

    assert(GuardMax == 100 && GuardLightDamage == 12 && GuardHeavyDamage == 30);
    assert(GuardBreakFrames == 36 && ParryWindowFrames == 4 && ParryLockoutFrames == 24);
    assert(BlockConeDot > 0.33f && BlockConeDot < 0.35f);
    assert(FlowMax == 100 && DashCost == 20 && DashCancelCost == 25);
    assert(FlowParryBonus == 12);
    assert(BlutrauschMaxStacks == 5 && BlutrauschHealOnKO == 120);
    assert(BountyThresholdKills == 3 && BountyExtraHeal == 100 && BountyExtraStacks == 1);
    assert(RelayFlowCost == 20 && RelayMaxPerCombo == 1);
    assert(ReviveHP == 300 && ReviveFlow == 40);
    assert(RescueDamagePerHalfSecond == 150 && RescueMaxSecondsSaved == 2.0f);

    assert(ComboScalePercent(0) == 100);
    assert(ComboScalePercent(1) == 90);
    assert(ComboScalePercent(2) == 80);
    assert(ComboScalePercent(3) == 70);
    assert(ComboScalePercent(10) == 35);
    assert(ComboScalePercent(20) == 30);
    assert(BlutrauschDamagePercent(0) == 100);
    assert(BlutrauschDamagePercent(1) == 102);
    assert(BlutrauschDamagePercent(5) == 110);
    assert(BlutrauschDamagePercent(9) == 110);

    std::cout << "NeonData: checks passed\n";
}
