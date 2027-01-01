#pragma once

// NEON BREAKERS – GDD-Datenbasis für den UE5/C++-Kern (header-only, C++17).
// Spiegel der Godot-Daten (Godot/roster.gd, Godot/royale.gd) für den späteren
// Dedicated-Server/UE5-Pfad; kompiliert ohne Unreal-Header.

#include <cstddef>
#include <string_view>

namespace Neon
{
inline constexpr int TickRate = 60;
inline constexpr int MaxFighters = 12;
inline constexpr int MaxTeamSize = 3;

// --- Guard / Parry / Block ---
inline constexpr int GuardMax = 100;
inline constexpr int GuardLightDamage = 12;
inline constexpr int GuardHeavyDamage = 30;
inline constexpr float GuardRegenPerSecond = 25.0f;
inline constexpr float GuardRegenDelay = 1.5f;
inline constexpr int GuardBreakFrames = 36;
inline constexpr int ParryWindowFrames = 4;
inline constexpr int ParryLockoutFrames = 24;
inline constexpr int ParryCounterWindowFrames = 13;
inline constexpr int ParryCounterRecoveryFrames = 24;
inline constexpr float BlockConeDot = 0.34f;

// --- Flow ---
inline constexpr int FlowMax = 100;
inline constexpr int DashCost = 20;
inline constexpr int DashCancelCost = 25;
inline constexpr int BlockCancelCost = 20;
inline constexpr int FlowLightHit = 4;
inline constexpr int FlowHeavyHit = 8;
inline constexpr int FlowParryBonus = 12;

// --- Blutrausch / Bounty / Relay ---
inline constexpr int BlutrauschMaxStacks = 5;
inline constexpr int BlutrauschDamagePercentPerStack = 2;
inline constexpr int BlutrauschFlowPercentPerStack = 2;
inline constexpr int BlutrauschHealOnKO = 120;
inline constexpr int BlutrauschAllyHealOnKO = 60;
inline constexpr int BountyThresholdKills = 3;
inline constexpr int BountyExtraHeal = 100;
inline constexpr int BountyExtraStacks = 1;
inline constexpr int RelayFlowCost = 20;
inline constexpr int RelayMaxPerCombo = 1;
inline constexpr int JuggleBudgetMax = 100;
inline constexpr int JuggleCostLauncher = 25;
inline constexpr int JuggleCostAirLight = 15;
inline constexpr int JuggleCostRelay = 20;

// --- Team / Wiederbelebung ---
inline constexpr float DownedBleedSeconds = 25.0f;
inline constexpr float ReviveSeconds = 5.0f;
inline constexpr int ReviveHP = 300;
inline constexpr int ReviveFlow = 40;
inline constexpr float ReviveInvulnSeconds = 1.0f;
inline constexpr int RescueDamagePerHalfSecond = 150;
inline constexpr float RescueMaxSecondsSaved = 2.0f;
inline constexpr float ReviveMinSeconds = 1.0f;

struct SpecialDef
{
    const char* Name;
    const char* Kind;
    int Cost;
    int CooldownFrames;
    int Damage;
};

struct OverdriveDef
{
    const char* Name;
    int Ticks;
    const char* Finisher;
    int FinisherDamage;
};

struct CharacterDef
{
    const char* Name;
    const char* Passive;
    SpecialDef Specials[3];
    OverdriveDef Overdrive;
};

inline constexpr CharacterDef Characters[] = {
    {"Kai", "Rhythmus",
     {{"Slipstream", "slip_strike", 20, 360, 85},
      {"Volt Upper", "strike", 25, 480, 105},
      {"Corner Rush", "rush", 30, 600, 150}},
     {"Redline District", 480, "Redline Finish", 180}},
    {"Mora", "Gegengewicht",
     {{"Chain Snare", "chain_pull", 25, 540, 65},
      {"Concrete Embrace", "grab", 30, 660, 145},
      {"Anchor Drop", "aoe", 25, 480, 110}},
     {"Iron Cathedral", 360, "Iron Cathedral", 220}},
    {"Yuna", "Hoehenrausch",
     {{"Rising Heel", "strike", 25, 480, 80},
      {"Comet Step", "slip_strike", 20, 420, 100},
      {"Orbit Break", "aoe", 30, 600, 90}},
     {"Falling Constellation", 480, "Falling Constellation", 260}},
    {"Jinx", "Taktbruch",
     {{"False Start", "feint", 15, 360, 0},
      {"Rubberneck", "high_evade", 25, 480, 95},
      {"Wrong Way", "roll_kick", 30, 600, 120}},
     {"Broken Panel", 480, "Broken Panel", 200}},
    {"Ren", "Klarer Blick",
     {{"Palm Reversal", "stance", 25, 540, 110},
      {"Fault Line", "strike", 20, 420, 85},
      {"Bodyguard", "guard_step", 30, 720, 0}},
     {"Silent Frame", 360, "Silent Frame", 240}},
};

inline constexpr std::size_t CharacterCount = sizeof(Characters) / sizeof(Characters[0]);

struct WeaponDef
{
    const char* Id;
    const char* ShortName;
    int Durability;
    int LightDamage;
    int HeavyDamage;
    int FinisherDamage;
    float Knockback;
    float GuardMultiplier;
    float Reach;
    float Speed;
};

inline constexpr WeaponDef Weapons[] = {
    {"bat", "E-Schlaeger", 10, 60, 130, 220, 5.0f, 1.0f, 2.45f, 1.0f},
    {"knuckles", "Titan-Ringe", 14, 50, 100, 185, 0.0f, 1.4f, 1.9f, 1.0f},
    {"pipe", "Hydraulik-Rohr", 8, 70, 145, 205, 0.0f, 1.0f, 2.35f, 1.0f},
    {"sign", "Verkehrsschild", 10, 55, 115, 195, 0.0f, 1.0f, 2.4f, 1.0f},
    {"lamp", "Laternen-Pfahl", 6, 85, 165, 240, 0.0f, 1.0f, 3.1f, 0.88f},
};

inline constexpr std::size_t WeaponCount = sizeof(Weapons) / sizeof(Weapons[0]);

struct BuffDef
{
    const char* Id;
    const char* Name;
    float Duration;
    const char* Effect;
};

inline constexpr BuffDef Buffs[] = {
    {"adrenalin", "Adrenalin-Drink", 20.0f, "+25% Flow-Gewinn aus Treffern"},
    {"ghost", "Ghost Steps", 20.0f, "Erster Dash alle 5s kostet 10 weniger Flow"},
    {"iron", "Iron Skin", 15.0f, "-15% HP-Schaden, kein Guard-Schaden"},
    {"magnet", "Magnet-Aura", 30.0f, "Zieht freie Items im Radius von 6m an"},
};

inline constexpr std::size_t BuffCount = sizeof(Buffs) / sizeof(Buffs[0]);
inline constexpr int MaxActiveBuffs = 1;

struct StormPhase
{
    float Wait;
    float Shrink;
    float Radius;
    float DPS;
};

inline constexpr float StormStartRadius = 20.0f;
inline constexpr StormPhase StormPhases[] = {
    {25.0f, 20.0f, 15.0f, 10.0f},
    {20.0f, 15.0f, 10.5f, 20.0f},
    {18.0f, 12.0f, 6.5f, 40.0f},
    {15.0f, 10.0f, 3.0f, 80.0f},
    {12.0f, 10.0f, 0.8f, 150.0f},
};

inline constexpr std::size_t StormPhaseCount = sizeof(StormPhases) / sizeof(StormPhases[0]);

constexpr const CharacterDef* FindCharacter(std::string_view Name)
{
    for (const CharacterDef& Character : Characters)
    {
        if (Name == Character.Name) return &Character;
    }
    return nullptr;
}

constexpr const WeaponDef* FindWeapon(std::string_view Id)
{
    for (const WeaponDef& Weapon : Weapons)
    {
        if (Id == Weapon.Id) return &Weapon;
    }
    return nullptr;
}

constexpr const BuffDef* FindBuff(std::string_view Id)
{
    for (const BuffDef& Buff : Buffs)
    {
        if (Id == Buff.Id) return &Buff;
    }
    return nullptr;
}

constexpr int TotalSpecialCount()
{
    int Count = 0;
    for (const CharacterDef& Character : Characters)
    {
        Count += static_cast<int>(sizeof(Character.Specials) / sizeof(Character.Specials[0]));
    }
    return Count;
}

// Schadensskalierung ab dem zweiten Treffer: 90/80/70, dann -5 Prozentpunkte bis min. 30%.
constexpr int ComboScalePercent(int ComboHits)
{
    if (ComboHits < 3) return 100 - ComboHits * 10;
    const int Scale = 70 - (ComboHits - 3) * 5;
    return Scale < 30 ? 30 : Scale;
}

// Blutrausch-Schadensfaktor in Prozent (100 = unverändert).
constexpr int BlutrauschDamagePercent(int Stacks)
{
    const int Capped = Stacks > BlutrauschMaxStacks ? BlutrauschMaxStacks : (Stacks < 0 ? 0 : Stacks);
    return 100 + Capped * BlutrauschDamagePercentPerStack;
}
} // namespace Neon
