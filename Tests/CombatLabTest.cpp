#include "CombatLab.h"
#include <cassert>
#include <iostream>

using namespace Neon;

static void Advance(CombatLab& Lab, int Ticks, bool Contact)
{
    for (int Tick = 0; Tick < Ticks; ++Tick) Lab.Tick(Input::None, Contact);
}

int main()
{
    CombatLab Lab;
    Lab.Tick(Input::Light, true);
    Advance(Lab, 6, true);
    assert(Lab.DummyHP == 1000);
    Lab.Tick(Input::None, true);
    assert(Lab.DummyHP == 955 && Lab.Freeze == 2);
    Lab.Tick(Input::Light, true);
    Lab.Tick(Input::None, true);
    assert(Lab.Frame == 8 && Lab.Freeze == 0);
    Advance(Lab, 10, true);
    assert(Lab.Current == Move::Cross && Lab.DummyHP == 906);
    Advance(Lab, 2, true);
    Lab.Tick(Input::Launch, true);
    Advance(Lab, 18, true);
    assert(Lab.Airborne && Lab.DummyHP == 846);
    Advance(Lab, 4, true);
    Lab.Tick(Input::Light, true);
    Advance(Lab, 8, true);
    assert(Lab.Current == Move::AirLight && Lab.DummyHP == 818);
    Advance(Lab, 2, true);
    Lab.Tick(Input::Dash, true);
    assert(Lab.Current == Move::Dash && Lab.Flow == 75);

    CombatLab Whiff;
    Whiff.Tick(Input::Heavy, false);
    Advance(Whiff, 23, false);
    Whiff.Tick(Input::Dash, false);
    assert(Whiff.Current == Move::Heavy && Whiff.Flow == 100);
    Advance(Whiff, 26, false);
    assert(Whiff.Current == Move::Heavy && Whiff.Frame == 51);
    Whiff.Tick(Input::None, false);
    assert(Whiff.Current == Move::Idle && Whiff.DummyHP == 1000);

    CombatLab Unaffordable;
    Unaffordable.Flow = 5;
    Unaffordable.Tick(Input::Light, true);
    Advance(Unaffordable, 9, true);
    Unaffordable.Tick(Input::Dash, true);
    assert(Unaffordable.Current == Move::Jab && Unaffordable.Flow == 9);
    std::cout << "CombatLab: checks passed\n";
}
