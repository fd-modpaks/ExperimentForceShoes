class UExperimentForceShoesState : UScriptGameInstanceSubsystem
{
    bool Enabled = false;
    int RefreshCount = 0;
    int ApplyCount = 0;
    int Trial = 0;
}

class UExperimentForceShoesInput : UScriptWorldSubsystem
{
    bool LoadedKey = false;
    FKey ToggleKey;

    UFUNCTION(BlueprintOverride)
    void Tick(float32 DeltaTime)
    {
        if (!LoadedKey)
        {
            DHConfigValues Settings = DHConfig::Get();
            ToggleKey = Settings.GetHotkey("ToggleShoes");
            LoadedKey = true;
            DHUtil::PrintOnce("EFS101.Load", "EFS101 ready");
        }
        if (!ToggleKey.IsValid() || !DHInput::WasPressed(ToggleKey))
            return;

        UExperimentForceShoesState State = UExperimentForceShoesState::Get();
        if (!IsValid(State))
            return;
        DHUtil::Print(f"EFS101 summary trial={State.Trial} apply={State.ApplyCount} refresh={State.RefreshCount}");
        State.Enabled = !State.Enabled;
        State.Trial++;
        State.ApplyCount = 0;
        State.RefreshCount = 0;
        DHUtil::Print(f"EFS101 toggle trial={State.Trial} enabled={State.Enabled}");
        if (State.Enabled)
            DHUtil::ShowToast(DHLocale::GetText("Shoes.On"), 2.5);
        else
            DHUtil::ShowToast(DHLocale::GetText("Shoes.Off"), 2.5);
    }
}

[Patch("A_HPerformer")]
class AExperimentForceShoesPerformer
{
    [Wrap("ApplyUndressForState01")]
    void ApplyUndressForState01_Hook(const F_DataHAnim&inout HAnimData, const FHM_DataAnimCard&inout LocalHCard)
    {
        UExperimentForceShoesState State = UExperimentForceShoesState::Get();
        if (IsValid(State))
        {
            State.ApplyCount++;
            if (State.ApplyCount <= 48)
                DHUtil::Print(f"EFS101 apply trial={State.Trial} enabled={State.Enabled} card={CardID} anim={AnimID} undress={HAnimData.UndressShoe} force={HAnimData.ForceDressShoe} leftDisabled={HAnimData.DisableLeftShoe} rightDisabled={HAnimData.DisableRightShoe}");
        }
        if (!IsValid(State) || !State.Enabled)
        {
            Original(HAnimData, LocalHCard);
            return;
        }

        F_DataHAnim Anim = HAnimData;
        Anim.UndressShoe = false;
        Anim.DisableLeftShoe = false;
        Anim.DisableRightShoe = false;
        Anim.ForceDressShoe = true;
        FHM_DataAnimCard Card = LocalHCard;
        for (int i = Card.Limitation.Num() - 1; i >= 0; --i)
        {
            if (Card.Limitation[i] == HM_EnumLimitation::HeelsDisabled)
                Card.Limitation.RemoveAt(i);
        }
        if (State.ApplyCount <= 48)
            DHUtil::Print(f"EFS101 override trial={State.Trial} card={CardID} undress={Anim.UndressShoe} force={Anim.ForceDressShoe} leftDisabled={Anim.DisableLeftShoe} rightDisabled={Anim.DisableRightShoe} limitsBefore={LocalHCard.Limitation.Num()} limitsAfter={Card.Limitation.Num()}");
        Original(Anim, Card);
        if (State.ApplyCount <= 48)
        {
            for (int i = 0; i < AnimInstanceList.Num(); ++i)
            {
                A_CharacterFemale Female = Cast<A_CharacterFemale>(AnimInstanceList[i]);
                if (!IsValid(Female)) continue;
                U_AC_Suit Suit = Female.GetSuitCom();
                if (!IsValid(Suit)) continue;
                DHUtil::Print(f"EFS101 afterApply trial={State.Trial} card={CardID} anim={AnimID} role={int(Suit.character)} outfit={Suit.CurrentSuitID} shoe={Suit.DIYState.ShoeID} displayed={int(Suit.DataDressState.ShoeState)}");
            }
        }
    }
}

[Patch("U_AC_Suit")]
class UExperimentForceShoesRefreshLog
{
    [Inject("RefreshSuitState", at = "after")]
    void TraceRefresh(const F_DataSuit&inout In_Suit, const F_DataDressState&inout In_State)
    {
        UExperimentForceShoesState State = UExperimentForceShoesState::Get();
        if (!IsValid(State)) return;
        State.RefreshCount++;
        if (State.RefreshCount <= 96)
            DHUtil::Print(f"EFS101 refresh trial={State.Trial} enabled={State.Enabled} role={int(character)} outfit={CurrentSuitID} shoe={DIYState.ShoeID} requested={int(In_State.ShoeState)} displayed={int(DataDressState.ShoeState)}");
    }
}
