#pragma once

namespace Neon
{
enum class Move { Idle, Jab, Cross, Launcher, AirLight, Heavy, Dash };
enum class Input { None, Light, Heavy, Launch, Dash };

struct Timing
{
    int Startup, Active, Recovery, Damage, Stop;
};

constexpr Timing Frames(Move MoveId)
{
    switch (MoveId)
    {
        case Move::Jab: return {7, 3, 14, 45, 2};
        case Move::Cross: return {9, 3, 17, 55, 2};
        case Move::Launcher: return {18, 3, 27, 75, 4};
        case Move::AirLight: return {8, 3, 15, 40, 2};
        case Move::Heavy: return {20, 4, 28, 120, 4};
        case Move::Dash: return {0, 0, 24, 0, 0};
        default: return {};
    }
}

struct CombatLab
{
    static constexpr int TickRate = 60;
    Move Current = Move::Idle;
    int Frame = 0;
    int Freeze = 0;
    int Flow = 100;
    int DummyHP = 1000;
    int Combo = 0;
    bool Airborne = false;

    // Contact comes from the host's current tick overlap query.
    void Tick(Input Command, bool Contact)
    {
        if (Command != Input::None)
        {
            Buffered = Command;
            BufferFrames = 6;
        }
        if (Freeze > 0)
        {
            --Freeze;
            return;
        }

        if (BufferFrames > 0)
        {
            if (TryStart()) BufferFrames = 0;
            else --BufferFrames;
        }
        if (Current == Move::Idle) return;

        const Timing Data = Frames(Current);
        ++Frame;
        if (!Confirmed && Contact && Frame > Data.Startup &&
            Frame <= Data.Startup + Data.Active)
        {
            Confirmed = true;
            const int Scale = Combo < 3 ? 100 - Combo * 10 : 70 - (Combo - 3) * 5;
            const int Damage = Data.Damage * (Scale < 30 ? 30 : Scale) / 100;
            DummyHP = DummyHP > Damage ? DummyHP - Damage : 0;
            ++Combo;
            Flow += Data.Stop == 4 ? 8 : 4;
            if (Flow > 100) Flow = 100;
            Freeze = Data.Stop;
            if (Current == Move::Launcher) Airborne = true;
        }

        if (Frame >= Data.Startup + Data.Active + Data.Recovery)
        {
            Start(Move::Idle);
            Airborne = false;
            Combo = 0;
        }
    }

private:
    Input Buffered = Input::None;
    int BufferFrames = 0;
    bool Confirmed = false;

    void Start(Move Next)
    {
        Current = Next;
        Frame = 0;
        Confirmed = false;
    }

    bool TryStart()
    {
        const bool LightCancel = Confirmed &&
            (Current == Move::Jab || Current == Move::Cross || Current == Move::AirLight);
        if (Buffered == Input::Dash && (Current == Move::Idle || LightCancel))
        {
            const int Cost = LightCancel ? 25 : 20;
            if (Flow < Cost) return false;
            Flow -= Cost;
            Airborne = false;
            Combo = 0;
            Start(Move::Dash);
            return true;
        }

        if (Current == Move::Idle)
        {
            switch (Buffered)
            {
                case Input::Light: Start(Move::Jab); return true;
                case Input::Heavy: Start(Move::Heavy); return true;
                case Input::Launch: Start(Move::Launcher); return true;
                default: return false;
            }
        }
        if (!Confirmed) return false;
        if (Current == Move::Jab && Buffered == Input::Light) Start(Move::Cross);
        else if (Current == Move::Cross && Buffered == Input::Launch) Start(Move::Launcher);
        else if (Current == Move::Launcher && Buffered == Input::Light) Start(Move::AirLight);
        else return false;
        return true;
    }
};
}
