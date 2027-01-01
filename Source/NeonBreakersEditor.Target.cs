using UnrealBuildTool;

public class NeonBreakersEditorTarget : TargetRules
{
    public NeonBreakersEditorTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        ExtraModuleNames.Add("NeonBreakers");
    }
}
