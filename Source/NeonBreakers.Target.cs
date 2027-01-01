using UnrealBuildTool;

public class NeonBreakersTarget : TargetRules
{
    public NeonBreakersTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Game;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        ExtraModuleNames.Add("NeonBreakers");
    }
}
