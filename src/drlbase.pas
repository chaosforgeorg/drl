{$INCLUDE drl.inc}
{
 ----------------------------------------------------
Copyright (c) 2002-2025 by Kornel Kisielewicz
----------------------------------------------------
}
unit drlbase;
interface

uses vapp, vnode, vutil, vuid, vio, viotypes, vrltools, vlua, vioevent, vstoreinterface, vrandom, vrlapp,
     dflevel, dfdata, dfhof, dfplayer, dfitem, drlhooks, drllua, drlcommand, drlkeybindings, drlmodule, drlgamedata, drlconfig, drlconfiguration, drlio;

// Where a fire command takes its target from.
type TFireTarget = ( FireManual, FireAuto, FireMouse );

type TDRLSession = class;
     PDRLSession = ^TDRLSession;

// TTargeting
//
// Architectural boundary: owns target-selection history and calculations for
// one session. It may inspect that session's current level, but owns neither.
type TTargeting = class
  constructor Create( aSession : TDRLSession );
  procedure Clear;
  procedure ClearPosition;
  procedure Update( aRange : Integer );
  procedure OnTarget( aTarget : TCoord2D; aMove : Boolean );
  destructor Destroy; override;
private
  FSession : TDRLSession;
  FList    : TAutoTarget;
  FLastUID : TUID;
  FLastPos : TCoord2D;
public
  property List : TAutoTarget read FList;
end;

type TDRLSessionResult = ( DSR_Quit, DSR_Played, DSR_ReloadData );

// Versions read from a save that stopped loading at a version check; empty
// otherwise. The main menu shows them to explain a refused save.
type TSaveVersions = record
  Engine    : AnsiString;
  Module    : AnsiString;
  ModString : AnsiString;
end;

// TDRLSession
//
// Architectural boundary: owns one playthrough, including player and level
// state, targeting, gameplay input, progression, and the save payload. Module
// and data-generation policy belongs to TDRLRuntime.
type TDRLSession = class(TVObject)
       // aUserConfig and aLuaConfig are borrowed from the runtime and outlive the Session.
       constructor Create( aRuntime : TRLRuntime; aIO : TDRLIO; aUserConfig : TDRLConfiguration; aLuaConfig : TDRLConfig; aModules : TDRLModules;
         aStore : TStoreInterface; aData : TGameData; const aPaths : TGamePaths );
       procedure InitializeLevel;
       // Starts a directional run with the player's run-over-items setting.
       procedure StartRun( aDir : TDirection );
       // Name every new character takes: --name, else the always_name
       // setting; empty when the player names the character.
       function FixedPlayerName : AnsiString;
       // Ends the Session at the main menu and reloads the data with aModuleID
       // as the core module.
       procedure RequestRestart( const aModuleID : AnsiString );
       procedure EnterLevel( aLevel : TLevel );
       procedure ResetLevel;
       procedure Reset;
       procedure Reconfigure;
       procedure SetSessionHooks( aSessionHooks : TFlags );
       class procedure RegisterLuaAPI( aLua : TLua; aActive : PDRLSession );
       function LoadSaveFile : Boolean;
       procedure WriteSaveFile( aCrash : Boolean );
       function SaveExists : Boolean;
       function Action( aInput : TInputKey ) : Boolean;
       function Run( aShowIntro : Boolean ) : TDRLSessionResult;
       destructor Destroy; override;
       procedure SetState( aNewState : TDRLState );
       procedure WinGame;
       procedure ExitLevel( aFade : Boolean; aFadeTime : Single );
       procedure ClearPlayerView( aView : TIOLayer );
       procedure OpenJHCPage;
       function HandleUnloadCommand( aItem : TItem ) : Boolean;
       procedure QueueCommand( const aCommand : TCommand );
       function HandleCommand( aCommand : TCommand ) : Boolean;
       function HandleActionCommand( aInput : TInputKey ) : Boolean;
       function HandleActionCommand( aTarget : TCoord2D; aFlag : Byte ) : Boolean;
       function HandleMoveCommand( aInput : TInputKey; aAlt : Boolean ) : Boolean;
       function HandleFireCommand( aAlt : Boolean; aTarget : TFireTarget ) : Boolean;
       // Pad fire with a melee weapon attacks the stick direction or an adjacent auto-target.
       function HandlePadFireCommand( aAlt : Boolean ) : Boolean;
       function HandleUsableCommand( aItem : TItem ) : Boolean;
       function HandleSwapWeaponCommand : Boolean;
       function HandlePickupCommand( aAlt : Boolean ) : Boolean;
       procedure ResetAutoTarget;
     private
       procedure CallHook( aHook : Byte; const aParams : array of Const );
       procedure ShowEnding;
       procedure FinishGame;
       procedure RecordResult;
       function GenerateMemorial : TIOStringArray;
       procedure SetLevel( aLevel : TLevel );
       procedure SetPlayer( aPlayer : TPlayer );
       procedure ReleaseLevel;
       procedure ReleasePlayer;
       procedure PostRegenerateLevel;
       procedure LevelUpPlayer;
       procedure PlayerPreAction;
       procedure ChoosePlayerTrait;
       procedure ApplyOutcome;
       function ContinuePlaying : Boolean;
       procedure Apply( aResult : TMenuResult );
       procedure HardQuit;
       procedure HandlePlayerViewSwap;
       function HandleMouseEvent( aEvent : TIOEvent ) : Boolean;
       function HandleKeyEvent( aEvent : TIOEvent ) : Boolean;
       function HandlePadMovement( aPressed : Boolean ) : Boolean;
       function HandlePadEvent( aEvent : TIOEvent ) : Boolean;
       function MoveTargetEvent( aCoord : TCoord2D ) : Boolean;
       procedure AdvanceTime;
       procedure PreAction;
       procedure LeaveLevel;
       procedure CreatePlayer( aResult : TMenuResult );
       function PrepareGameSeed( aRequestedSeed : Cardinal ) : Cardinal;
       function SeedHUDText : AnsiString;
       procedure RegisterChallengeRuntimes;
       function GetGameRNG : TRNG;
       function GetState : TDRLState;
       function GetGameWon : Boolean;
     private
       FStatus          : TRunStatus;
       FLevel           : TLevel;
       FPlayer          : TPlayer;
       FUIDStore        : TUIDStore;
       FContext         : TNodeContext;
       FLastInputTime   : QWord;
       FTargeting       : TTargeting;
       FPlayerView      : TIOLayer;
       FQueueCommand    : TCommand;
       FMemorial        : TPagedReport;
       FPadMoveActive   : Boolean;
       FPadMoveNext     : QWord;
       FLastFrameTime   : DWord;
       FStore           : TStoreInterface;
       FPadMoved        : Boolean;
       FModules         : TDRLModules;

       FChallengeHooks  : TFlags;
       FSChallengeHooks : TFlags;
       FSessionHooks    : TFlags;

       FDifficulty      : Byte;
       FChallenge       : AnsiString;
       FSChallenge      : AnsiString;
       FArchAngel       : Boolean;
       FReloadData      : Boolean;
       // Set by the hard quit command: the process ends instead of returning
       // to the main menu.
       FHardQuit        : Boolean;
       // A player action raised and was reported; another before time next
       // advances in play propagates instead.
       FActionFailed    : Boolean;
       FSaveMismatch    : TSaveVersions;
       // Set by game.save_and_quit( true ) at the demo's end: the save is also kept
       // as savedemo, and the store page opens once it is written.
       FOpenStore       : Boolean;
       FRestartModule   : AnsiString;
       FCrashSave       : Boolean;
       FData            : TGameData;
       FGameSeed        : Cardinal;
       FSeededGame      : Boolean;
       FRuntime         : TRLRuntime;
       FIO              : TDRLIO; // Borrowed from the runtime, which outlives the Session.
       FUserConfig      : TDRLConfiguration; // Borrowed from the runtime.
       FLuaConfig       : TDRLConfig;        // Borrowed from the runtime; runs Keytable keys.
       FPaths           : TGamePaths;
     public
       property GameWon : Boolean read GetGameWon;
       property Difficulty : Byte read FDifficulty;
       property Challenge  : Ansistring read FChallenge;
       property SChallenge : Ansistring read FSChallenge;

       property Data : TGameData read FData;
       property Context : TNodeContext read FContext;
       property UIDs : TUIDStore read FUIDStore;
       property Store : TStoreInterface read FStore;
       property UserConfig : TDRLConfiguration read FUserConfig;
       property SaveMismatch : TSaveVersions read FSaveMismatch;
       // Core module to reload the data with once the Session ends; empty for none.
       property RestartModule : AnsiString read FRestartModule;
       property Modules : TDRLModules read FModules;
       property Level : TLevel read FLevel;
       property Player : TPlayer read FPlayer;
       property State : TDRLState read GetState;
       property RunStatus : TRunStatus read FStatus;
       property Targeting : TTargeting read FTargeting;
       property GameSeed : Cardinal read FGameSeed;
       property SeededGame : Boolean read FSeededGame;
       property DataReloadRequired : Boolean read FReloadData;
       property GameRNG : TRNG read GetGameRNG;
       property Paths : TGamePaths read FPaths;
     end;


implementation

uses {$IFDEF WINDOWS}windows,{$ELSE}unix,{$ENDIF} classes, sysutils, zstream,
     vbindings, vdebug, vstream, vtig, vlualibrary, vluagamestack,
     dfmap, dfbeing, drlgfxio, drlplayerview, drlingamemenuview, drlhelpview, drlassemblyview, drlpagedview, drlrankupview, drlmainmenuview, drlhudviews, drlmessagesview, drlapplication, drlcontrollerbindings;

const PAD_REPEAT_START = 400;
      PAD_REPEAT       = 100;

constructor TTargeting.Create( aSession : TDRLSession );
begin
  FSession := aSession;
  FList    := TAutoTarget.Create( NewCoord2D(0,0) );
end;

procedure TTargeting.Clear;
begin
  FList.Clear( NewCoord2D(0,0) );
  FLastPos.Create(0,0);
  FLastUID := 0;
end;

procedure TTargeting.ClearPosition;
begin
  FLastPos.Create(0,0);
end;

procedure TTargeting.Update( aRange : Integer );
var iBeing : TBeing;
begin
  FSession.Level.UpdateAutoTarget( FList, FSession.Player, aRange );
  if FLastUID <> 0 then
  begin
    iBeing := FSession.Level.FindChild( FLastUID ) as TBeing;
    if iBeing <> nil then
      if iBeing.isVisible then
        if Distance( iBeing.Position, FSession.Player.Position ) <= aRange then
          FList.PriorityTarget( iBeing.Position );
  end;

  if FLastPos.X*FLastPos.Y <> 0 then
    if FLastUID = 0 then
//    if FSession.Level.isVisible( FLastPos ) then
//      if Distance( FLastPos, Player.Position ) <= aRange then
          FList.PriorityTarget( FLastPos );
end;

procedure TTargeting.OnTarget( aTarget : TCoord2D; aMove : Boolean );
begin
  FLastUID := 0;
  if (not aMove) and (FSession.Level.Being[ aTarget ] <> nil) then
     if FSession.Level.Flags[ LF_BEINGSVISIBLE ]
       or FSession.Level.isVisible(aTarget)
       or FSession.Level.Being[ aTarget ].Flags[ BF_VISIBLE ] then
    FLastUID := FSession.Level.Being[ aTarget ].UID;
  FLastPos := aTarget;
end;

destructor TTargeting.Destroy;
begin
  FreeAndNil( FList );
  inherited Destroy;
end;

procedure TDRLSession.CallHook( aHook : Byte; const aParams : array of Const );
begin
  if aHook in FSessionHooks then
    FContext.Lua.ProtectedCall( [ FModules.CoreModuleID, HookNames[ aHook ] ], aParams );
  if aHook in FChallengeHooks then
    FContext.Lua.ProtectedCall( [ 'chal', FChallenge, HookNames[ aHook ] ], aParams );
  if aHook in FSChallengeHooks then
    FContext.Lua.ProtectedCall( [ 'chal', FSChallenge, HookNames[ aHook ] ], aParams );
end;

procedure TDRLSession.ShowEnding;
begin
  if Hook_OnWinGame in FChallengeHooks then
    if not FContext.Lua.ProtectedCall( [ 'chal', FChallenge, HookNames[ Hook_OnWinGame ] ], [] ) then Exit;
  if Hook_OnWinGame in FSChallengeHooks then
    if not FContext.Lua.ProtectedCall( [ 'chal', FSChallenge, HookNames[ Hook_OnWinGame ] ], [] ) then Exit;
  if Hook_OnWinGame in FSessionHooks then
    FContext.Lua.ProtectedCall( [ FModules.CoreModuleID, HookNames[ Hook_OnWinGame ] ], [] );
end;

procedure TDRLSession.SetState( aNewState : TDRLState );
var iWasPlaying : Boolean;
begin
  if ( FStatus.State = aNewState ) then Exit;
  iWasPlaying := FStatus.State = DSPlaying;
  FStatus.State := aNewState;
  if iWasPlaying then
  begin
    FQueueCommand := TCommand.Create( COMMAND_NONE );
    FIO.FinishLayers;
  end;
end;

// Death and victory are recorded during an action. Session ends play at its
// control points, outside the action, so the current step finishes first.
procedure TDRLSession.ApplyOutcome;
begin
  if ( FStatus.State in [ DSPlaying, DSNextLevel ] )
    and ( FStatus.GameWon or FPlayer.Killed ) then
    SetState( DSEnding );
end;

function TDRLSession.ContinuePlaying : Boolean;
begin
  ApplyOutcome;
  Exit( FStatus.State = DSPlaying );
end;

procedure TDRLSession.WinGame;
begin
  FStatus.GameWon := True;
end;

procedure TDRLSession.ExitLevel( aFade : Boolean; aFadeTime : Single );
begin
  if FStatus.State in [ DSSaving, DSEnding ] then Exit;
  if FStatus.GameWon or FPlayer.Killed then Exit;
  if aFade then FIO.FadeOut( aFadeTime, True );
  SetState( DSNextLevel );
end;

procedure TDRLSession.FinishGame;
begin
  FPlayer.Statistics.Update( FPlayer );
  if FContext.Lua.Defined( [FModules.CoreModuleID, 'RunAwards'] ) then
    FContext.Lua.ProtectedCall( [FModules.CoreModuleID, 'RunAwards'], [] );
  FPlayer.CalculateScore( FDifficulty, FStatus.GameWon );
  RecordResult;
end;

procedure TDRLSession.ClearPlayerView( aView : TIOLayer );
begin
  if FPlayerView = aView then FPlayerView := nil;
end;

procedure TDRLSession.OpenJHCPage;
const JHCURL      = 'https://store.steampowered.com/app/3126530/Jupiter_Hell_Classic/';
      JHCSTEAMURL = 'steam://store/3126530';
      JHCID       = 3126530;
var iSteam : Boolean;
    iURL   : Ansistring;
begin
  iSteam := TDRLLua( FContext.Lua ).Info.Demo and FStore.IsInitialized;
  if iSteam and FStore.IsOverlayEnabled then
  begin
    FStore.OpenStorePage( JHCID );
    Exit;
  end;
  if iSteam
    then iURL := JHCSTEAMURL
    else iURL := JHCURL;
  {$IFDEF UNIX}
  fpSystem('xdg-open ' + iURL); // Unix-based systems
  {$ENDIF}
  {$IFDEF WINDOWS}
    ShellExecute(0, 'open', PChar(iURL), nil, nil, SW_SHOWNORMAL); // Windows
  {$ENDIF}
end;

constructor TDRLSession.Create( aRuntime : TRLRuntime; aIO : TDRLIO; aUserConfig : TDRLConfiguration; aLuaConfig : TDRLConfig; aModules : TDRLModules;
  aStore : TStoreInterface; aData : TGameData; const aPaths : TGamePaths );
begin
  FRuntime := aRuntime;
  FIO      := aIO;
  FUserConfig := aUserConfig;
  FLuaConfig  := aLuaConfig;
  FContext := TNodeContext.Create( aRuntime.Lua, nil );
  FStatus  := TRunStatus.Create;
  FModules := aModules;
  FStore := aStore;
  FPaths := aPaths;
  FGameSeed := 0;
  FData := aData;
  FTargeting := TTargeting.Create(Self);
  Reset;
end;

procedure TDRLSession.InitializeLevel;
begin
  Assert( FLevel = nil );
  SetLevel( TLevel.Create( FContext, GameRNG, FData ) );
end;

procedure TDRLSession.SetLevel( aLevel : TLevel );
begin
  FLevel := aLevel;
  FLevel.BindPlayer( FPlayer );
  FLevel.BindRunStatus( FStatus );
  FLevel.BindPresentation( TDRLIO( FIO ) );
  if GraphicsVersion
    then FLevel.InitializeParticles( TDRLGFXIO(FIO).ParticleEngine )
    else FLevel.InitializeParticles( nil );
  FContext.Lua.SetValue( 'level', FLevel );
  FIO.SetLevel( aLevel );
end;

procedure TDRLSession.ReleaseLevel;
begin
  if FLevel = nil then Exit;
  // Animation destructors still need the outgoing level and its bindings.
  FIO.ClearAnimations;
  FIO.SetLevel( nil );
  if FPlayer <> nil then FPlayer.Detach;
  FreeAndNil( FLevel );
end;

procedure TDRLSession.SetPlayer( aPlayer : TPlayer );
begin
  FPlayer := aPlayer;
  FLevel.BindPlayer( FPlayer );
  FIO.SetPlayer( FPlayer );
end;

procedure TDRLSession.ReleasePlayer;
begin
  if FLevel <> nil then FLevel.BindPlayer( nil );
  FIO.SetPlayer( nil );
  FreeAndNil( FPlayer );
end;

function TDRLSession.GetGameRNG : TRNG;
begin
  Result := FRuntime.GameRNG;
end;

function TDRLSession.GetState : TDRLState;
begin
  Exit( FStatus.State );
end;

function TDRLSession.GetGameWon : Boolean;
begin
  Exit( FStatus.GameWon );
end;

procedure TDRLSession.SetSessionHooks( aSessionHooks : TFlags );
begin
  FSessionHooks := aSessionHooks;
end;

procedure TDRLSession.RecordResult;
var iRuntime : TDRLRuntime;
begin
  iRuntime := TDRLRuntime( FRuntime );
  if FPlayer.Score > 0 then
  begin
    FStore.IncStat( 'drl_kills', FPlayer.FKills.Count );
    if FPlayer.HP <= 0 then FStore.IncStat( 'drl_deaths' );
    if FStatus.GameWon then FStore.IncStat( 'drl_wins' );
  end;
  iRuntime.HOF.Add( FPlayer, FDifficulty, FStatus.GameWon,
    FChallenge, FLevel.Abbr );
  iRuntime.SaveProfile;
end;

function TDRLSession.GenerateMemorial : TIOStringArray;
var iMortemPath : AnsiString;
    iMortemList : TStringList;
    i           : Integer;
begin
  Result := nil;
  iMortemList := TStringList.Create;
  try
    try
      iMortemList.Text := FContext.Lua.ProtectedCall( [FModules.CoreModuleID, 'GenerateMemorial'], [] );
      Result := TIOStringArray.Create;
      for i := 0 to iMortemList.Count - 1 do
      begin
        Result.Push( iMortemList[i] );
        iMortemList[i] := VTIG_StripTags( iMortemList[i] );
      end;
      iMortemList.SaveToFile( FPaths.ModuleUserPath + 'mortem.txt' );

      if FUserConfig.GetBoolean( 'mortem_archive' ) then
      begin
        iMortemPath := FPaths.ModuleUserPath + 'mortem' + PathDelim
          + ToProperFilename( '[' + FormatDateTime( FileTimeStamp, Now ) + '] ' + FPlayer.Name ) + '.txt';
        Log( 'Writing mortem...: ' + iMortemPath );
        try
          iMortemList.SaveToFile( iMortemPath );
        except
          // An optional archive failure must not discard the completed memorial.
        end;
      end;
    except
      FreeAndNil( Result );
      raise;
    end;
  finally
    iMortemList.Free;
  end;
end;

procedure TDRLSession.Reconfigure;
begin
  TDRLRuntime(FRuntime).Reconfigure;
end;


procedure TDRLSession.Reset;
begin
  FreeAndNil( FMemorial );
  ReleaseLevel;

  FQueueCommand := TCommand.Create( COMMAND_NONE );
  SetState( DSStart );
  FTargeting.Clear;
  FDifficulty := 0;
  FChallenge  := '';
  FSChallenge := '';
  FArchAngel  := False;
  FReloadData := False;
  FHardQuit   := False;
  FActionFailed := False;
  FStatus.GameWon    := False;
  FCrashSave  := False;
  FSeededGame := False;

  FLastInputTime   := 0;
  FPadMoveNext     := 0;
  FLastFrameTime   := 0;
  FPadMoved        := False;
  FChallengeHooks  := [];
  FSChallengeHooks := [];
  FLastInputTime   := 0;
  FPlayerView      := nil;
  FPadMoveActive   := False;
end;

procedure TDRLSession.Apply ( aResult : TMenuResult ) ;
begin
  if aResult.Quit   then SetState( DSQuit );
  if not aResult.Loaded then
  begin
    FDifficulty     := aResult.Difficulty;
    FChallenge      := aResult.Challenge;
    FArchAngel      := aResult.ArchAngel;
    FSChallenge     := aResult.SChallenge;
    FSeededGame     := aResult.Seed <> 0;
  end;

  FContext.Lua.SetValue('DIFFICULTY', FDifficulty);
  FContext.Lua.SetValue('CHALLENGE',  FChallenge);
  FContext.Lua.SetValue('SCHALLENGE', FSChallenge);
  FContext.Lua.SetValue('ARCHANGEL', FArchAngel);
  FContext.Lua.SetValue('SEEDED_GAME', FSeededGame);

  FChallengeHooks := [];
  FSChallengeHooks := [];
  if FChallenge  <> '' then FChallengeHooks  := LoadHooks( FContext.Lua, ['chal',FChallenge], ChallengeHooks );
  if FSChallenge <> '' then FSChallengeHooks := LoadHooks( FContext.Lua, ['chal',FSChallenge], ChallengeHooks );
end;

procedure TDRLSession.RegisterChallengeRuntimes;
begin
  if ( FChallenge <> '' ) and FContext.Lua.Defined( [ 'chal', FChallenge, 'OnRegister' ] ) then
  begin
    FReloadData := True;
    FContext.Lua.Call( [ 'chal', FChallenge, 'OnRegister' ], [] );
  end;
  if ( FSChallenge <> '' ) and FContext.Lua.Defined( [ 'chal', FSChallenge, 'OnRegister' ] ) then
  begin
    FReloadData := True;
    FContext.Lua.Call( [ 'chal', FSChallenge, 'OnRegister' ], [] );
  end;
end;

procedure TDRLSession.ResetLevel;
begin
  FPlayer.Detach;
  FLevel.Clear;
  FLevel.FullClear;
  CallHook( Hook_OnCreateLevel, [] );
end;

// Completes a god-mode regeneration started by ResetLevel.
procedure TDRLSession.PostRegenerateLevel;
begin
  FIO.MsgUpdate;
  FLevel.AfterGeneration;
  EnterLevel( FLevel );
  FLevel.CalculateVision( FPlayer.Position, FPlayer.Vision );
  PlayerPreAction;
end;

// One player level-up: the player advances, the advance is presented, then
// the trait choice runs between the pre- and post-level-up hooks.
procedure TDRLSession.LevelUpPlayer;
begin
  FPlayer.AdvanceLevel;
  FIO.Blink( LightBlue, 100 );
  FIO.Msg( 'You advance to level %d!', [ FPlayer.ExpLevel ] );
  FIO.RunLayer( TMoreLayer.Create( False ) );

  if not FPlayer.CallHookCheck( Hook_OnPreLevelUp, [ FPlayer.ExpLevel ] ) then Exit;
  FIO.BloodSlideDown( 20 );
  ChoosePlayerTrait;
  FPlayer.CallHook( Hook_OnLevelUp, [ FPlayer.ExpLevel ] );
end;

// Runs the trait view and applies the pick; cancelling applies nothing.
procedure TDRLSession.ChoosePlayerTrait;
var iTrait : Byte;
begin
  if TDRLLua( FContext.Lua ).Info.Demo and ( FPlayer.ExpLevel > 7 ) then Exit;
  FIO.RunLayer( TPlayerView.CreateTrait( Self ), True );
  if FStatus.State <> DSPlaying then Exit;
  iTrait := TPlayerView.TraitPick;
  if iTrait <> 255 then FPlayer.UpgradeTrait( iTrait );
end;

procedure TDRLSession.EnterLevel( aLevel : TLevel );
begin
  aLevel.Enter;
  FIO.EnterLevel( FPlayer.Position );

  aLevel.CallHook( Hook_OnEnterLevel, [ aLevel.Index, aLevel.ID ] );

  FPlayer.LevelEnter;

  aLevel.Enter;
  FIO.EnterLevel( FPlayer.Position );
end;

procedure TDRLSession.LeaveLevel;
var iTimeDiff : LongInt;
begin
  FLevel.CallHook( Hook_OnExitLevel, [ FLevel.Index, FLevel.ID, FLevel.Status ] );
  FPlayer.CallHook( Hook_OnExitLevel, [ FLevel.Index, FLevel.ID, FLevel.Status ] );
  if ( FPlayer.HP > 0 ) and ( not FLevel.HasHook( Hook_OnExitLevel ) ) then
  begin
    iTimeDiff := FPlayer.Statistics.GameTime - FPlayer.Statistics['entry_time'];
    if iTimeDiff < 100 then
      FPlayer.AddHistory( 'He left @1 as soon as possible.' );
  end;

  // Exit hooks may win the game; keep their final messages.
  ApplyOutcome;
  if FStatus.State = DSNextLevel then FIO.MsgReset;
end;

procedure TDRLSession.AdvanceTime;
begin
  if not ContinuePlaying then Exit;
  // Each batch includes at least one step, also on fresh level entry.
  repeat
    FLevel.Tick;
  until ( not ContinuePlaying ) or ( FPlayer.SCount > 5000 );
  if FStatus.State = DSPlaying then
    FActionFailed := False;
end;

// The player's pre-action steps, with the multi-move interruption between
// them: a pending key stops the move; console mode paces each step.
procedure TDRLSession.PlayerPreAction;
begin
  FPlayer.PreAction;
  if FPlayer.MultiMove.Active then
  begin
    if FIO.CommandEventPending then
    begin
      FIO.Msg('Stop.');
      FPlayer.MultiMove.Stop;
      FIO.ClearEventBuffer;
    end
    else
      FIO.PaceMultiMove;
  end;
  FPlayer.CallHook( Hook_OnPreAction, [] );
end;

procedure TDRLSession.PreAction;
begin
  if FPlayer.Dying then Exit;
  FLevel.CalculateVision( FPlayer.Position, FPlayer.Vision );
  FIO.StatusEffect := FPlayer.GetPerkEffect;
  FIO.PreAction;
  FIO.Focus( FPlayer.Position );
  FPlayer.UpdateVisual;
  if GraphicsVersion then
    (FIO as TDRLGFXIO).UpdateMinimap;
  PlayerPreAction;
  FTargeting.Update( FPlayer.Vision );
  FIO.SetAutoTarget( FTargeting.List.Current );
  if ( FPlayerView <> nil ) and (not FPlayer.DamagedLastTurn) and (FPlayer.EnemiesInVision < 1) then
     (FPlayerView as TPlayerView).Retain;
end;

function TDRLSession.Action( aInput : TInputKey ) : Boolean;
var iDir : TDirection;
begin
  if aInput in [INPUT_RUNWAIT]+INPUT_MULTIMOVE then
  begin
    FPlayer.MultiMove.Stop;
    iDir    := InputDirection( aInput );
    if FData.Rules.MeleeMoveOnKill and ( aInput <> INPUT_RUNWAIT ) then
      if ( FPlayer.TryMove( FPlayer.Position + iDir ) in [ MoveBeing, MoveBlock ] )
        then Exit( HandleMoveCommand( aInput, True ) );

    if FPlayer.EnemiesInVision > 0
      then FIO.Msg( 'Can''t multi-move, there are enemies present.',[] )
      else StartRun( iDir );
    Exit;
  end;

  if aInput in INPUT_MOVE then
    Exit( HandleMoveCommand( aInput, False ) );

  case aInput of
    INPUT_FIRE       : Exit( HandleFireCommand( False, FireAuto ) );
    INPUT_ALTFIRE    : Exit( HandleFireCommand( True, FireAuto ) );
    INPUT_TARGET     : Exit( HandleFireCommand( False, FireManual ) );
    INPUT_ALTTARGET  : Exit( HandleFireCommand( True, FireManual ) );
    INPUT_ACTION     : Exit( HandleActionCommand( INPUT_ACTION ) );
    INPUT_LEGACYOPEN : Exit( HandleActionCommand( INPUT_LEGACYOPEN ) );
    INPUT_LEGACYCLOSE: Exit( HandleActionCommand( INPUT_LEGACYCLOSE ) );
    INPUT_QUICKKEY_1 : Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '1' ) ) );
    INPUT_QUICKKEY_2 : Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '2' ) ) );
    INPUT_QUICKKEY_3 : Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '3' ) ) );
    INPUT_QUICKKEY_4 : Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '4' ) ) );
    INPUT_QUICKKEY_5 : Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '5' ) ) );
    INPUT_QUICKKEY_6 : Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '6' ) ) );
    INPUT_QUICKKEY_7 : Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '7' ) ) );
    INPUT_QUICKKEY_8 : Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '8' ) ) );
    INPUT_QUICKKEY_9 : Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '9' ) ) );

    INPUT_ACTIVE     : Exit( HandleCommand( TCommand.Create( COMMAND_ACTIVE ) ) );
    INPUT_WAIT       : Exit( HandleCommand( TCommand.Create( COMMAND_WAIT ) ) );
    INPUT_RELOAD     : Exit( HandleCommand( TCommand.Create( COMMAND_RELOAD ) ) );
    INPUT_ALTRELOAD  : Exit( HandleCommand( TCommand.Create( COMMAND_ALTRELOAD ) ) );
    INPUT_PICKUP     : Exit( HandlePickupCommand( False ) );
    INPUT_ALTPICKUP  : Exit( HandlePickupCommand( True ) );

    INPUT_SWAPWEAPON  : Exit( HandleSwapWeaponCommand );
    INPUT_NONE        : Exit;
  end;
  FIO.MsgUpDate;
  FIO.Msg('Unknown command. Press {^{$input_menu}} for menu and help.' );
  Exit( False );
end;

function TDRLSession.HandleActionCommand( aInput : TInputKey ) : Boolean;
var iItem   : TItem;
    iID     : AnsiString;
    iFlag   : Byte;
    iCount  : Byte;
    iScan   : TCoord2D;
    iTarget : TCoord2D;
begin
  iFlag := 0;

  if aInput = INPUT_ACTION then
  begin
    if Level.cellFlagSet( FPlayer.Position, CF_STAIRS ) then
      Exit( HandleCommand( TCommand.Create( COMMAND_ENTER ) ) )
    else
    begin
      iItem := Level.Item[ FPlayer.Position ];
      if ( iItem <> nil ) and ( iItem.isLever ) then
        Exit( HandleCommand( TCommand.Create( COMMAND_USE, iItem ) ) );
    end;
  end;

  if ( aInput = INPUT_LEGACYOPEN ) then
  begin
    iID := 'open';
    iFlag := CF_OPENABLE;
  end;

  if ( aInput = INPUT_LEGACYCLOSE ) then
  begin
    iID := 'close';
    iFlag := CF_CLOSABLE;
  end;

  iCount := 0;
  if iFlag = 0 then
  begin
    for iScan in NewArea( FPlayer.Position, 1 ).Clamped( Level.Area ) do
      if ( iScan <> FPlayer.Position ) and ( Level.cellFlagSet(iScan, CF_OPENABLE) or Level.cellFlagSet(iScan, CF_CLOSABLE) ) then
      begin
        Inc(iCount);
        iTarget := iScan;
      end;
  end
  else
    for iScan in NewArea( FPlayer.Position, 1 ).Clamped( Level.Area ) do
      if Level.cellFlagSet( iScan, iFlag ) and Level.isEmpty( iScan ,[EF_NOITEMS,EF_NOBEINGS] ) then
      begin
        Inc(iCount);
        iTarget := iScan;
      end;

  if iCount = 0 then
  begin
    if iID = ''
      then FIO.Msg( 'There''s nothing you can act upon here.' )
      else FIO.Msg( 'There''s no door you can %s here.', [ iID ] );
    Exit( False );
  end;

  if iCount > 1 then
  begin
    if iID = ''
      then FIO.PushLayer( TActionDirView.Create( Self, 'Action', iFlag ) )
      else FIO.PushLayer( TActionDirView.Create( Self, Capitalized(iID)+' door', iFlag ) );
    Exit( False );
  end;

  Exit( HandleActionCommand( iTarget, iFlag ) );
end;

function TDRLSession.HandleActionCommand( aTarget : TCoord2D; aFlag : Byte ) : Boolean;
begin
  if Level.isProperCoord( aTarget ) then
  begin
    if ( (aFlag <> 0) and Level.cellFlagSet( aTarget, aFlag ) ) or
        ( (aFlag = 0) and ( Level.cellFlagSet( aTarget, CF_CLOSABLE ) or Level.cellFlagSet( aTarget, CF_OPENABLE ) ) ) then
    begin
      if not Level.isEmpty( aTarget ,[EF_NOITEMS,EF_NOBEINGS] ) then
      begin
        FIO.Msg( 'There''s something in the way!' );
        Exit( False );
      end;
      QueueCommand( TCommand.Create( COMMAND_ACTION, aTarget ) );
      Exit( True );
    end;
    FIO.Msg( 'You can''t do that!' );
  end;
  Exit( False );
end;

procedure TDRLSession.StartRun( aDir : TDirection );
begin
  FPlayer.MultiMove.Start( aDir, not FUserConfig.GetBoolean( 'run_over_items' ) );
end;

procedure TDRLSession.RequestRestart( const aModuleID : AnsiString );
begin
  FRestartModule := aModuleID;
end;

function TDRLSession.FixedPlayerName : AnsiString;
begin
  if ForcePlayerName <> '' then Exit( ForcePlayerName );
  Exit( FUserConfig.GetString( 'always_name' ) );
end;

function TDRLSession.HandleMoveCommand( aInput : TInputKey; aAlt : Boolean ) : Boolean;
var iDir        : TDirection;
    iTarget     : TCoord2D;
    iMoveResult : TMoveResult;
    iItem       : TItem;
    iBeing      : TBeing;
begin
  if FPlayer.Flags[ BF_SESSILE ] then
  begin
    FIO.Msg( 'You can''t!' );
    Exit( False );
  end;

  iDir := InputDirection( aInput );
  iTarget := FPlayer.Position + iDir;
  iMoveResult := FPlayer.TryMove( iTarget );
  if ( iMoveResult = MoveBlock ) and Level.isProperCoord( iTarget ) and
     ( Level.Being[ iTarget ] <> nil ) then
    iMoveResult := MoveBeing;

  if FPlayer.MultiMove.IsRepeat and (
       ( iMoveResult <> MoveOk ) or
       Level.cellFlagSet( iTarget, CF_NORUN ) or
       (not Level.isEmpty(iTarget,[EF_NOTELE]))
     ) then
  begin
    FPlayer.MultiMove.Stop;
    Exit( False );
  end;

  case iMoveResult of
     MoveBlock :
       begin
         if not Level.isProperCoord( iTarget ) then Exit( False );
         iItem := Level.Item[ iTarget ];
         if Assigned( iItem ) and iItem.HasHook( Hook_OnAct ) then
           Exit( HandleCommand( TCommand.Create( COMMAND_ACTION, iTarget ) ) );
         Exit( False );
       end;
     MoveBeing :
       begin
         if not Level.isProperCoord( iTarget ) then Exit( False );
         iBeing := Level.Being[ iTarget ];
         if Assigned( iBeing ) and iBeing.HasHook( Hook_OnAct ) and iBeing.CallHookCheck( Hook_OnCanAct, [FPlayer] ) and ( not ( aAlt and iBeing.Flags[ BF_FRIENDLY ] ) ) then
         begin
           FPlayer.MultiMove.Stop;
           Exit( HandleCommand( TCommand.Create( COMMAND_ACTION, iTarget ) ) );
         end;
         if iBeing.Flags[ BF_FRIENDLY ]
           then Exit( HandleCommand( TCommand.Create( COMMAND_SWAPPOSITION, iTarget ) ) )
           else Exit( HandleCommand( TCommand.Create( COMMAND_MELEE, iTarget, FData.Rules.MeleeMoveOnKill and (not aAlt) ) ) );
       end;
     MoveDoor  : Exit( HandleCommand( TCommand.Create( COMMAND_ACTION, iTarget ) ) );
     MoveOk    : Exit( HandleCommand( TCommand.Create( COMMAND_MOVE, iTarget ) ) );
  end;
  Exit( False );
end;

function TDRLSession.HandleFireCommand( aAlt : Boolean; aTarget : TFireTarget ) : Boolean;
var iTarget     : TCoord2D;
    iItem       : TItem;
    iFireTitle  : AnsiString;
    iLimitRange : Boolean;
    iRange      : Byte;
    iCommand    : Byte;
    iEmpty      : Boolean;
    iShotCost   : Integer;
begin
  FIO.MsgUpdate;
  iLimitRange := False;
  iFireTitle  := '';

  iItem := FPlayer.Inv.Slot[ efWeapon ];
  if (iItem = nil) or (not iItem.isWeapon) then
  begin
    FIO.Msg( 'You have no weapon.' );
    Exit( False );
  end;

  if aAlt and ( not iItem.HasHook( Hook_OnAltFire ) ) then
  begin
    FIO.Msg( 'This weapon has no alternate fire mode' );
    Exit( False );
  end;

  if not aAlt then
  begin
    if ( aTarget = FireManual ) and iItem.isMelee then
    begin
      FIO.PushLayer( TMeleeDirView.Create( Self ) );
      Exit( False );
    end;

    if (not iItem.isRanged) then
    begin
      FIO.Msg( 'You have no ranged weapon.' );
      Exit( False );
    end;
  end
  else
    // Alternate fire that needs or forbids a chosen target ignores the auto-target.
    if ( aTarget = FireAuto ) and ( ( not iItem.Flags[ IF_ALTTARGET ] ) or iItem.Flags[ IF_ALTMANUAL ] ) then
      aTarget := FireManual;
  if not FPlayer.CallHookCheck( Hook_OnUseCheck, [ iItem, aAlt ] ) then Exit( False );
  if not iItem.CallHookCheck( Hook_OnUseCheck, [FPlayer,aAlt] ) then Exit( False );

  if aAlt then
  begin
    if iItem.isMelee and iItem.Flags[ IF_ALTTARGET ] then
      case aTarget of
        FireMouse  : iTarget := FIO.MTarget;
        FireAuto   : iTarget := FTargeting.List.Current;
        FireManual :
          begin
            iRange      := iItem.Range;
            iLimitRange := iItem.Flags[ IF_EXACTHIT ];
            iFireTitle  := 'Choose target ('+iItem.GetAltFireName+'):';
          end;
      end;
  end;

  if iItem.isRanged then
  begin
    iEmpty := False;
    if not iItem.Flags[ IF_NOAMMO ] then
    begin
      iShotCost := iItem.getShotCost( aAlt );
           if iItem.Ammo = 0              then begin FIO.Msg( 'Your weapon is empty.' ); iEmpty := True; end
      else if iItem.Ammo < iShotCost      then begin FIO.Msg( 'You don''t have enough ammo to fire the %s!', [iItem.Name] ); iEmpty := True; end;
    end;

    if iEmpty then
    begin
      if FUserConfig.GetBoolean( 'empty_confirm' ) then
        FIO.PushLayer( TMoreLayer.Create( False ) );
      Exit( False );
    end;

    iRange := iItem.Range;
    if iRange = 0 then iRange := FPlayer.Vision;

    iLimitRange := (not iItem.Flags[ IF_SHOTGUN ]) and iItem.Flags[ IF_EXACTHIT ];
    case aTarget of
      FireMouse,
      FireAuto :
        begin
          if aTarget = FireMouse
            then iTarget := FIO.MTarget
            else iTarget := FTargeting.List.Current;

          if iLimitRange then
            if Distance( FPlayer.Position, iTarget ) > iRange then
              Exit( FPlayer.Fail( 'Out of range!', [] ) );
        end;
      FireManual :
        begin
          iFireTitle := 'Choose fire target:';
          if aAlt then
          begin
            if iItem.Flags[ IF_ALTTARGET ]
              then iFireTitle := 'Fire target ({L'+iItem.GetAltFireName+'}):'
              else begin iFireTitle := ''; iTarget := FPlayer.Position; end;
          end;
        end;
    end;
  end;

  iCommand := COMMAND_FIRE;
  if aAlt then iCommand := COMMAND_ALTFIRE;

  if iFireTitle <> '' then
  begin
    if iRange = 0 then iRange := FPlayer.Vision;
    if iRange <> FPlayer.Vision then
      FTargeting.Update( iRange );
    FIO.PushLayer( TTargetModeView.Create( Self, iItem, iCommand, iFireTitle, iRange+1, iLimitRange ) );
    Exit( False );
  end;

  if aTarget = FireAuto then
  begin
    if FTargeting.List.Current = FPlayer.Position then
    begin
      FIO.Msg( 'No valid target.' );
      ResetAutoTarget;
      Exit( False );
    end;
    FTargeting.OnTarget( iTarget, False );
  end;

  Exit( HandleCommand( TCommand.Create( iCommand, iTarget, iItem ) ) )
end;

function TDRLSession.HandlePadFireCommand( aAlt : Boolean ) : Boolean;
var iItem   : TItem;
    iTarget : TCoord2D;
begin
  iItem := FPlayer.Inv.Slot[ efWeapon ];
  if ( not aAlt ) and ( iItem <> nil ) and iItem.isWeapon and ( not iItem.isRanged ) then
  begin
    iTarget := FTargeting.List.Current;
    if FIO.GetPadLDir.NotZero then
      iTarget := FPlayer.Position + FIO.GetPadLDir;
    if Distance( FPlayer.Position, iTarget ) = 1 then
    begin
      FIO.MsgUpdate;
      Exit( HandleCommand( TCommand.Create( COMMAND_MELEE, iTarget, FData.Rules.MeleeMoveOnKill ) ) );
    end;
  end;
  Exit( HandleFireCommand( aAlt, FireAuto ) );
end;

function TDRLSession.HandleUsableCommand( aItem : TItem ) : Boolean;
var iRange      : Integer;
    iLimitRange : Boolean;
begin
  iRange := aItem.Range;
  if iRange = 0 then iRange := FPlayer.Vision;
  if iRange <> FPlayer.Vision then
    FTargeting.Update( iRange );
  iLimitRange := aItem.Flags[ IF_EXACTHIT ];
  FIO.PushLayer( TTargetModeView.Create( Self, aItem, COMMAND_USE, 'Choose target:', iRange+1, iLimitRange ) );
  Exit( False );
end;

function TDRLSession.HandleUnloadCommand( aItem : TItem ) : Boolean;
var iID         : AnsiString;
    iItemTypes  : TItemTypeSet;
begin
  iItemTypes := [ ItemType_Ranged, ItemType_AmmoPack ];
  if FPlayer.Flags[ BF_SCAVENGER ] then
    iItemTypes := [ ItemType_Ranged, ItemType_AmmoPack, ItemType_Melee, ItemType_Armor, ItemType_Boots ];
  if ( aItem = nil ) then
    aItem := Level.Item[ FPlayer.Position ];
  if ( aItem = nil ) or ( not (aItem.IType in iItemTypes) ) then
  begin
    FPlayerView := FIO.PushLayer( TPlayerView.CreateCommand( Self, COMMAND_UNLOAD, FPlayer.Flags[ BF_SCAVENGER ] ) );
    Exit( True );
  end;

  if aItem.isAmmoPack then
  begin
    FIO.PushLayer( TUnloadConfirmView.Create( Self, aItem ) );
    Exit( True );
  end;

  if (not aItem.isAmmoPack) and FPlayer.Flags[ BF_SCAVENGER ] and
    ((not aItem.isRanged) or (aItem.Ammo = 0) or aItem.Flags[ IF_NOUNLOAD ] or aItem.Flags[ IF_NORELOAD ] or aItem.Flags[ IF_NOAMMO ]) and
    (aItem.Flags[ IF_EXOTIC ] or aItem.Flags[ IF_UNIQUE ] or aItem.Flags[ IF_ASSEMBLED ] or aItem.Flags[ IF_MODIFIED ]) then
  begin
    iID := FContext.Lua.ProtectedCall( [ FModules.CoreModuleID,'GetDisassembleId'], [ aItem ] );
    if iID <> '' then
    begin
      FIO.PushLayer( TUnloadConfirmView.Create( Self, aItem, iID ) );
      Exit( True );
    end;
  end;

  if not( aItem.IType in [ ItemType_Ranged, ItemType_AmmoPack ] )  then
     Exit( False );

  QueueCommand( TCommand.Create( COMMAND_UNLOAD, aItem, iID ) );
  Exit( True );
end;

function TDRLSession.HandleSwapWeaponCommand : Boolean;
begin
  if ( FPlayer.Inv.Slot[ efWeapon ] <> nil ) and ( not FPlayer.Inv.Slot[ efWeapon ].CallHookCheck( Hook_OnUnequipCheck, [ FPlayer, False ] ) ) then Exit( False );
  if ( FPlayer.Inv.Slot[ efWeapon2 ] <> nil ) and ( FPlayer.Inv.Slot[ efWeapon2 ].isAmmoPack )        then begin FIO.Msg('Nothing to swap!'); Exit( False ); end;
  Exit( HandleCommand( TCommand.Create( COMMAND_SWAPWEAPON ) ) );
end;

function TDRLSession.HandlePickupCommand( aAlt : Boolean ) : Boolean;
var iItem : TItem;
begin
  iItem := Level.Item[ FPlayer.Position ];
  if ( iItem <> nil ) and FPlayer.Flags[ BF_IMPATIENT ] and iItem.isUsable then
  begin
    if not aAlt then FIO.Msg( 'No time to waste.' );
    aAlt := True;
  end;
  if not aAlt then Exit( HandleCommand( TCommand.Create( COMMAND_PICKUP ) ) );
  if ( iItem = nil ) or (not (iItem.isPickupable or iItem.isUsable or iItem.isWearable) ) then
  begin
    FIO.Msg( 'There''s nothing to use on the ground!' );
    Exit( False );
  end;
  if iItem.isRelic then
    Exit( HandleCommand( TCommand.Create( COMMAND_PICKUP ) ) );
  if iItem.IType = ITEMTYPE_URANGED
    then Exit( HandleUsableCommand( iItem ) );
  Exit( HandleCommand( TCommand.Create( COMMAND_USE, FPlayer.Position, iItem ) ) );
end;

procedure TDRLSession.QueueCommand( const aCommand : TCommand );
begin
  Assert( FQueueCommand.Command = COMMAND_NONE, 'A command is already queued' );
  FQueueCommand := aCommand;
end;

procedure TDRLSession.HandlePlayerViewSwap;
var iItem : TItem;
    iSlot : TEqSlot;
begin
  if FPlayerView = nil then Exit;
  if not ( FPlayerView as TPlayerView ).TakeSwapRequest( iSlot ) then Exit;
  iItem := FPlayer.Inv.Slot[ iSlot ];
  if ( iItem = nil ) or iItem.CallHookCheck( Hook_OnUnequipCheck, [ FPlayer, False ] ) then
    if ContinuePlaying then
      ( FPlayerView as TPlayerView ).InitSwapMode( iSlot );
  if FPlayerView <> nil then
    ( FPlayerView as TPlayerView ).FinishPending;
end;

function TDRLSession.HandleCommand( aCommand : TCommand ) : Boolean;
var iItem : TItem;
begin
  iItem := nil;
  case aCommand.Command of
    COMMAND_DROP : if FPlayer.Inv.Equipped( aCommand.Item ) then iItem := aCommand.Item;
    COMMAND_TAKEOFF : iItem := FPlayer.Inv.Slot[ aCommand.Slot ];
  end;
  if iItem <> nil then
  begin
    if not iItem.CallHookCheck( Hook_OnUnequipCheck, [ FPlayer, False ] ) then Exit( False );
    if not ContinuePlaying then Exit( False );
  end;

  // Gameplay reads the aim from the command, never from the view.
  aCommand.Aim := FTargeting.List.Current;
  if not ( aCommand.Command in [ COMMAND_FIRE, COMMAND_ALTFIRE, COMMAND_RELOAD ] ) then
    FTargeting.ClearPosition;

  if aCommand.Command = COMMAND_NONE then
    Exit( False );
  FIO.MsgUpDate;
  if aCommand.Command = COMMAND_WAIT then
    FIO.PlayWaitSound;
try
  FPlayer.HandleCommand( aCommand );
except
  on e : Exception do
  begin
    if FActionFailed then raise;
    ErrorLogOpen('CRITICAL','Player action exception!');
    ErrorLogWriteln('Error message : '+e.Message);
    ErrorLogClose;
    FIO.ErrorReport(e.Message);
    FActionFailed := True;
  end;
end;
  if not ContinuePlaying then Exit( False );
  while FPlayer.LevelUpPending do
    LevelUpPlayer;
  FPlayer.PostAction;
  if not ContinuePlaying then Exit( False );
  FIO.Focus( FPlayer.Position );
  FPlayer.DamagedLastTurn := False;
  while (FPlayer.SCount < 5000) and ContinuePlaying do
  begin
    FLevel.CalculateVision( FPlayer.Position, FPlayer.Vision );
    AdvanceTime;
    if FPlayer.MultiMove.Active then
      FIO.WaitForAnimation;
    if not FPlayer.PlayerTick then Exit( True );
  end;
  PreAction;
  Exit( True );
end;

procedure TDRLSession.ResetAutoTarget;
begin
  FTargeting.Clear;
  FTargeting.Update( FPlayer.Vision );
  FIO.SetAutoTarget( FTargeting.List.Current );
end;

function TDRLSession.HandleMouseEvent( aEvent : TIOEvent ) : Boolean;
var iAlt     : Boolean;
    iButton  : TIOMouseButton;
begin
  FIO.MTarget := FIO.DevicePointToCoord( aEvent.Mouse.Pos );
  if Level.isProperCoord( FIO.MTarget ) then
  begin
    iButton  := aEvent.Mouse.Button;
    iAlt     := False;
    if iButton in [ VMB_BUTTON_LEFT, VMB_BUTTON_RIGHT ] then
      iAlt := VKMOD_ALT in FIO.Driver.GetModKeyState;

    if iButton = VMB_BUTTON_MIDDLE then
      if FIO.MTarget = FPlayer.Position
        then Exit( HandleSwapWeaponCommand )
        else begin
//          FPlayerView := FIO.PushLayer( TPlayerView.Create( Self, PLAYERVIEW_EQUIPMENT ) );
//          Exit( True );
        end;

    if iButton = VMB_BUTTON_LEFT then
    begin
      if FIO.MTarget = FPlayer.Position then
      begin
        if iAlt then
        begin
          FPlayerView := FIO.PushLayer( TPlayerView.Create( Self, PLAYERVIEW_INVENTORY ) );
          Exit( True );
        end
        else
        if Level.cellFlagSet( FPlayer.Position, CF_STAIRS ) then
          Exit( HandleCommand( TCommand.Create( COMMAND_ENTER ) ) )
        else
          if Level.Item[ FPlayer.Position ] <> nil then
            if Level.Item[ FPlayer.Position ].isLever then
              Exit( HandleCommand( TCommand.Create( COMMAND_USE, Level.Item[ FPlayer.Position ] ) ) )
            else
              Exit( HandlePickupCommand( False ) )
          else
            begin
              FPlayerView := FIO.PushLayer( TPlayerView.Create( Self, PLAYERVIEW_INVENTORY ) );
              Exit( True );
            end
      end
      else
      if Distance( FPlayer.Position, FIO.MTarget ) = 1
        then Exit( HandleMoveCommand( DirectionToInput( NewDirection( FPlayer.Position, FIO.MTarget ) ), FIO.ShiftHeld ) )
        else if Level.isExplored( FIO.MTarget ) then
        begin
          if not FPlayer.RunPath( FIO.MTarget ) then
          begin
            FIO.Msg('Can''t get there!');
            Exit;
          end;
        end
        else
        begin
          FIO.Msg('You don''t know how to get there!');
          Exit;
        end;
    end;

    if iButton = VMB_BUTTON_RIGHT then
    begin
      if (FIO.MTarget = FPlayer.Position) or
        ((FPlayer.Inv.Slot[ efWeapon ] <> nil) and (FPlayer.Inv.Slot[ efWeapon ].isRanged) and (not (FPlayer.Inv.Slot[efWeapon].GetFlag(IF_NOAMMO))) and (FPlayer.Inv.Slot[ efWeapon ].Ammo < FPlayer.Inv.Slot[ efWeapon ].getShotCost))  then
      begin
        if iAlt
          then Exit( HandleCommand( TCommand.Create( COMMAND_ALTRELOAD ) ) )
          else Exit( HandleCommand( TCommand.Create( COMMAND_RELOAD ) ) );
      end
      else if (FPlayer.Inv.Slot[ efWeapon ] <> nil) and (FPlayer.Inv.Slot[ efWeapon ].isRanged) then
        Exit( HandleFireCommand( iAlt, FireMouse ) )
      else Exit( HandleCommand( TCommand.Create( COMMAND_MELEE,
        FPlayer.Position + NewDirectionSmooth( FPlayer.Position, FIO.MTarget )
      ) ) );
    end;

    if iButton in [ VMB_WHEEL_UP, VMB_WHEEL_DOWN ] then
    begin
      if FPlayer.Inv.Slot[ efWeapon ] <> nil then
      begin
        if not FPlayer.Inv.Slot[ efWeapon ].CallHookCheck( Hook_OnUnequipCheck, [ FPlayer, False ] ) then Exit( False );
        if not ContinuePlaying then Exit( False );
      end;
      FIO.PushLayer( TScrollSwapLayer.Create( Self ) );
    end;
  end;
  Exit( False );
end;

function TDRLSession.HandlePadMovement( aPressed : Boolean ) : Boolean;
var iTarget      : TCoord2D;
    iCell        : Integer;
    iRepeatDelay : DWord;
begin
  Result := False;
  if ( not ContinuePlaying ) or FIO.IsModal
    or ( not FIO.ControllerActionHeld( CONTROLLER_MOVE ) ) then
  begin
    FPadMoveActive := False;
    Exit( False );
  end;

  if FIO.ControllerActionHeld( CONTROLLER_MODIFIER_ALT ) then
  begin // Move target mode
    FPadMoveActive := False;
    if FIO.GetPadLDir.NotZero then
      Exit( MoveTargetEvent( FTargeting.List.Current + FIO.GetPadLDir ) );
    if ( not FIO.ControllerActionHeld( CONTROLLER_MODIFIER_RUN ) )
      and (FTargeting.List.Current <> FPlayer.Position)
      and (Level.Being[FTargeting.List.Current] <> nil) then
    begin
      FIO.FullLook( Level.Being[FTargeting.List.Current] );
      Exit( False );
    end;
    FIO.FullLook( FPlayer );
    Exit( False );
  end;

  // Match movement animation pacing, including movement cost and player speed.
  iRepeatDelay := FPlayer.VisualTime( FPlayer.getMoveCost, AnimationSpeedMove );
  if iRepeatDelay < PAD_REPEAT then iRepeatDelay := PAD_REPEAT;
  if aPressed and ( iRepeatDelay < PAD_REPEAT_START ) then
    iRepeatDelay := PAD_REPEAT_START;

  if aPressed then // normal mode
  begin
    if FIO.GetPadLDir.NotZero
      then begin
        FPadMoved := True;
        Result := HandleMoveCommand(
          DirectionToInput( NewDirection( FIO.GetPadLDir ) ),
          FIO.ControllerActionHeld( CONTROLLER_MODIFIER_RUN )
        );
      end
      else Result := HandleCommand( TCommand.Create( COMMAND_WAIT ) );
  end
  else // repeat mode
  begin
    if FIO.GetPadLDir.NotZero then
    begin
      iTarget := FPlayer.Position + FIO.GetPadLDir;
      if Level.isProperCoord( iTarget ) then
      begin
        iCell := Level.getCell( iTarget );
        if not ( ( CellHook_OnHazardQuery in FData.Cells[ iCell ].Hooks ) and  Level.CallHook( CellHook_OnHazardQuery, iCell, FPlayer ) ) then
          Result := HandleMoveCommand(
            DirectionToInput( NewDirection( FIO.GetPadLDir ) ),
            FIO.ControllerActionHeld( CONTROLLER_MODIFIER_RUN )
          );
      end;
    end;
  end;
  FPadMoveNext := FIO.Time + iRepeatDelay;
  // A nested prompt may have consumed the release while handling the command.
  FPadMoveActive := ContinuePlaying
    and ( not FIO.IsModal )
    and FIO.ControllerActionHeld( CONTROLLER_MOVE )
    and ( FPlayer.EnemiesInVision = 0 )
    and ( aPressed or (not FPlayer.DamagedLastTurn) );
  Exit( Result );
end;

function TDRLSession.HandlePadEvent( aEvent : TIOEvent ) : Boolean;
var iItem   : TItem;
    iAction : TControllerAction;
begin
  if ( aEvent.EType = VEVENT_PADDEVICE ) then
  begin
    FPadMoveActive := False;
    Exit( False );
  end;

  if not ( aEvent.EType in [ VEVENT_PADDOWN, VEVENT_PADUP ] ) then Exit( False );
  if not FIO.ResolveControllerAction( aEvent.Pad.Button, iAction ) then Exit( False );

  if iAction = CONTROLLER_MOVE then
  begin
    if aEvent.EType = VEVENT_PADUP then
    begin
      FPadMoveActive := False;
      Exit( False );
    end;
    Exit( HandlePadMovement( True ) );
  end;

  if aEvent.EType <> VEVENT_PADDOWN then Exit( False );

  case iAction of
    CONTROLLER_ACTION : if FIO.GetPadLDir.NotZero
                          then Exit( HandleActionCommand( FPlayer.Position + FIO.GetPadLDir, 0 ) )
                          else begin
                            if Level.cellFlagSet( FPlayer.Position, CF_STAIRS ) then
                              Exit( HandleCommand( TCommand.Create( COMMAND_ENTER ) ) );
                            iItem := Level.Item[ FPlayer.Position ];
                            if ( iItem <> nil ) and ( iItem.isLever ) then
                              Exit( HandleCommand( TCommand.Create( COMMAND_USE, iItem ) ) );
                            Exit( HandlePickupCommand( FIO.ControllerActionHeld( CONTROLLER_MODIFIER_ALT ) ) )
                          end;
    CONTROLLER_FIRE : Exit( HandlePadFireCommand( FIO.ControllerActionHeld( CONTROLLER_MODIFIER_ALT ) ) );
    CONTROLLER_RELOAD : Exit( HandleCommand( TCommand.Create(
      Iif(
        FIO.ControllerActionHeld( CONTROLLER_MODIFIER_ALT ),
        COMMAND_ALTRELOAD,
        COMMAND_RELOAD
      )
    ) ) );
    CONTROLLER_MENU : begin
      ResetAutoTarget;
      FIO.PushLayer( TInGameMenuView.Create( Self, TDRLRuntime( FRuntime ).HOF, TDRLRuntime( FRuntime ).Help ) );
      Exit( False );
    end;
    CONTROLLER_PLAYER : begin
      if FIO.ControllerActionHeld( CONTROLLER_MODIFIER_ALT )
        then FPlayerView := FIO.PushLayer( TPlayerView.Create( Self, PLAYERVIEW_EQUIPMENT ) )
        else FPlayerView := FIO.PushLayer( TPlayerView.Create( Self, PLAYERVIEW_INVENTORY ) );
      Exit( False );
    end;
    CONTROLLER_ACTIVE : Exit( HandleCommand( TCommand.Create( COMMAND_ACTIVE ) ) );
    CONTROLLER_SWAP : if FIO.ControllerActionHeld( CONTROLLER_MODIFIER_ALT )
                        then Exit( HandleUnloadCommand( nil ) )
                        else Exit( HandleSwapWeaponCommand );
    CONTROLLER_TARGET_PREV : begin
      FIO.SetAutoTarget( FTargeting.List.Prev );
      Exit( False );
    end;
    CONTROLLER_TARGET_NEXT : begin
      FIO.SetAutoTarget( FTargeting.List.Next );
      Exit( False );
    end;
    CONTROLLER_UP : if FIO.ControllerActionHeld( CONTROLLER_MODIFIER_RUN )
      then Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '1' ) ) )
      else if FPadMoved then Exit( MoveTargetEvent( FTargeting.List.Current + NewCoord2D( 0,-1 ) ) );
    CONTROLLER_DOWN : if FIO.ControllerActionHeld( CONTROLLER_MODIFIER_RUN )
      then Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '4' ) ) )
      else if FPadMoved then Exit( MoveTargetEvent( FTargeting.List.Current + NewCoord2D( 0, 1 ) ) );
    CONTROLLER_LEFT : if FIO.ControllerActionHeld( CONTROLLER_MODIFIER_RUN )
      then Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '2' ) ) )
      else if FPadMoved then Exit( MoveTargetEvent( FTargeting.List.Current + NewCoord2D(-1, 0 ) ) );
    CONTROLLER_RIGHT : if FIO.ControllerActionHeld( CONTROLLER_MODIFIER_RUN )
      then Exit( HandleCommand( TCommand.Create( COMMAND_QUICKKEY, FTargeting.List.Current, '3' ) ) )
      else if FPadMoved then Exit( MoveTargetEvent( FTargeting.List.Current + NewCoord2D( 1, 0 ) ) );
    CONTROLLER_MODIFIER_RUN,
    CONTROLLER_MODIFIER_ALT : ;
  end;
  Exit( False );
end;

procedure TDRLSession.HardQuit;
begin
  FIO.FadeReset;
  FHardQuit := True;
  SetState( DSQuit );
end;

function TDRLSession.HandleKeyEvent( aEvent : TIOEvent ) : Boolean;
var iAction : TBindingAction;
    iInput  : TInputKey;
begin
  if aEvent.Key.Code = 0 then Exit( False );
  FIO.KeyCode := IOKeyEventToIOKeyCode( aEvent.Key );
  iAction    := FIO.GameBindings.ResolveKey( FIO.KeyCode );

  if iAction = BINDING_FORWARD_LUA then
  begin
    if aEvent.Key.Repeated then Exit( False );
    FLuaConfig.RunKey( FIO.KeyCode );
    Exit( HandleCommand( TCommand.Create( COMMAND_SKIP ) ) );
  end;

  if ( iAction < Ord( Low( TInputKey ) ) )
    or ( iAction > Ord( High( TInputKey ) ) ) then
    Exit( False );
  iInput := TInputKey( iAction );

  // Handle key-repeat
  if aEvent.Key.Repeated then
    if ( not ( iInput in [ INPUT_WAIT ] + INPUT_MOVE ) ) or
       ( FIO.Time - FLastInputTime < FPlayer.VisualTime( FPlayer.getMoveCost, AnimationSpeedMove - 2 ) ) or (FPlayer.EnemiesInVision > 0) then
      Exit( False );
  FLastInputTime := FIO.Time;

  if iInput <> INPUT_NONE then
  begin
    // Handle commands that should be handled by the UI

    if iInput in INPUT_TARGETMOVE then
    begin
      MoveTargetEvent( FTargeting.List.Current + InputDirection( iInput ) );
      Exit;
    end;

    case iInput of
//      INPUT_ESCAPE     : begin if GodMode then SetState( DSQuit ); Exit; end;
      INPUT_TARGETNEXT : begin FIO.SetAutoTarget( FTargeting.List.Next ); Exit; end;
      INPUT_ESCAPE     : begin ResetAutoTarget; FIO.PushLayer( TInGameMenuView.Create( Self, TDRLRuntime( FRuntime ).HOF, TDRLRuntime( FRuntime ).Help ) ); Exit; end;
      INPUT_QUIT       : begin FIO.PushLayer( TAbandonView.Create( Self ) ); Exit; end;
      INPUT_HELP       : begin FIO.PushLayer( THelpView.Create( FContext.Lua, TDRLRuntime( FRuntime ).Help, FModules.CoreModuleID ) ); Exit; end;
      INPUT_LOOKMODE   : begin FIO.PushLayer( TLookModeView.Create( FLevel, FPlayer ) ); Exit; end;
      INPUT_PLAYERINFO : begin FPlayerView := FIO.PushLayer( TPlayerView.Create( Self, PLAYERVIEW_CHARACTER ) ); Exit; end;
      INPUT_INVENTORY  : begin FPlayerView := FIO.PushLayer( TPlayerView.Create( Self, PLAYERVIEW_INVENTORY ) ); Exit; end;
      INPUT_EQUIPMENT  : begin FPlayerView := FIO.PushLayer( TPlayerView.Create( Self, PLAYERVIEW_EQUIPMENT ) ); Exit; end;
      INPUT_ASSEMBLIES : begin FIO.PushLayer( TAssemblyView.Create( FContext.Lua, TDRLRuntime( FRuntime ).HOF ) ); Exit; end;
      INPUT_MORE       : begin FIO.FullLook( Level.Being[FTargeting.List.Current] ); Exit; end;
      INPUT_MORESELF   : begin FIO.FullLook( FPlayer ); Exit; end;
      INPUT_LEGACYUSE  : begin FPlayerView := FIO.PushLayer( TPlayerView.CreateCommand( Self, COMMAND_USE ) ); Exit; end;
      INPUT_LEGACYDROP : begin FPlayerView := FIO.PushLayer( TPlayerView.CreateCommand( Self, COMMAND_DROP ) ); Exit; end;
      INPUT_UNLOAD     : begin HandleUnloadCommand( nil ); Exit; end;

      INPUT_MESSAGES   : begin FIO.PushLayer( TMessagesView.Create( FIO.MsgGetRecent ) ); Exit; end;

      INPUT_HARDQUIT   : begin HardQuit; Exit; end;

      INPUT_LEGACYSAVE: begin SetState( DSSaving ); Exit; end;
      INPUT_TRAITS    : begin FPlayerView := FIO.PushLayer( TPlayerView.Create( Self, PLAYERVIEW_TRAITS ) ); Exit; end;
      INPUT_RUN       : begin
        FPlayer.MultiMove.Stop;
        if FPlayer.EnemiesInVision > 0
          then FIO.Msg( 'Can''t multi-move, there are enemies present.',[] )
          else FIO.PushLayer( TRunModeView.Create( Self ) );
        Exit;
      end;

      INPUT_TOGGLEGRID   : begin FIO.ToggleGrid; Exit; end;
      INPUT_SOUNDTOGGLE  : begin FIO.Audio.ToggleSound; Exit; end;
      INPUT_MUSICTOGGLE  : begin FIO.Audio.ToggleMusic( Iif( FLevel.Music_ID <> '', FLevel.Music_ID, FLevel.ID ) ); Exit; end;
    end;
    Exit( Action( iInput ) );
  end
    else
    begin
      FIO.MsgUpDate;
      FIO.Msg('Unknown command. Press {^{$input_menu}} for menu and help.' );
    end;

  Exit( False );
end;

function TDRLSession.MoveTargetEvent( aCoord : TCoord2D ) : Boolean;
begin
  if FLevel.isProperCoord( aCoord ) then
  begin
    FTargeting.OnTarget( aCoord, True );
    FTargeting.Update( FPlayer.Vision );
    FIO.SetAutoTarget( FTargeting.List.Current );
    Exit( True );
  end;
  Exit( False );
end;

// HUD label: difficulty code, highlighted challenge abbreviations and the seed.
function TDRLSession.SeedHUDText : AnsiString;
var iChallengeText : AnsiString;
begin
  Result := ' ' + FContext.Lua.Get([ 'diff', FDifficulty, 'code' ]);
  iChallengeText := '';
  if FChallenge <> '' then
    iChallengeText += Copy( FContext.Lua.Get([ 'chal', FChallenge, 'abbr' ]), 3, MaxInt );
  if FSChallenge <> '' then
    iChallengeText += Copy( FContext.Lua.Get([ 'chal', FSChallenge, 'abbr' ]), 3, MaxInt );
  if iChallengeText <> '' then Result += '{r' + iChallengeText + '}';
  // Seeds are entered as signed numbers.
  Result += IntToStr( LongInt( FGameSeed ) );
end;

function TDRLSession.PrepareGameSeed( aRequestedSeed : Cardinal ) : Cardinal;
begin
  FGameSeed := aRequestedSeed;
  if FGameSeed = 0 then
  begin
    GameRNG.Randomize;
    FGameSeed := GameRNG.RDWord( 1, 999999 );
  end;
  GameRNG.SetSeed( FGameSeed );
  Result := GameRNG.RDWord;
end;


function TDRLSession.Run( aShowIntro : Boolean ) : TDRLSessionResult;
var iRank       : THOFRank;
    iResult     : TMenuResult;
    iEvent      : TIOEvent;
    iInput      : TInputKey;
    iCommand    : TCommand;
    iFullLoad   : Boolean;
    iChalAbbr   : Ansistring;
    iScript     : Ansistring;
    iReport     : TPagedReport;
    iMemorial   : TIOStringArray;
    iEnterNuke  : Word;
    iCrashIndex : Integer;
    iEpisodeSeed: Cardinal;
    iLevelSeed  : Cardinal;
    iLevelInfo  : TLuaTable;
begin
  Result := DSR_Quit;
  iResult    := TMenuResult.Create;
  iEpisodeSeed := 0;
  if aShowIntro then
  begin
    FIO.RunLayer( TMainMenuView.Create(
      Self, TDRLRuntime( FRuntime ).HOF, TDRLRuntime( FRuntime ).Help, TDRLRuntime( FRuntime ).ModErrors ), True );
  end;
  if FStatus.State <> DSQuit then
  begin
  FIO.LoadStop;

  FIO.StatusEffect := StatusNormal;
  FDifficulty    := 2;
  FArchAngel     := False;
  FChallenge     := '';
  FSChallenge    := '';
  FStatus.GameWon       := False;

  FIO.MsgClear;

  FIO.Audio.PlayMusic('start');
  SetState( DSMenu );
  iResult.Reset; // TODO : could reuse for same game!

  FIO.RunLayer( TMainMenuView.Create(
    Self, TDRLRuntime( FRuntime ).HOF, TDRLRuntime( FRuntime ).Help, TDRLRuntime( FRuntime ).ModErrors, MAINMENU_MENU, iResult ), True );
  if iResult.ReloadData then
  begin
    Result := DSR_ReloadData;
    FreeAndNil( iResult );
    Exit;
  end;
  Apply( iResult );
  if State = DSQuit then
  begin
    FreeAndNil( iResult );
    Exit;
  end;
  Result := DSR_Played;

  if iResult.Loaded then
  begin
    if FCrashSave
      then SetState( DSCrashLoading )
      else SetState( DSLoading );
  end
  else
  begin
    RegisterChallengeRuntimes;
    iEpisodeSeed := PrepareGameSeed( iResult.Seed );
    CreatePlayer( iResult );
  end;

  FContext.Lua.SetValue('GAME_SEED', FGameSeed);
  FIO.SetSeedText( SeedHUDText );

  if (not(State in [DSLoading, DSCrashLoading])) then
  begin
    if ( not FUserConfig.GetBoolean( 'skip_intro' ) ) and FContext.Lua.Defined( [ FModules.CoreModuleID, 'ShowIntro' ] ) then
      FContext.Lua.ProtectedCall( [ FModules.CoreModuleID, 'ShowIntro' ], [] );
    GameRNG.SetSeed( iEpisodeSeed );
    CallHook( Hook_OnCreateWorld, [QWord( iEpisodeSeed )] );
  end;
  CallHook( Hook_OnStartGame, [(State in [DSLoading, DSCrashLoading])] );

  FPlayer.Statistics.StartTimer;
  try
  repeat
    iEnterNuke := 0;
    if State <> DSLoading then
    begin
      if (FPlayer.NukeActivated > 0) then
      begin
        FPlayer.Score := FPlayer.Score + 1000;
        FPlayer.Statistics.Increase('levels_nuked');
        iEnterNuke := FPlayer.NukeActivated;
        FPlayer.NukeActivated := 0;
      end;

      FPlayer.Statistics.Update( FPlayer );
      FPlayer.NextLevelIndex;

      iLevelInfo := FContext.Lua.GetTable( [ 'player', 'episode', FPlayer.Level_Index ] );
      try
        FPlayer.Detach;
        FLevel.Init( iLevelInfo, FPlayer.Level_Index, FDifficulty );
        iScript := iLevelInfo.GetString( 'script', '' );
        iLevelSeed := iLevelInfo.GetInteger( 'seed', 0 );
      finally
        iLevelInfo.Free;
      end;

      if iLevelSeed <> 0 then GameRNG.SetSeed( iLevelSeed );
      CallHook( Hook_OnCreateLevel, [] );
      if iScript <> ''
        then
          FLevel.ScriptLevel(iScript)
        else
        begin
          FIO.Msg('You enter %s.',[ FLevel.Name ] );
          FContext.Lua.ProtectedCall( [ FModules.CoreModuleID, 'GenerateLevel' ], [] );
          FLevel.AfterGeneration;
        end;
    end;
    iFullLoad := State = DSLoading;

    FLevel.CalculateVision( FPlayer.Position, FPlayer.Vision );
    SetState( DSPlaying );
    FIO.BloodSlideDown(20);
    FIO.FadeIn( True );
    FIO.Audio.PlayMusic( Iif( FLevel.Music_ID <> '', FLevel.Music_ID, FLevel.ID ) );

    if iEnterNuke > 0 then
    begin
      if iEnterNuke = 1 then FIO.Msg('Right in the nick of time!');
      FIO.Msg('You hear a gigantic explosion above!');
      FIO.addScreenShakeAnimation( 1000, 100, 7 );
      FIO.addRumbleAnimation( 0, $8000, $4000, 300 );
    end;

    if not iFullLoad then
    begin
      EnterLevel( FLevel );
      AdvanceTime;
    end;
    FTargeting.Clear;
    PreAction;

    while ContinuePlaying do
    begin
      // No callback is running between loop iterations.
      FContext.FlushDestroyed;
      if FIO.MsgPending then
      begin
        FIO.MsgUpdate;
        Continue;
      end;

      if FQueueCommand.Command <> COMMAND_NONE then
      begin
        iCommand := FQueueCommand;
        FQueueCommand := TCommand.Create( COMMAND_NONE );
        HandleCommand( iCommand );
        if FPlayerView <> nil then
          ( FPlayerView as TPlayerView ).FinishPending;
        Continue;
      end;

      if ( FPlayer.MultiMove.Active ) then
      begin
        iInput := FPlayer.GetMultiMoveInput;
        if iInput <> INPUT_NONE then
          Action( iInput );
        Continue;
      end;

      while ( not FIO.Driver.EventPending ) and ContinuePlaying
        and ( FQueueCommand.Command = COMMAND_NONE ) and ( not FIO.MsgPending ) do
      begin
        if FPadMoveActive and ( FIO.Time >= FPadMoveNext ) then
        begin
          HandlePadMovement( False );
          Continue;
        end;
        FIO.FullUpdate;
        HandlePlayerViewSwap;
        FLastFrameTime := FIO.Driver.GetMs;
        FIO.Driver.Sleep(10);
      end;
      if not ContinuePlaying then Break;
      if ( FQueueCommand.Command <> COMMAND_NONE ) or FIO.MsgPending then Continue;

      // Guarantee a render slice even when events arrive faster than we can drain them
      // (e.g. a drifting gamepad stick spamming VEVENT_PADAXIS keeps EventPending true).
      // FIO.Time only advances during updates; use the driver clock to avoid starvation.
      if DWord( FIO.Driver.GetMs - FLastFrameTime ) >= 16 then
      begin
        FIO.FullUpdate;
        HandlePlayerViewSwap;
        FLastFrameTime := FIO.Driver.GetMs;
      end;

      if not ContinuePlaying then Break;
      if ( FQueueCommand.Command <> COMMAND_NONE ) or FIO.MsgPending then Continue;
      if not FIO.Driver.PollEvent( iEvent ) then continue;
      if FIO.OnEvent( iEvent ) then Continue;

      if (iEvent.EType = VEVENT_SYSTEM) and (iEvent.System.Code = VIO_SYSEVENT_QUIT) then
      begin
        // God mode quits outright when the window closes.
        if GodMode
           then HardQuit
           else FIO.PushLayer( TAbandonView.Create( Self, False ) );
      end;

      if not ContinuePlaying then Break;

      if iEvent.EType = VEVENT_MOUSEDOWN then HandleMouseEvent( iEvent );
      if iEvent.EType = VEVENT_KEYDOWN   then HandleKeyEvent( iEvent );
      if iEvent.EType in [ VEVENT_PADDOWN, VEVENT_PADUP, VEVENT_PADDEVICE] then
        HandlePadEvent( iEvent );
    end;

    if ( State <> DSQuit ) and FIO.MsgPending then FIO.MsgUpdate;

    // Finish the requested fade after UI dispatch, while the outgoing level exists.
    FIO.FadeWait;
    if State <> DSQuit then FIO.FadeReset;

    if State = DSNextLevel then
      LeaveLevel;

    // Finish the outgoing effects before recording an accepted outcome.
    if State = DSEnding then
    begin
      if FLevel.Flags[ LF_NUKED ]
        then FIO.WaitForAnimation( True, NukeDuration + 2000 )
        else FIO.WaitForAnimation;
      if FPlayer.Dying then
      begin
        FIO.Msg( 'You die!...' );
        FIO.RunLayer( TMoreLayer.Create( False ) );
      end;
      SetState( DSFinished );
    end;

    // Animation destructors may still access the outgoing level and its entities.
    FIO.ClearAnimations;
    if State <> DSSaving then
    begin
      if ( State = DSNextLevel ) or ( ( State = DSFinished ) and FStatus.GameWon ) then
        FPlayer.Score := FPlayer.Score + 1000;
      if State = DSFinished then
        FinishGame
      else
      begin
        FPlayer.Detach;
        FLevel.Clear;
      end;
    end;
    FIO.SetHint('');
  until (State <> DSNextLevel);
  except on e : Exception do
  begin
    EmitCrashInfo( e.Message, True );
    // God mode does not save on a crash.
    if (not GodMode) and ((FPlayer.Statistics['crash_count'] = 0) or{thelaptop: Vengeance is MINE} (FDifficulty < DIFF_NIGHTMARE)) then
    begin
      try
        iCrashIndex := FContext.Lua.Get( [ 'player', '__props', 'crash_index' ], 0 );
      except
        iCrashIndex := 0;
      end;
      if iCrashIndex > 0
        then FPlayer.Level_Index := iCrashIndex - 1
        else if FPlayer.Level_Index <> 1 then FPlayer.NextLevelIndex;
      FPlayer.Statistics.Increase('crash_count');
      WriteSaveFile( True );
    end;
    raise;
  end;
  end;

  FIO.FadeReset;

  if State = DSSaving then
  begin
    WriteSaveFile( False );
    if FOpenStore then OpenJHCPage;
  end;

  // The ending hook may confirm the outcome over the finished level.
  if State = DSFinished then
  begin
    if FStatus.GameWon then
    begin
      ShowEnding;
      FIO.FadeLevel( 1.0 );
    end
    else
    begin
      FIO.Audio.PlayMusic( 'bunny' );
      FIO.FadeLevel( 0.0 );
    end;

    // Include messages from the result and ending hooks before reading history.
    if FIO.MsgPending then FIO.MsgUpdate;
    iMemorial := GenerateMemorial;
    FMemorial := TPagedReport.Create( 'Post mortem', False );
    FMemorial.Add( iMemorial, 'mortem.txt' );

    FPlayer.Detach;
    FLevel.Clear;
  end;

  if State = DSFinished then
  begin
    if TDRLRuntime( FRuntime ).HOF.RankCheck( FStore, iRank ) then
    begin
      FIO.RunLayer( TRankUpView.Create( FContext.Lua, iRank ), True );
    end;
    if FMemorial <> nil then
    begin
      iReport := FMemorial;
      FMemorial := nil; // Ownership passes to the view.
      FIO.RunLayer( TPagedView.Create( iReport ), True );
    end;
    iChalAbbr := '';
    if FChallenge <> '' then iChalAbbr := FContext.Lua.Get(['chal',FChallenge,'abbr']);
    FIO.RunLayer( TPagedView.Create( TDRLRuntime( FRuntime ).HOF.GetPagedScoreReport, iChalAbbr ), True );
  end;

  FIO.BloodSlideDown(20);
  ReleasePlayer;

  if FHardQuit then
    Result := DSR_Quit
  else if FReloadData then
    Result := DSR_ReloadData;
  end;
  FreeAndNil( iResult );
end;

procedure TDRLSession.CreatePlayer ( aResult : TMenuResult ) ;
var iName : AnsiString;
begin
  ReleasePlayer;
  FLevel.Particles.BindUIDs( nil );
  FContext.BindUIDs( nil );
  FContext.Lua.Context.BindUIDs( nil );
  FreeAndNil( FUIDStore );
  FUIDStore := TUIDStore.Create;
  FLevel.Particles.BindUIDs( FUIDStore );
  FContext.BindUIDs( FUIDStore );
  FContext.Lua.Context.BindUIDs( FUIDStore );
  SetPlayer( TPlayer.Create( FContext, GameRNG ) );
  FLevel.Place( FPlayer, NewCoord2D(4,4) );
  FPlayer.Klass := aResult.Klass;

  iName := FixedPlayerName;
  if iName <> '' then
    FPlayer.Name := iName
  else
    if aResult.Name = ''
      then FPlayer.Name := FContext.Lua.ProtectedCall([FModules.CoreModuleID,'GetRandomName'],[])
      else FPlayer.Name := aResult.Name;

  if FContext.Lua.Defined(['klasses',FPlayer.Klass,'OnCreate']) then
    FContext.Lua.ProtectedCall(['klasses',FPlayer.Klass,'OnCreate'], [ FPlayer ] );
  CallHook(Hook_OnCreatePlayer,[]);
  FPlayer.Traits.Upgrade( FPlayer.Klass, aResult.Trait );
  FPlayer.UpdateVisual;
end;

function TDRLSession.LoadSaveFile: Boolean;
var iStream    : TStream;
    iRecreate  : Boolean;
    iModule    : Ansistring;
    iGameRNG   : TRNG;
begin
  FSaveMismatch := Default( TSaveVersions );
  iRecreate := False;
  iStream   := nil;
  iGameRNG  := nil;
  try
    try
      iStream := TGZFileStream.Create( FPaths.ModuleUserPath + 'save',gzOpenRead );
      //      Stream := TDebugStream.Create( Stream );
      iModule := iStream.ReadAnsiString;
      if iModule <> FModules.CoreModuleID then Exit( False );

      FSaveMismatch.Engine := iStream.ReadAnsiString;
      if FSaveMismatch.Engine <> TDRLLua( FContext.Lua ).Info.EngineSave then Exit( False );

      FSaveMismatch.Module := iStream.ReadAnsiString;
      if FSaveMismatch.Module <> TDRLLua( FContext.Lua ).Info.ModuleSave then Exit( False );

      FSaveMismatch.ModString := iStream.ReadAnsiString;
      if FSaveMismatch.ModString <> FModules.ModString then Exit( False );

      FSaveMismatch := Default( TSaveVersions );

      FIO.ClearAnimations;
      ReleasePlayer;
      FLevel.Particles.BindUIDs( nil );
      FContext.BindUIDs( nil );
      FContext.Lua.Context.BindUIDs( nil );
      FreeAndNil( FUIDStore );
      FUIDStore        := TUIDStore.CreateFromStream( iStream );
      FLevel.Particles.BindUIDs( FUIDStore );
      FContext.BindUIDs( FUIDStore );
      FContext.Lua.Context.BindUIDs( FUIDStore );
      FStatus.GameWon         := iStream.ReadByte <> 0;
      FDifficulty      := iStream.ReadByte;
      FChallenge       := iStream.ReadAnsiString;
      FArchAngel       := iStream.ReadByte <> 0;
      FSChallenge      := iStream.ReadAnsiString;

      FContext.Lua.SetValue('DIFFICULTY', FDifficulty);
      FContext.Lua.SetValue('CHALLENGE',  FChallenge);
      FContext.Lua.SetValue('SCHALLENGE', FSChallenge);
      FContext.Lua.SetValue('ARCHANGEL', FArchAngel);
      RegisterChallengeRuntimes;

      FGameSeed   := iStream.ReadDWord;
      FSeededGame := iStream.ReadBool;
      iGameRNG := TRNG.CreateFromStream( iStream );
      FLevel.BindGameRNG( iGameRNG );
      FRuntime.ReplaceGameRNG( iGameRNG );

      SetPlayer( TPlayer.CreateFromStream( iStream, FContext, FData.Perks ) );
      FCrashSave := iStream.ReadByte <> 0;

      if not FCrashSave then
      begin
        ReleaseLevel;
        iRecreate := True;
        SetLevel( TLevel.CreateFromStream( iStream, FContext, GameRNG, FData ) );
        FLevel.Place( FPlayer, FPlayer.Position );
        FLevel.Particles.ReadFromStream( iStream );
        FIO.ReadPresentation( iStream );
      end;
    finally
      FreeAndNil( iGameRNG );
      FreeAndNil( iStream );
    end;
    DeleteFile( FPaths.ModuleUserPath + 'save' );

    FIO.Msg('Game loaded.');

    if FPlayer.Dying then
      raise EException.Create('Player in save file is dead anyway.');
    LoadSaveFile := True;
    FPadMoved    := True;
  except
    on e : Exception do
    begin
      Log('Save file corrupted! Error while loading : '+ e.message );
      DeleteFile( FPaths.ModuleUserPath + 'save' );
      LoadSaveFile := False;
      if iRecreate then
      begin
        ReleaseLevel;
        SetLevel( TLevel.Create( FContext, GameRNG, FData ) );
      end;
    end;
  end;
end;

// TODO: cleanup and remove
function CopyFileSimple( const aSrc, aDest: Ansistring ): Boolean;
var aInS, aOutS: TFileStream;
begin
  Result := False;
  try
    aInS  := TFileStream.Create(aSrc,  fmOpenRead or fmShareDenyWrite);
    try
      aOutS := TFileStream.Create(aDest, fmCreate);
      try
        aOutS.CopyFrom(aInS, 0);
        Result := True;
      finally
        aOutS.Free;
      end;
    finally
      aInS.Free;
    end;
  except
  end;
end;


procedure TDRLSession.WriteSaveFile( aCrash : Boolean );
var Stream : TStream;
begin
  FPlayer.Statistics.OnSaveFile;

  Stream := TGZFileStream.Create( FPaths.ModuleUserPath + 'save',gzOpenWrite );
  //      Stream := TDebugStream.Create( Stream );

  Stream.WriteAnsiString( FModules.CoreModuleID );
  Stream.WriteAnsiString( TDRLLua( FContext.Lua ).Info.EngineSave );
  Stream.WriteAnsiString( TDRLLua( FContext.Lua ).Info.ModuleSave );
  Stream.WriteAnsiString( FModules.ModString );
  FUIDStore.WriteToStream( Stream );
  if FStatus.GameWon   then Stream.WriteByte( 1 ) else Stream.WriteByte( 0 );
  Stream.WriteByte( FDifficulty );
  Stream.WriteAnsiString( FChallenge );
  if FArchAngel then Stream.WriteByte( 1 ) else Stream.WriteByte( 0 );
  Stream.WriteAnsiString( FSChallenge );
  Stream.WriteDWord( FGameSeed );
  Stream.WriteBool( FSeededGame );
  GameRNG.WriteToStream( Stream );

  FPlayer.WriteToStream(Stream);
  FPlayer.Detach;
  if aCrash
    then Stream.WriteByte( 1 )
    else Stream.WriteByte( 0 );

  if not aCrash then
  begin
    FLevel.WriteToStream( Stream );
    FLevel.Particles.WriteToStream( Stream );
    FIO.WritePresentation( Stream );
  end;

  FreeAndNil( Stream );
  FLevel.Clear;
  if FOpenStore then
    CopyFileSimple( FPaths.ModuleUserPath + 'save', FPaths.ModuleUserPath + 'savedemo' );
end;

function TDRLSession.SaveExists : Boolean;
begin
  Exit( FileExists( FPaths.ModuleUserPath + 'save' ) );
end;

destructor TDRLSession.Destroy;
begin
  FreeAndNil( FMemorial );
  ReleaseLevel;
  ReleasePlayer;
  FreeAndNil( FTargeting );
  // The initial Session shell can be destroyed before Lua has been created.
  if FContext.Lua <> nil then
  begin
    TDRLLua( FContext.Lua ).BindNodeContext( nil );
    FContext.Lua.Context.BindUIDs( nil );
  end;
  FreeAndNil( FUIDStore );
  FreeAndNil( FContext );
  FreeAndNil( FStatus );
  Log('DRL destroyed.');
  inherited Destroy;
end;

// Session-bound native callbacks capture the owner's current-session slot as
// upvalue 1, so functions cached by Lua always act on the active Session.
function ActiveSession( L : PLua_State ) : TDRLSession; inline;
begin
  Exit( PDRLSession( lua_touserdata( L, lua_upvalueindex( 1 ) ) )^ );
end;

function lua_game_win( L : PLua_State ) : Integer; cdecl;
begin
  ActiveSession( L ).WinGame;
  Result := 0;
end;

function lua_game_has_won( L : PLua_State ) : Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init( L );
  iState.Push( ActiveSession( L ).GameWon );
  Result := 1;
end;

function lua_game_is_playing( L : PLua_State ) : Integer; cdecl;
var iState   : TLuaGameStack;
    iSession : TDRLSession;
begin
  iState.Init( L );
  iSession := ActiveSession( L );
  // The level exists whenever the run is playing.
  iState.Push( ( iSession.State = DSPlaying ) and iSession.FLevel.IsActive );
  Result := 1;
end;

function lua_game_exit( L : PLua_State ) : Integer; cdecl;
var iState   : TLuaGameStack;
    iSession : TDRLSession;
begin
  iState.Init( L );
  if not ( iState.IsNil( 1 ) or iState.IsNumber( 1 ) ) then
    iState.Error( 'game.exit - expected a level index or nil!' );
  iSession := ActiveSession( L );
  iSession.ExitLevel( iState.IsNumber( 2 ), iState.ToFloat( 2, 0.0 ) );
  iSession.FPlayer.SCount := 4000;
  if iState.IsNumber( 1 ) then
    iSession.FPlayer.Level_Index := iState.ToInteger( 1 ) - 1;
  Result := 0;
end;

function lua_game_reset_level( L : PLua_State ) : Integer; cdecl;
begin
  ActiveSession( L ).ResetLevel;
  Result := 0;
end;

function lua_game_post_regenerate( L : PLua_State ) : Integer; cdecl;
begin
  ActiveSession( L ).PostRegenerateLevel;
  Result := 0;
end;

function lua_game_level_up( L : PLua_State ) : Integer; cdecl;
begin
  ActiveSession( L ).LevelUpPlayer;
  Result := 0;
end;

function lua_game_choose_trait( L : PLua_State ) : Integer; cdecl;
begin
  ActiveSession( L ).ChoosePlayerTrait;
  Result := 0;
end;

function lua_statistics_get( L : PLua_State ) : Integer; cdecl;
var iState  : TLuaGameStack;
    iPlayer : TPlayer;
begin
  iState.Init( L );
  iPlayer := ActiveSession( L ).FPlayer;
  iPlayer.Statistics.Update( iPlayer );
  // Unused parameter #1 is self
  iState.Push( iPlayer.Statistics[ iState.ToString( 2 ) ] );
  Result := 1;
end;

function lua_statistics_set( L : PLua_State ) : Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init( L );
  // Unused parameter #1 is self
  ActiveSession( L ).FPlayer.Statistics.Assign( iState.ToString( 2 ), iState.ToInteger( 3 ) );
  Result := 0;
end;

function lua_statistics_inc( L : PLua_State ) : Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init( L );
  ActiveSession( L ).FPlayer.Statistics.Increase( iState.ToString( 1 ), iState.ToInteger( 2 ) );
  Result := 0;
end;

function lua_game_time( L : PLua_State ) : Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init( L );
  iState.Push( ActiveSession( L ).FPlayer.Statistics.GameTime );
  Result := 1;
end;

function lua_game_save_and_quit( L : PLua_State ) : Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init( L );
  ActiveSession( L ).FOpenStore := iState.ToBoolean( 1 );
  ActiveSession( L ).FIO.FadeOut( 0.5 );
  ActiveSession( L ).SetState( DSSaving );
  Result := 0;
end;

function lua_game_reset_auto_target( L : PLua_State ) : Integer; cdecl;
begin
  ActiveSession( L ).ResetAutoTarget;
  Result := 0;
end;

const lua_game_lib : array[0..11] of luaL_Reg = (
  ( name : 'win';               func : @lua_game_win ),
  ( name : 'exit';              func : @lua_game_exit ),
  ( name : 'has_won';           func : @lua_game_has_won ),
  ( name : 'is_playing';        func : @lua_game_is_playing ),
  ( name : 'reset_level';       func : @lua_game_reset_level ),
  ( name : 'post_regenerate';   func : @lua_game_post_regenerate ),
  ( name : 'level_up';          func : @lua_game_level_up ),
  ( name : 'choose_trait';      func : @lua_game_choose_trait ),
  ( name : 'time';              func : @lua_game_time ),
  ( name : 'save_and_quit';     func : @lua_game_save_and_quit ),
  ( name : 'reset_auto_target'; func : @lua_game_reset_auto_target ),
  ( name : nil;                 func : nil )
);

const lua_statistics_lib : array[0..1] of luaL_Reg = (
  ( name : 'inc';        func : @lua_statistics_inc ),
  ( name : nil;         func : nil )
);

class procedure TDRLSession.RegisterLuaAPI( aLua : TLua; aActive : PDRLSession );
begin
  // aActive is borrowed from the owner and must outlive the Lua state.
  lua_pushlightuserdata( aLua.Raw, aActive );
  aLua.Register( 'game', lua_game_lib, 1 );
  lua_pushlightuserdata( aLua.Raw, aActive );
  aLua.Register( 'statistics', lua_statistics_lib, 1 );
  lua_pushlightuserdata( aLua.Raw, aActive );
  aLua.RegisterMetaTable( 'statistics', @lua_statistics_get, @lua_statistics_set, 1 );
end;

end.
