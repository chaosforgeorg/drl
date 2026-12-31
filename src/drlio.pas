{$INCLUDE drl.inc}
{
 ----------------------------------------------------
Copyright (c) 2002-2025 by Kornel Kisielewicz
----------------------------------------------------
}
unit drlio;
interface
uses {$IFDEF WINDOWS}windows,{$ENDIF} classes, sysutils,
     vluagamestack, vio, vbindings, viorl, vrltools, vluaconfig, vglquadrenderer, vstoreinterface, vtextures, vtigstyle, vlua, viotypes, vioevent, vioconsole, vgenerics, vutil, vdf, vluaentitynode, vluamapnode,
     dfdata, dfthing, dfitem, dfbeing, dfplayer, dflevel, drlaudio, drlkeybindings, drlcontrollerbindings, drlloadingview, drlmodule,
     drlconfig, drlconfiguration, drlvisual, drlpresentation;

const TIG_EV_NONE      = 0;
      TIG_EV_INVENTORY = 2;
      TIG_EV_EQUIPMENT = 3;
      TIG_EV_CHARACTER = 4;
      TIG_EV_TRAITS    = 5;
      TIG_EV_MORE      = 6;
      TIG_EV_MORESELF  = 7;
      //TIG_EV_QUICK_0   = 10;
      //TIG_EV_QUICK_1   = 11;
      //TIG_EV_QUICK_2   = 12;
      //TIG_EV_QUICK_3   = 13;
      //TIG_EV_QUICK_4   = 14;
      //TIG_EV_QUICK_5   = 15;
      //TIG_EV_QUICK_6   = 16;
      //TIG_EV_QUICK_7   = 17;
      //TIG_EV_QUICK_8   = 18;
      //TIG_EV_QUICK_9   = 19;

      TIG_EV_RESTART   = 100;

type TASCIIImageMap       = specialize TGObjectHashMap<TIOStringArray>;
type TStringHashMap       = specialize TGHashMap< AnsiString >;

// User settings that change how the game is presented and controlled with
// the mouse and gamepad; IO reloads them on every Reconfigure.
type TIOSettings = record
  Flash             : Boolean;
  Glow              : Boolean;
  Fade              : Boolean;
  ScreenShake       : Boolean;
  BloodPulse        : Boolean;
  ItemDropAnimation : Boolean;
  AnimationBlending : Boolean;
  Mouse             : Boolean;
  MouseEdgePan      : Boolean;
  GamepadRumble     : Boolean;
  StickMenuNav      : Boolean;
  WaitSound         : Boolean;
  GroupMessages     : Boolean;
  MorePrompt        : Boolean;
  HideHints         : Boolean;
  EquipPickupSound  : Boolean;
  ColoredInventory  : Boolean;
end;

// Presentation options from config.lua; IO copies them from each loaded
// config, which the runtime replaces on every data load.
type TIOOptions = record
  HighASCII      : Boolean;
end;

// Architectural boundary: adapts shared roguelike presentation mechanics to DRL policy and its active session.
type TDRLIO = class( TIORL, IDRLPresentation )
  // aSettings is borrowed from the runtime, which outlives IO; aConfig is the
  // Lua config at construction, replaced later through Configure.
  constructor Create( aSettings : TDRLConfiguration; aConfig : TDRLConfig ); reintroduce;
  procedure Reset; virtual;
  procedure SetSeedText( const aText : AnsiString );
  // Sets up rendering; graphics mode loads its fonts from the core module.
  procedure Initialize( aCoreModule : TDRLModule ); virtual; abstract;
  procedure Initialize( iRenderer : TIOConsoleRenderer );
  // Reloads the settings, then applies the configuration.
  procedure Reconfigure( aConfig : TLuaConfig );
  procedure Configure( aConfig : TDRLConfig; aReload : Boolean ); overload; virtual;
  procedure RunLayer( aLayer : TIOLayer; aHideHUD : Boolean = False ); reintroduce;
  procedure FadeLevel( aFadeTime : Single = 0.0 );
  procedure PreUpdate; override;
  // The visual map exists while both a level and a player are set: it
  // presents the level's terrain as the player perceives it.
  procedure SetLevel( aLevel : TLuaMapNode ); override;
  procedure SetPlayer( aPlayer : TLuaEntityNode ); override;
  // Also ends the visual map's holds and fades, which the cleared
  // animations were presenting.
  procedure ClearAnimations; override;
  destructor Destroy; override;
  procedure Screenshot;

  procedure EventMore;

  procedure LoadStart;
  function LoadCurrent : DWord;
  procedure LoadProgress( aProgress : DWord );
  procedure LoadStop;
  procedure Update( aMSec : DWord ); override;
  procedure PlaySound( aSoundID : Word; aCoord : TCoord2D; aDelay : DWord = 0 );
  function ResolveSoundID( const aResolveIDs : array of AnsiString ) : Word;
  // Acknowledges a wait command, if the player wants a sound for it.
  procedure PlayWaitSound;

  function EventToUIInput( const aEvent : TIOEvent ) : Integer; override;
  function CommandEventPending : Boolean;

  procedure SetHint( const aText : AnsiString );
  // Animations and the level view follow the run state; nil without a Session.
  // The runtime's store; IO pumps its platform callbacks each update.
  procedure BindStore( aStore : TStoreInterface );
  procedure BindRunStatus( aStatus : TRunStatus );
  // The Session's auto-target list; nil without a Session.
  procedure BindAutoTarget( aList : TAutoTarget );

  procedure Focus( aCoord: TCoord2D ); virtual;
  procedure FinishTargeting; virtual;
  // Map-view operations; the console IO has no map view to change.
  procedure SetLookTarget( aTarget : TCoord2D ); virtual;
  procedure ToggleGrid; virtual;
  // Paces one step of a multi-move; the console shows each step.
  procedure PaceMultiMove; virtual;
  // The map cell under a device point; off the map without a map view.
  function DevicePointToCoord( aPoint : TPoint ) : TCoord2D; virtual;

  procedure LookDescription( aWhere : TCoord2D );

  procedure MsgUpDate; override;
  procedure ErrorReport( const aText : AnsiString );

  procedure ASCIILoader( aStream : TStream; aName : Ansistring; aSize : DWord );

  procedure BloodSlideDown( aDelayTime : Word ); virtual;

  procedure WaitForAnimation( aStrict : Boolean = True; aBudget : DWord = 2000 ); virtual;
  procedure Blink( aColor : Byte; aDuration : Word = 100; aDelay : DWord = 0); virtual; abstract;
  procedure addScreenShakeAnimation( aDuration : DWord; aDelay : DWord; aStrength : Single; aDirection : TDirection ); virtual;
  procedure addScreenShakeAnimation( aDuration : DWord; aDelay : DWord; aStrength : Single );
  procedure addMoveAnimation( aDuration : DWord; aDelay : DWord; aThing : TThing; aFrom, aTo : TCoord2D; aWipeBump : Boolean; aFinishBeforeNext : Boolean = False ); virtual;
  procedure addBumpAnimation( aDuration : DWord; aDelay : DWord; aBeing : TBeing; aFrom, aTo : TCoord2D; aAmount : Single ); virtual;
  procedure addScreenMoveAnimation( aDuration : DWord; aTo : TCoord2D; aDelay : DWord = 0 ); virtual;
  procedure addCellAnimation( aDuration : DWord; aDelay : DWord; aCoord : TCoord2D; aSprite : TSprite; aValue : Integer ); virtual;
  procedure addItemAnimation( aDuration : DWord; aDelay : DWord; aItem : TItem; aValue : Integer ); virtual;
  procedure addKillAnimation( aDuration : DWord; aDelay : DWord; aBeing : TBeing; aKind : TKillAnimation = KillAnimDeath ); virtual;
  procedure addMissileAnimation( aDuration : DWord; aDelay : DWord; aSource, aTarget : TCoord2D; aColor : Byte; aPic : Char; aDrawDelay : Word; aSprite : TSprite; aRay : Boolean = False; aTrailNID : Word = 0 ); virtual; abstract;
  procedure addMarkAnimation( aDuration : DWord; aDelay : DWord; aCoord : TCoord2D; aSprite : TSprite; aColor : Byte; aPic : Char ); reintroduce; virtual; abstract;
  procedure addFXAnimation( aDuration : DWord; aDelay : DWord; aCoord : TCoord2D; aSprite : TSprite ); virtual;
  procedure addParticleBurstAnimation( aDelay : DWord; aEmitterID : Word; aPosition : TCoord2D;
    aDirection : TDirection; aCount : Word; aDistanceScale, aSpreadScale : Single ); virtual;
  procedure addSoundAnimation( aDelay : DWord; aPosition : TCoord2D; aSoundID : DWord ); virtual; abstract;
  procedure addRumbleAnimation( aDelay : DWord; aLow, aHigh : Word; aDuration : DWord );
  procedure Explosion( aDelay : Integer; aWhere : TCoord2D; const aData : TExplosionData; const aCells : array of TCoord2D ); reintroduce; virtual;
  procedure HoldCell( const aCoord : TCoord2D; aDelay : Integer );
  // Decals exist only where they are drawn; this IO has none.
  procedure BloodDecal( aPosition : TCoord2D; aFrom : TDirection; aAmount : LongInt; aRange : Single; aDelay : Integer ); virtual;
  procedure ClearDecals( const aCoord : TCoord2D ); virtual;
  procedure IDRLPresentation.Clear = ClearLevel;
  procedure ClearLevel; virtual;
  // Saves and loads the presentation state of the level as one block, which
  // an IO that keeps none skips.
  procedure WritePresentation( aStream : TStream );
  procedure ReadPresentation( aStream : TStream );
  // Each IO presents a thing added or removed under a delay with its clips.
  procedure HideThing( aThing : TThing; aDelay : Integer ); virtual; abstract;
  procedure LingerThing( aThing : TThing; aDelay : Integer ); virtual; abstract;
  procedure PulseBlood( aValue : Single ); virtual;
  // Reads ui.engine_sprites after a data load.
  procedure LoadEngineSprites( aLua : TLua );
  function IDRLPresentation.EngineSprites = GetEngineSprites;
  function GetEngineSprites : TEngineSprites;
  function EquipSound : AnsiString;
  // Menu colour of an item, light gray when inventory colouring is off.
  function ItemMenuColor( aItem : TItem ) : Byte;
  procedure PainWindow( aDelay : Integer; out aFrom, aUntil : QWord );

  // IO outlives Lua; its natives capture it as upvalue 1.
  procedure RegisterLuaAPI( aLua : TLua ); virtual;
  // Module graphics, from a WAD or a module folder; graphics IO only.
  procedure LoadGraphics( aData : TVDataFile ); virtual; overload;
  procedure LoadGraphics( const aPath : AnsiString ); virtual; overload;
  // Finish module uploads and GPU warm-up while the loading screen is active.
  procedure PrepareGraphics; virtual;

  function PushLayer( aLayer : TIOLayer ) : TIOLayer; override;
  procedure PreAction;
  procedure EnterLevel( aCoord : TCoord2D ); virtual;
  procedure FinishLayers; override;
  procedure Clear; override;
  function OnEvent( const aEvent : TIOEvent ) : Boolean; override;

  function ShiftHeld      : Boolean;  virtual;

  // Gamepad
  function ResolveControllerAction( aButton : TIOPadButton; out aAction : TControllerAction ) : Boolean;
  function ControllerActionHeld( aAction : TControllerAction ) : Boolean;
  function GetPadLDir     : TCoord2D; virtual;
  function IsGamepad      : Boolean;  virtual;

  // Fade control
  procedure FadeIn( aForce : Boolean = False ); virtual;
  procedure FadeOut( aTime : Single = 0.5; aWait : Boolean = False ); virtual;
  procedure FadeReset; virtual;
  procedure FadeWait; virtual;

  procedure RenderUIBackgroundBlock( aUL, aBR : TIOPoint; aOpacity : Single = 0.85; aZ : Integer = 0 ); virtual;
  procedure RenderUIBackground( aTexture : TTextureID; aZ : Integer = 0 ); virtual;
  procedure FullLook( aThing : TThing );
  procedure SetTarget( aTarget : TCoord2D; aColor : Byte; aRange : Byte ); virtual; abstract;
  procedure SetAutoTarget( aTarget : TCoord2D ); virtual;
  function ResolveSub( const aID : Ansistring ) : Ansistring;
  // Asks for the core module to run; returns its ID.
  function RunModuleChoice( aModules : TModuleList ) : AnsiString;
  // Returns True when the player chooses to continue with outdated mods.
  function RunModuleAPIWarning( aModules : TModuleList ) : Boolean;
private
  function GetHeartbeatVolume : Integer;
  procedure LoadSettings;
  procedure ReadOptions( aConfig : TDRLConfig );
protected
  // Runs a modal launch-time layer before IO is initialized.
  procedure RunLauncherLayer( aLayer : TIOLayer ); virtual;
  // Applies the configuration once the settings are current.
  procedure DoReconfigure( aConfig : TLuaConfig ); virtual;
  // Rumbles now or after aDelay; called only when rumble is enabled and a gamepad is in use.
  procedure QueueRumble( aDelay : DWord; aLow, aHigh : Word; aDuration : DWord ); virtual;
  procedure UpdateStyles;
  // One cell of an explosion, reached after aDelay. aSeen is whether the
  // player sees the cell now, which a renderer may refine when drawing.
  procedure ExplosionMark( aCoord : TCoord2D; const aData : TExplosionData; aDelay : DWord; aSeen : Boolean ); virtual; abstract;
  // The explosion's particle emitter at aWhere, started after aDelay.
  procedure ExplosionEmitter( aWhere : TCoord2D; const aData : TExplosionData; aDelay : DWord ); virtual; abstract;
  // Advances the visual map's presentation time and follows the level.
  procedure UpdatePresentation( aMSec : DWord );
  // A level is presented: the visual map exists and the run is in play.
  // Level clips borrow the visual map, so they are added only then.
  function CanAnimateLevel : Boolean;
  // The visual map still differs from the level.
  function PresentationBusy : Boolean;
  // Called after the visual map was replaced; renderers attach to it.
  procedure VisualChanged; virtual;
  // The presentation block's contents; the default keeps nothing and
  // ignores what it reads.
  procedure WritePresentationData( aStream : TStream ); virtual;
  procedure ReadPresentationData( aStream : TStream ); virtual;
  procedure DrawHud; virtual;
  function ScreenshotCallback( aEvent : TIOEvent ) : Boolean;
protected
  FAudio       : TDRLAudio;
  FUserConfig  : TDRLConfiguration; // Borrowed from the runtime, which outlives IO.
  FSettings    : TIOSettings;
  FOptions     : TIOOptions;
  FEngine      : TEngineSprites;
  FEffect      : TStatusEffect;
  FTime        : QWord;
  FLoading     : TLoadingView;
  FMTarget     : TCoord2D;
  FLastTarget  : TCoord2D;
  FASCII       : TASCIIImageMap;
  FStore       : TStoreInterface; // Borrowed from the runtime.
  FSShotPath   : AnsiString;
  FRunStatus   : TRunStatus; // Borrowed from the Session, released with it.
  FAutoTarget  : TAutoTarget; // Borrowed from the Session, released with it.

  FHudEnabled  : Boolean;
  FTargeting   : Boolean;
  FNarrowMode  : Boolean;
  FHint        : AnsiString;
  FHintOverlay : AnsiString;
  FHintTarget  : AnsiString;
  FHintStatus  : AnsiString;
  FCachedAmmo  : Integer;

  FSeedHUDText   : AnsiString;
  FSeedHUDOffset : Integer;

  // Textmode only
  FTargetEnabled  : Boolean;

  // String subs
  FKeySubMap      : TStringHashMap;
  FPadSubMap      : TStringHashMap;

  FTIGDefault     : TTIGStyle;

  // The presented level; exists while a level and a player are set.
  FVisual         : TDRLVisualMap;
private
  // Replaces the visual state after the level or player changed.
  procedure RebuildVisual;
public
  property KeyCode      : TIOKeyCode      read FKeyCode    write FKeyCode;
  property Audio        : TDRLAudio       read FAudio;
  property Settings     : TIOSettings     read FSettings;
  property Options      : TIOOptions      read FOptions;
  property EngineSprites : TEngineSprites read FEngine;
  // Screen tint from the player's perks; the Session sets it before each action.
  property StatusEffect : TStatusEffect   read FEffect     write FEffect;
  property MTarget      : TCoord2D        read FMTarget    write FMTarget;
  property ASCII        : TASCIIImageMap  read FASCII;
  property HintOverlay  : AnsiString      read FHintOverlay write FHintOverlay;
  property Targeting    : Boolean         read FTargeting   write FTargeting;
  property HintStatus   : AnsiString      read FHintStatus  write FHintStatus;
  property Time         : QWord           read FTime;
  property NarrowMode   : Boolean         read FNarrowMode;
  property Store        : TStoreInterface read FStore;
  // Folder for F9/F10 screenshots; empty until the module's user paths exist.
  property SShotPath    : AnsiString      read FSShotPath write FSShotPath;
  property RunStatus    : TRunStatus      read FRunStatus;
  property AutoTarget   : TAutoTarget     read FAutoTarget;
  property Visual       : TDRLVisualMap   read FVisual;
  function GetPlayer : TPlayer;
  function GetLevel : TLevel;
  // The Session's player and level, set through SetPlayer and SetLevel.
  property Player       : TPlayer         read GetPlayer;
  property Level        : TLevel          read GetLevel;

  // Textmode only
  property TargetEnabled : Boolean        read FTargetEnabled write FTargetEnabled;
end;

// Base for layers that use DRL's IO; IO is the owner, set when the layer is
// pushed, so it is available from Setup on.
type TDRLLayer = class( TIOLayer )
protected
  function GetIO : TDRLIO;
public
  property IO : TDRLIO read GetIO;
end;

// Reports a crash to the player once per process; later calls do nothing.
procedure EmitCrashInfo( const aInfo : AnsiString; aInGame : Boolean  );

implementation

uses math, video, dateutils,
     vsound, vlualibrary, vluastate, vuid, vlog, vdebug, vmath, vglconsole, vtig, vtigio, vvector,
     drluibindings, drlmoreview, drlchoiceview, drlmodulechoiceview, drlhudviews, drlplotview;

// Messages kept in the message history.
const MessageBufferSize = 100;

{
procedure OutPutRestore;
var vx,vy : byte;
begin
  if GraphicsVersion then Exit;
  for vx := 1 to 80 do for vy := 1 to 25 do VideoBuf^[(vx-1)+(vy-1)*ScreenSizeX] := GFXCapture[vy,vx];
end;
}

//type TGFXScreen = array[1..25,1..80] of Word;
//var  GFXCapture : TGFXScreen;


procedure TDRLIO.BloodSlideDown( aDelayTime : Word );
{
const BloodPic : TPictureRec = (Picture : ' '; Color : 16*Red);
var Temp  : TGFXScreen;
    Blood : TGFXScreen;
    vx,vy : byte;
}
begin
{
  for vx := 1 to 80 do for vy := 1 to 25 do Temp [vy,vx] := VideoBuf^[(vx-1)+(vy-1)*ScreenSizeX];
  OutputRestore;
  FillWord(Blood,25*80,Word(BloodPic));
  SlideDown(DelayTime,Blood);
  SlideDown(DelayTime,Temp);
}
end;

procedure TDRLIO.WaitForAnimation( aStrict : Boolean = True; aBudget : DWord = 2000 );
begin
  if ( FRunStatus = nil ) or not ( FRunStatus.State in [ DSPlaying, DSEnding ] ) then
  begin
    if MsgPending then MsgUpdate;
    Exit;
  end;
  if not WaitForAnimationCompletion( aStrict, aBudget ) then
    Log( LOGWARN, 'Emergency animation break!' );
  if aStrict then ClearAnimations;
end;

procedure TDRLIO.SetLevel( aLevel : TLuaMapNode );
begin
  inherited SetLevel( aLevel );
  RebuildVisual;
end;

procedure TDRLIO.SetPlayer( aPlayer : TLuaEntityNode );
begin
  inherited SetPlayer( aPlayer );
  RebuildVisual;
end;

procedure TDRLIO.RebuildVisual;
var iOutgoing : TDRLVisualMap;
begin
  // Clips borrow the outgoing state, which is not synchronized again: its
  // level may already have lost its player.
  iOutgoing := FVisual;
  FVisual   := nil;
  ClearAnimations;
  iOutgoing.Free;
  if ( FLevel <> nil ) and ( FPlayer <> nil ) then
    FVisual := TDRLVisualMap.Create( FLevel as TLevel );
  VisualChanged;
end;

procedure TDRLIO.VisualChanged;
begin
end;

procedure TDRLIO.ClearAnimations;
begin
  inherited ClearAnimations;
  if FVisual <> nil then FVisual.Synchronize;
end;

procedure TDRLIO.UpdatePresentation( aMSec : DWord );
begin
  if FVisual <> nil then FVisual.Update( aMSec );
end;

function TDRLIO.PresentationBusy : Boolean;
begin
  Exit( ( FVisual <> nil ) and FVisual.Busy );
end;

function TDRLIO.CanAnimateLevel : Boolean;
begin
  Exit( ( FVisual <> nil ) and ( FRunStatus.State in [ DSPlaying, DSEnding ] ) );
end;

procedure TDRLIO.HoldCell( const aCoord : TCoord2D; aDelay : Integer );
begin
  if FVisual <> nil then FVisual.Hold( aCoord, aDelay );
end;

procedure TDRLIO.BloodDecal( aPosition : TCoord2D; aFrom : TDirection; aAmount : LongInt; aRange : Single; aDelay : Integer );
begin
end;

procedure TDRLIO.ClearDecals( const aCoord : TCoord2D );
begin
end;

procedure TDRLIO.ClearLevel;
begin
end;

procedure TDRLIO.WritePresentation( aStream : TStream );
var iData : TMemoryStream;
begin
  iData := TMemoryStream.Create;
  try
    WritePresentationData( iData );
    aStream.WriteDWord( iData.Size );
    if iData.Size > 0 then aStream.WriteBuffer( iData.Memory^, iData.Size );
  finally
    iData.Free;
  end;
end;

procedure TDRLIO.ReadPresentation( aStream : TStream );
var iData : TMemoryStream;
begin
  iData := TMemoryStream.Create;
  try
    iData.Size := aStream.ReadDWord;
    if iData.Size > 0 then aStream.ReadBuffer( iData.Memory^, iData.Size );
    ReadPresentationData( iData );
  finally
    iData.Free;
  end;
end;

procedure TDRLIO.WritePresentationData( aStream : TStream );
begin
end;

procedure TDRLIO.ReadPresentationData( aStream : TStream );
begin
end;

procedure TDRLIO.addScreenShakeAnimation( aDuration : DWord; aDelay : DWord; aStrength : Single; aDirection : TDirection );
begin

end;

procedure TDRLIO.addScreenShakeAnimation( aDuration : DWord; aDelay : DWord; aStrength : Single );
begin
  addScreenShakeAnimation( aDuration, aDelay, aStrength, NewDirection(0) );
end;

procedure TDRLIO.addMoveAnimation( aDuration : DWord; aDelay : DWord; aThing : TThing; aFrom, aTo : TCoord2D; aWipeBump : Boolean; aFinishBeforeNext : Boolean );
begin

end;

procedure TDRLIO.addBumpAnimation( aDuration : DWord; aDelay : DWord; aBeing : TBeing; aFrom, aTo : TCoord2D; aAmount : Single );
begin

end;

procedure TDRLIO.addScreenMoveAnimation( aDuration : DWord; aTo : TCoord2D; aDelay : DWord );
begin

end;

procedure TDRLIO.addCellAnimation( aDuration : DWord; aDelay : DWord; aCoord : TCoord2D; aSprite : TSprite; aValue : Integer );
begin

end;

procedure TDRLIO.addItemAnimation( aDuration : DWord; aDelay : DWord; aItem : TItem; aValue : Integer );
begin

end;

procedure TDRLIO.addKillAnimation( aDuration : DWord; aDelay : DWord; aBeing : TBeing; aKind : TKillAnimation = KillAnimDeath );
begin

end;

procedure TDRLIO.addFXAnimation( aDuration : DWord; aDelay : DWord; aCoord : TCoord2D; aSprite : TSprite );
begin

end;

procedure TDRLIO.addParticleBurstAnimation( aDelay : DWord; aEmitterID : Word;
  aPosition : TCoord2D; aDirection : TDirection; aCount : Word;
  aDistanceScale, aSpreadScale : Single );
begin

end;

procedure TDRLIO.addRumbleAnimation( aDelay : DWord; aLow, aHigh : Word; aDuration : DWord );
begin
  if (not FSettings.GamepadRumble) or (not IsGamepad ) then Exit;
  QueueRumble( aDelay, aLow, aHigh, aDuration );
end;

procedure TDRLIO.QueueRumble( aDelay : DWord; aLow, aHigh : Word; aDuration : DWord );
begin
  FIODriver.Rumble( aLow, aHigh, aDuration );
end;

procedure TDRLIO.Explosion( aDelay : Integer; aWhere: TCoord2D; const aData : TExplosionData; const aCells : array of TCoord2D );
var iCoord    : TCoord2D;
    iVisible  : Boolean;
    iSeen     : Boolean;
    iLevel    : TLevel;
    iSound    : Word;
begin
  iLevel := Level;
  if not iLevel.isProperCoord( aWhere ) then Exit;
  iVisible := ( efAlwaysVisible in aData.Flags ) or ( aData.Range >= 10 );

  if aData.SoundID <> '' then
  begin
    iSound := FAudio.ResolveSoundID([aData.SoundID+'.explode',aData.SoundID,'explode']);
    if iSound <> 0 then
      addSoundAnimation( aDelay, aWhere, iSound );
  end;

  if aData.Range > 0 then
  begin
    addScreenShakeAnimation( Clamp( 100 * aData.Range, 300, 500 ), aDelay, Clampf( 2.0 * aData.Range, 2.0, 5.0 ) );
    addRumbleAnimation( aDelay, Clamp( $2000 * aData.Range, $2000, $E000 ), $6000, Clamp( 100 * aData.Range, 100, 300 ) );
  end;

  ExplosionEmitter( aWhere, aData, aDelay );

  for iCoord in aCells do
  begin
    iSeen := ( efAlwaysVisible in aData.Flags ) or iLevel.isVisible( iCoord );
    if iSeen then iVisible := True;
    ExplosionMark( iCoord, aData, aDelay + Distance( iCoord, aWhere ) * aData.Delay, iSeen );
  end;

  if efAfterBlink in aData.Flags then
  begin
    Blink( LightGreen, 50, aDelay+aData.Delay*aData.Range);
    Blink( White, 50,      aDelay+aData.Delay*aData.Range+60);
  end;

  if not iVisible then if aData.Range > 3 then
    Msg( 'You hear an explosion!' );
end;

procedure TDRLIO.PulseBlood( aValue : Single );
begin

end;

procedure TDRLIO.LoadEngineSprites( aLua : TLua );
var iEmitter : AnsiString;
    i        : Integer;
begin
  FEngine := Default( TEngineSprites );
  FEngine.Highlight    := aLua.Get( ['ui','engine_sprites','highlight'], 0 );
  FEngine.Select       := aLua.Get( ['ui','engine_sprites','select'], 0 );
  FEngine.Mark         := aLua.Get( ['ui','engine_sprites','mark'], 0 );
  FEngine.Grid         := aLua.Get( ['ui','engine_sprites','grid'], 0 );
  FEngine.Explosion    := aLua.Get( ['ui','engine_sprites','explosion'], 0 );
  FEngine.Shield       := aLua.Get( ['ui','engine_sprites','shield','sprite'], 0 );
  FEngine.ShieldFrames := aLua.Get( ['ui','engine_sprites','shield','frames'], 1 );
  for i := 0 to High( TDecalSprites ) do
  begin
    FEngine.BloodDecals[i]     := aLua.Get( ['ui','engine_sprites','blood_decals', i + 1], 0 );
    FEngine.WallBloodDecals[i] := aLua.Get( ['ui','engine_sprites','wall_blood_decals', i + 1], 0 );
  end;
  // The emitter is named by ID; it is registered by the time data has loaded.
  iEmitter := aLua.Get( ['ui','engine_sprites','blood_emitter'], '' );
  if iEmitter <> '' then
    FEngine.BloodEmitter := aLua.Get( ['emitters', iEmitter, 'nid'], 0 );
end;

function TDRLIO.GetEngineSprites : TEngineSprites;
begin
  Exit( FEngine );
end;

function TDRLIO.EquipSound : AnsiString;
begin
  if FSettings.EquipPickupSound then Exit( 'pickup' );
  Exit( 'reload' );
end;

function TDRLIO.ItemMenuColor( aItem : TItem ) : Byte;
begin
  if not FSettings.ColoredInventory then Exit( LightGray );
  Exit( aItem.MenuColor );
end;

procedure TDRLIO.PainWindow( aDelay : Integer; out aFrom, aUntil : QWord );
const PAIN_DURATION = 500;
begin
  aFrom  := FTime + Max( aDelay, 0 );
  aUntil := aFrom + PAIN_DURATION;
end;

{
procedure TDRLIO.SlideDown(DelayTime : word; var NewScreen : TGFXScreen);
var Pos  : array[1..80] of Byte;
    cn,t, vx,vy : byte;
  procedure MoveColumn(x : byte);
  var y : byte;
  begin
    if pos[x]+1 > 25 then Exit;
    for y := 24 downto pos[x]+1 do
      VideoBuf^[(x-1)+y*LongInt(ScreenSizeX)] := VideoBuf^[(x-1)+(y-1)*LongInt(ScreenSizeX)];
    VideoBuf^[(x-1)+pos[x]*LongInt(ScreenSizeX)] := NewScreen[pos[x]+1,x];
    Inc(pos[x]);
  end;

begin
  if GraphicsVersion then Exit;
  for cn := 1 to 80  do Pos[cn] := 0;
  for cn := 1 to 160 do MoveColumn(VisualRNG.RLongInt(80)+1);
  t := 1;
  repeat
    Inc(t);
    Delay(DelayTime);
    for cn := 1 to 80 do MoveColumn(cn);
  until t = 25;
  for vx := 1 to 80 do for vy := 1 to 25 do VideoBuf^[(vx-1)+(vy-1)*ScreenSizeX] := NewScreen[vy,vx];

end;
}
procedure TDRLIO.UpdateStyles;
begin
  TIGStyleColored   := VTIGDefaultStyle;
  TIGStyleColored.Color[ VTIG_TEXT_COLOR ] := VTIGDefaultStyle.Color[ VTIG_FOOTER_COLOR ];
  TIGStyleColored.Color[ VTIG_BOLD_COLOR ] := VTIGDefaultStyle.Color[ VTIG_TITLE_COLOR ];

  TIGStyleFrameless := VTIGDefaultStyle;
  TIGStyleFrameless.Frame[ VTIG_BORDER_FRAME ] := '';

  TIGStylePadless   := VTIGDefaultStyle;
  TIGStylePadless.Padding[ VTIG_WINDOW_PADDING ] := Point(0,0);
end;

{ TDRLIO }

constructor TDRLIO.Create( aSettings : TDRLConfiguration; aConfig : TDRLConfig );
begin
  inherited Create( FIODriver, nil );
  FUserConfig := aSettings;
  LoadSettings;
  ReadOptions( aConfig );

  FMsgQueue := True;
  FLoading  := nil;
  FAudio    := TDRLAudio.Create( FVisualRNG, aSettings );
  InitializeMessages( 2, 77, @EventMore, MessageBufferSize );
  Messages.GroupMultiple := FSettings.GroupMessages;
  inherited Configure( aConfig );
  FASCII    := TASCIIImageMap.Create( True );

  FIODriver.SetTitle('DRL','DRL');

  FKeySubMap := TStringHashMap.Create;
  FPadSubMap := TStringHashMap.Create;
  FTIGDefault := VTIGDefaultStyle;
  Reset;
end;

procedure TDRLIO.Reset;
begin
  MsgClear;
  Clear;
  VTIG_Shutdown;
  VTIGDefaultStyle := FTIGDefault;
  FLoading := nil;
  FTime := 0;
  FASCII.Clear;
  FAudio.Reset;
  FHudEnabled  := True;
  FTargeting   := False;
  FNarrowMode  := False;
  FHint        := '';
  FHintOverlay := '';
  FHintStatus  := '';
  FSeedHUDText   := '';
  FSeedHUDOffset := -2;

  FTargetEnabled := False;
  FCachedAmmo    := -1;
  FLastTarget.Create(0,0);
end;

procedure TDRLIO.Initialize( iRenderer : TIOConsoleRenderer );
begin
  inherited Initialize( iRenderer );
  if iRenderer = nil then Exit;
  VTIG_SetSubCallback( @ResolveSub );
  UpdateStyles;
  iRenderer.Clear;
  iRenderer.HideCursor;
  FullUpdate;
end;

function TDRLIO.PushLayer( aLayer : TIOLayer ) : TIOLayer;
begin
  FHintOverlay := '';
  FConsole.HideCursor;
  Exit( inherited PushLayer( aLayer ) );
end;

procedure TDRLIO.PreAction;
begin
  FCachedAmmo := -1;
  FLastTarget.Create(0,0);
end;

procedure TDRLIO.EnterLevel( aCoord : TCoord2D );
begin
end;

procedure TDRLIO.FinishLayers;
begin
  if FTargeting then FinishTargeting;
  inherited FinishLayers;
end;

procedure TDRLIO.Clear;
begin
  FCachedAmmo := -1;
  inherited Clear;
end;

function TDRLIO.OnEvent( const aEvent : TIOEvent ) : Boolean;
var iAction : TBindingAction;
    iInput  : TInputKey;
    iKey    : TIOKeyCode;
begin
  if ( aEvent.EType in [ VEVENT_KEYDOWN, VEVENT_KEYUP ] ) and
     ( not aEvent.Key.Repeated ) then
  begin
    // The main menu restarts on this only when the game is modded.
    if aEvent.Key.Code = VKEY_F1 then
      VTIG_GetIOState.EventState.SetState( TIG_EV_RESTART,
        aEvent.Key.Pressed and ( VKMOD_CTRL in aEvent.Key.ModState ) );
    iKey := IOKeyEventToIOKeyCode( aEvent.Key );
    iAction := FGameBindings.ResolveKey( iKey );
    if ( iAction >= Ord( Low( TInputKey ) ) ) and
       ( iAction <= Ord( High( TInputKey ) ) ) then
    begin
      iInput := TInputKey( iAction );
      case iInput of
        INPUT_INVENTORY  : VTIG_GetIOState.EventState.SetState( TIG_EV_INVENTORY, aEvent.Key.Pressed );
        INPUT_EQUIPMENT  : VTIG_GetIOState.EventState.SetState( TIG_EV_EQUIPMENT, aEvent.Key.Pressed );
        INPUT_TRAITS     : VTIG_GetIOState.EventState.SetState( TIG_EV_TRAITS,    aEvent.Key.Pressed );
        INPUT_PLAYERINFO : VTIG_GetIOState.EventState.SetState( TIG_EV_CHARACTER, aEvent.Key.Pressed );
        INPUT_MORE       : VTIG_GetIOState.EventState.SetState( TIG_EV_MORE,      aEvent.Key.Pressed );
        INPUT_MORESELF   : VTIG_GetIOState.EventState.SetState( TIG_EV_MORE,      aEvent.Key.Pressed );
      end;
    end;
  end;

  Exit( inherited OnEvent( aEvent ) );
end;

function TDRLIO.ShiftHeld : Boolean;
begin
  Exit( VKMOD_SHIFT in FIODriver.GetModKeyState );
end;

function TDRLIO.ResolveControllerAction( aButton : TIOPadButton; out aAction : TControllerAction ) : Boolean;
var iBinding : TBindingAction;
begin
  iBinding := FGameBindings.ResolvePad( aButton );
  if ( iBinding < Ord( Low( TControllerAction ) ) )
    or ( iBinding > Ord( High( TControllerAction ) ) ) then
    Exit( False );
  aAction := TControllerAction( iBinding );
  Exit( True );
end;

function TDRLIO.ControllerActionHeld( aAction : TControllerAction ) : Boolean;
var iButton : TIOPadButton;
begin
  iButton := FGameBindings.GetPadButton( Ord( aAction ) );
  Exit( ( iButton <> VPAD_BUTTON_INVALID ) and PadState.Active( iButton ) );
end;

function TDRLIO.GetPadLDir     : TCoord2D;
begin
  Result.Create(0,0);
end;

function TDRLIO.IsGamepad      : Boolean;
begin
  Exit( False );
end;

procedure TDRLIO.FadeIn( aForce : Boolean = False );
begin
  // noop
end;

procedure TDRLIO.FadeOut( aTime : Single = 0.5; aWait : Boolean = False );
begin
  // noop
end;

procedure TDRLIO.FadeReset;
begin
  // noop
end;

procedure TDRLIO.FadeWait;
begin
  // noop
end;


procedure TDRLIO.RenderUIBackgroundBlock( aUL, aBR : TIOPoint; aOpacity : Single = 0.85; aZ : Integer = 0 );
begin
  // noop
end;

procedure TDRLIO.RenderUIBackground( aTexture : TTextureID; aZ : Integer = 0 );
begin
  // noop
end;

procedure TDRLIO.FullLook( aThing : TThing );
begin
  if aThing = nil then Exit;
  if aThing is TBeing then
  begin
    if ( not TBeing(aThing).isVisible ) then Exit;
    FConsole.HideCursor;
    PushLayer( TMoreBeingView.Create( TBeing(aThing) ) );
  end
  else if aThing is TItem then
  begin
    FConsole.HideCursor;
    PushLayer( TMoreItemView.Create( TItem(aThing), ItemMenuColor( TItem(aThing) ) ) );
  end;
end;

procedure TDRLIO.SetAutoTarget( aTarget : TCoord2D );
begin
  FHintTarget := Level.GetTargetDescription( Player, aTarget );
  if Level.isVisible( aTarget ) and ( Level.Being[ aTarget ] <> nil )
    then FHintStatus := Level.Being[ aTarget ].GetPerkSummary
    else FHintStatus := '';
end;

function TDRLIO.ResolveSub( const aID : Ansistring ) : Ansistring;
begin
  if IsGamepad
    then Exit( FPadSubMap.Get(aID, '') )
    else Exit( FKeySubMap.Get(aID, '') );
end;

procedure TDRLIO.LoadSettings;
begin
  FSettings.Flash             := FUserConfig.GetBoolean( 'flashing_fx' );
  FSettings.Glow              := FUserConfig.GetBoolean( 'glow_fx' );
  FSettings.Fade              := FUserConfig.GetBoolean( 'fade_fx' );
  FSettings.ScreenShake       := FUserConfig.GetBoolean( 'screen_shake' );
  FSettings.BloodPulse        := FUserConfig.GetBoolean( 'pulse_fx' );
  FSettings.ItemDropAnimation := FUserConfig.GetBoolean( 'item_drop_animation' );
  FSettings.AnimationBlending := FUserConfig.GetBoolean( 'animation_blending' );
  FSettings.Mouse             := FUserConfig.GetBoolean( 'enable_mouse' );
  FSettings.MouseEdgePan      := FUserConfig.GetBoolean( 'mouse_edge_pan' );
  FSettings.GamepadRumble     := FUserConfig.GetBoolean( 'enable_rumble' );
  FSettings.StickMenuNav      := FUserConfig.GetBoolean( 'stick_menu_navigation' );
  FSettings.WaitSound         := FUserConfig.GetBoolean( 'wait_sound' );
  FSettings.GroupMessages     := FUserConfig.GetBoolean( 'group_messages' );
  FSettings.MorePrompt        := FUserConfig.GetBoolean( 'more_prompt' );
  FSettings.HideHints         := FUserConfig.GetBoolean( 'hide_hints' );
  FSettings.EquipPickupSound  := FUserConfig.GetBoolean( 'equip_pickup_sound' );
  FSettings.ColoredInventory  := FUserConfig.GetBoolean( 'colored_inventory' );
end;

procedure TDRLIO.Reconfigure( aConfig : TLuaConfig );
begin
  LoadSettings;
  DoReconfigure( aConfig );
end;

procedure TDRLIO.DoReconfigure( aConfig : TLuaConfig );
var iAction    : TControllerAction;
    iPadString : AnsiString;
    procedure CtrlAssign( aWhat : TInputKey; aFrom : TInputKey );
    var iKey : TIOKeyCode;
    begin
      iKey := FUserConfig.KeyBindings.ConfigurationValue( Ord( aFrom ) );
      if iKey = 0 then Exit;
      if ( iKey and IOKeyCodeCtrlMask ) = 0
        then FGameBindings.BindKey( iKey + IOKeyCodeCtrlMask, Ord( aWhat ) )
        else Log( LOGWARN, 'Movement key assigned with Ctrl prevents targeting move assignment!' );
    end;
    function GetString( aWhat : TInputKey ) : Ansistring;
    var iKey : TIOKeyCode;
    begin
      iKey := FGameBindings.GetKey( Ord( aWhat ) );
      Exit( IOKeyCodeToStringShort( iKey ) );
    end;
    function GetPadString( aWhat : TControllerAction ) : Ansistring;
    begin
      Exit( VPadButtonToStringShort( FGameBindings.GetPadButton( Ord( aWhat ) ) ) );
    end;
    function GetUIKeyString( aWhat : TBindingAction ) : Ansistring;
    begin
      Exit( IOKeyCodeToStringShort(
        FUserConfig.UIKeyBindings.ConfigurationValue( aWhat )
      ) );
    end;
    function GetUIPadString( aWhat : TBindingAction ) : Ansistring;
    begin
      Exit( VPadButtonToStringShort(
        FUserConfig.UIControllerBindings.GetButton( aWhat )
      ) );
    end;
    function WithModifier( const aModifier, aBinding : Ansistring ) : Ansistring;
    begin
      if aBinding = '' then Exit( '' );
      Exit( aModifier + '+' + aBinding );
    end;
begin
  FAudio.Reconfigure;
  FMessages.GroupMultiple := FSettings.GroupMessages;
  FGameBindings.Clear;
  if aConfig.TableExists('Keytable') then
    aConfig.LoadKeybindings(FGameBindings, 'Keytable');
  FGameBindings.LoadKeys(FUserConfig.KeyBindings);

  CtrlAssign( INPUT_TARGETLEFT,      INPUT_WALKLEFT );
  CtrlAssign( INPUT_TARGETRIGHT,     INPUT_WALKRIGHT );
  CtrlAssign( INPUT_TARGETUP,        INPUT_WALKUP );
  CtrlAssign( INPUT_TARGETDOWN,      INPUT_WALKDOWN );
  CtrlAssign( INPUT_TARGETUPLEFT,    INPUT_WALKUPLEFT );
  CtrlAssign( INPUT_TARGETUPRIGHT,   INPUT_WALKUPRIGHT );
  CtrlAssign( INPUT_TARGETDOWNLEFT,  INPUT_WALKDOWNLEFT );
  CtrlAssign( INPUT_TARGETDOWNRIGHT, INPUT_WALKDOWNRIGHT );

  FUserConfig.ControllerBindings.Validate;
  FGameBindings.LoadPad( FUserConfig.ControllerBindings );

  UIBindings.Clear;
  UIBindings.LoadKeys( FUserConfig.UIKeyBindings );
  FUserConfig.UIControllerBindings.Validate;
  UIBindings.LoadPad( FUserConfig.UIControllerBindings );
  if ( FUserConfig.UIControllerBindings.ConfigurationValue( VTIG_IE_LEFT ) =
       Ord( VPAD_BUTTON_DPAD_LEFT ) ) and
     ( UIBindings.ResolvePad( VPAD_BUTTON_LEFTSHOULDER ) = BINDING_NONE ) then
    UIBindings.BindPad( VPAD_BUTTON_LEFTSHOULDER, VTIG_IE_LEFT );
  if ( FUserConfig.UIControllerBindings.ConfigurationValue( VTIG_IE_RIGHT ) =
       Ord( VPAD_BUTTON_DPAD_RIGHT ) ) and
     ( UIBindings.ResolvePad( VPAD_BUTTON_RIGHTSHOULDER ) = BINDING_NONE ) then
    UIBindings.BindPad( VPAD_BUTTON_RIGHTSHOULDER, VTIG_IE_RIGHT );

  FKeySubMap.Clear;
  FKeySubMap['input_ok']        := GetUIKeyString( VTIG_IE_CONFIRM );
  FKeySubMap['input_escape']    := GetUIKeyString( VTIG_IE_CANCEL );
  FKeySubMap['input_uidrop']    := GetUIKeyString( UI_BINDING_DROP );
  FKeySubMap['input_uialtdrop'] := WithModifier( 'SHIFT', GetUIKeyString( UI_BINDING_DROP ) );
  FKeySubMap['input_uiswap']    := GetUIKeyString( UI_BINDING_SWAP );
  FKeySubMap['input_left']      := GetUIKeyString( VTIG_IE_LEFT );
  FKeySubMap['input_right']     := GetUIKeyString( VTIG_IE_RIGHT );
  FKeySubMap['input_up']        := GetUIKeyString( VTIG_IE_UP );
  FKeySubMap['input_down']      := GetUIKeyString( VTIG_IE_DOWN );
  FKeySubMap['input_pgup']      := GetUIKeyString( VTIG_IE_PGUP );
  FKeySubMap['input_pgdn']      := GetUIKeyString( VTIG_IE_PGDOWN );
  FKeySubMap['input_help']      := GetString( INPUT_HELP );
  FKeySubMap['input_fire']      := GetString( INPUT_FIRE );
  FKeySubMap['input_reload']    := GetString( INPUT_RELOAD );
  FKeySubMap['input_pickup']    := GetString( INPUT_PICKUP );
  FKeySubMap['input_action']    := GetString( INPUT_ACTION );
  FKeySubMap['input_menu']      := GetUIKeyString( VTIG_IE_CANCEL );
  FKeySubMap['input_inventory'] := GetString( INPUT_INVENTORY );

  FPadSubMap.Clear;
  FPadSubMap['input_ok']        := GetUIPadString( VTIG_IE_CONFIRM );
  FPadSubMap['input_escape']    := GetUIPadString( VTIG_IE_CANCEL );
  FPadSubMap['input_uidrop']    := GetUIPadString( UI_BINDING_DROP );
  FPadSubMap['input_uialtdrop'] := WithModifier( 'RTrigger', GetUIPadString( UI_BINDING_DROP ) );
  FPadSubMap['input_uiswap']    := GetUIPadString( UI_BINDING_SWAP );
  FPadSubMap['input_left']      := GetUIPadString( VTIG_IE_LEFT );
  FPadSubMap['input_right']     := GetUIPadString( VTIG_IE_RIGHT );
  FPadSubMap['input_up']        := GetUIPadString( VTIG_IE_UP );
  FPadSubMap['input_down']      := GetUIPadString( VTIG_IE_DOWN );
  FPadSubMap['input_help']      := GetPadString( CONTROLLER_MENU );
  FPadSubMap['input_menu']      := GetPadString( CONTROLLER_MENU );
  FPadSubMap['input_fire']      := GetPadString( CONTROLLER_FIRE );
  FPadSubMap['input_reload']    := GetPadString( CONTROLLER_RELOAD );
  FPadSubMap['input_pickup']    := GetPadString( CONTROLLER_ACTION );
  FPadSubMap['input_action']    := GetPadString( CONTROLLER_ACTION );
  FPadSubMap['input_pgup']      := 'PgUp';
  FPadSubMap['input_pgdn']      := 'PgDn';
  FPadSubMap['input_inventory'] := GetPadString( CONTROLLER_PLAYER );

  // Controller help remains controller-specific even when opened after a
  // keyboard or mouse event, while fixed UI labels keep their physical map.
  for iAction in TControllerAction do
  begin
    iPadString := GetPadString( iAction );
    FKeySubMap[ ControllerBindingInfo[ iAction ].ID ] := iPadString;
    FPadSubMap[ ControllerBindingInfo[ iAction ].ID ] := iPadString;
  end;
end;

procedure TDRLIO.Configure ( aConfig : TDRLConfig; aReload : Boolean ) ;
begin
  inherited Configure( aConfig );
  ReadOptions( aConfig );
  // TODO : configurable

  FIODriver.RegisterInterrupt( VKEY_F9, @ScreenshotCallback );
  FIODriver.RegisterInterrupt( VKEY_F10, @ScreenshotCallback );

  FAudio.Configure( aConfig, aReload );

  if aConfig.TableExists( 'Messages' ) then
    aConfig.EntryFeed( 'Messages', @FMessages.AddHighlightCallback );
end;

procedure TDRLIO.ReadOptions( aConfig : TDRLConfig );
begin
  FOptions.HighASCII := aConfig.HighASCII;
end;

procedure TDRLIO.RunLayer( aLayer : TIOLayer; aHideHUD : Boolean );
var iHudEnabled : Boolean;
begin
  iHudEnabled := FHudEnabled;
  if aHideHUD then FHudEnabled := False;
  inherited RunLayer( aLayer );
  FHudEnabled := iHudEnabled;
end;

procedure TDRLIO.PreUpdate;
begin
  VTIG_Clear;
  // The HUD shows the presented level; without the visual map the text map
  // has no glyph source.
  if FHudEnabled and ( FVisual <> nil ) then DrawHud;
  inherited PreUpdate;
end;

procedure TDRLIO.FadeLevel( aFadeTime : Single );
begin
  if FLevel = nil then Exit;
  if aFadeTime > 0.0 then FadeOut( aFadeTime, True );
  ClearAnimations;
  SetLevel( nil );
end;

destructor TDRLIO.Destroy;
begin
  // Descendants have freed their animations, the visual state's borrowers.
  FreeAndNil( FVisual );
  FreeAndNil( FAudio );
  FreeAndNil( FASCII );
  FreeAndNil( FKeySubMap );
  FreeAndNil( FPadSubMap );
  inherited Destroy;
end;

procedure TDRLIO.Screenshot;
var iFName : AnsiString;
    iName  : AnsiString;
    iExt   : AnsiString;
    iCount : DWord;
begin
  if FSShotPath = '' then Exit;
  if GraphicsVersion
     then iExt := '.png'
     else iExt := '.txt';

  iName := 'DRL';
  if Player <> nil then iName := Player.Name;
  if not DirectoryExists( FSShotPath ) then CreateDir( FSShotPath );
  iFName := FSShotPath+PathDelim+ToProperFilename('['+FormatDateTime(FileTimeStamp,Now)+'] '+iName)+iExt;
  iCount := 1;
  while FileExists(iFName) do
  begin
    iFName := FSShotPath+PathDelim+ToProperFilename('['+FormatDateTime(FileTimeStamp,Now)+'] '+iName)+'-'+IntToStr(iCount)+iExt;
    Inc(iCount);
  end;

  Log('Writing screenshot...: '+iFName);
  if GraphicsVersion
    then CaptureScreen( iFName )
    else SaveConsoleTextDump( iFName );
end;

procedure TDRLIO.SetSeedText( const aText : AnsiString );
begin
  FSeedHUDText   := aText;
  FSeedHUDOffset := -2-VTIG_Length( FSeedHUDText );
end;

procedure TDRLIO.DrawHud;
var iWeapon     : TItem;
    i           : Integer;
    iColor      : TIOColor;
    iHPP        : Integer;
    iPos        : TIOPoint;
    iBottom     : Integer;
    iDesc       : Ansistring;
    iCNormal    : DWord;
    iCBold      : DWord;
    iCurrent    : DWord;
    iOffset     : Integer;
    iBoss       : TBeing;
    iTraitStr   : Ansistring;

  function ArmorColor( aValue : Integer ) : TIOColor;
  begin
    case aValue of
     -100.. 25  : Exit(LightRed);
      26 .. 49  : Exit(Yellow);
      50 ..1000 : Exit(LightGray);
      else Exit(LightGray);
    end;
  end;
  function NameColor( aValue : Integer ) : TIOColor;
  begin
    case aValue of
     -100.. 25  : Exit(LightRed);
      26 .. 49  : Exit(Yellow);
      50 ..1000 : Exit(LightBlue);
      else Exit(LightGray);
    end;
  end;
  function WeaponColor( aWeapon : TItem ) : TIOColor;
  begin
    if aWeapon.IType = ITEMTYPE_MELEE then Exit(lightgray);
    if ( aWeapon.Ammo = 0 ) and not ( aWeapon.Flags[ IF_NOAMMO ] ) then Exit(LightRed);
    Exit(LightGray);
  end;
  function ExpString : AnsiString;
  begin
    if Player.ExpLevel >= MaxPlayerLevel - 1 then Exit('MAX');
    Exit(IntToStr(Clamp(Floor(((Player.Exp-ExpTable[Player.ExpLevel]) / (ExpTable[Player.ExpLevel+1]-ExpTable[Player.ExpLevel]))*100),0,99))+'%');
  end;
  function HPCode( aHp, aHpMax : Integer ) : AnsiString;
  begin
    if aHP < aHpMax then Exit( '{R{0}}/{!{1}}');
    if aHP > aHpMax then Exit( '{Y{0}}/{!{1}}');
    Exit( '{!{0}}/{!{1}}');
  end;

begin
  iCNormal := DarkGray;
  iCBold   := LightGray;
  if FNarrowMode then
  begin
    iCNormal := VTIGDefaultStyle.Color[ VTIG_TEXT_COLOR ];
    iCBold   := VTIGDefaultStyle.Color[ VTIG_BOLD_COLOR ];
  end;

  if Player <> nil then
  begin
    iPos    := Point( 1,FConsole.SizeY-3 );
    iBottom := FConsole.SizeY-1;
    if GraphicsVersion then
    begin
      if FNarrowMode then
      begin
        iPos    := Point( 1,FConsole.SizeY-3 );
        iBottom := FConsole.SizeY-4;
      end
      else
      begin
        iPos    := Point( 1,FConsole.SizeY-2 );
        iBottom := FConsole.SizeY-3;
      end;
    end;
    iHPP    := Round((Player.HP/Player.HPMax)*100);

    VTIG_FreeLabel( 'A:',                                 iPos + Point(28,0), iCNormal );
    VTIG_FreeLabel( Player.Name,                          iPos + Point(1,0),  NameColor(iHPP) );
    if Level.Data.Rules.PercentHealth then
    begin
      VTIG_FreeLabel( 'Health:      Exp:   /      W:',      iPos + Point(1,1),  iCNormal );
      VTIG_FreeLabel( IntToStr(iHPP)+'%',                   iPos + Point(9,1),  Red );
      VTIG_FreeLabel( TwoInt(Player.ExpLevel),              iPos + Point(19,1), iCBold );
      VTIG_FreeLabel( ExpString,                            iPos + Point(22,1), iCBold );
    end
    else
    begin
      VTIG_FreeLabel( 'Health:        Exp:        W:',      iPos + Point(1,1),  iCNormal );
      VTIG_FreeLabel( HPCode( Player.HP, Player.HPMax ),    iPos + Point(9,1),  [ Player.HP, Player.HPMax ], iCNormal );
      VTIG_FreeLabel( TwoInt(Player.ExpLevel),              iPos + Point(20,1), iCBold );
      VTIG_FreeLabel( ExpString,                            iPos + Point(23,1), iCBold );
    end;

    iWeapon := Player.Inv.Slot[efWeapon];
    if iWeapon = nil
      then VTIG_FreeLabel( 'none',                                iPos + Point(31,1), iCBold )
      else
      begin
        if iWeapon.isRanged and ( not iWeapon.Flags[ IF_NOAMMO ] ) and ( not iWeapon.Flags[ IF_NORELOAD ] ) then
        begin
          if FCachedAmmo = -1 then
            FCachedAmmo := Player.Inv.CountAmount( iWeapon.AmmoID );
          iDesc := Player.Inv.Slot[efWeapon].GetInvName;
          if Length( iDesc ) > 42 then iDesc := Copy(iDesc, 1, 42 );
          VTIG_FreeLabel( iDesc, iPos + Point(31,1), WeaponColor(Player.Inv.Slot[efWeapon]) );
          VTIG_FreeLabel( ' ({0})', iPos + Point(31+Length(iDesc),1), [ FCachedAmmo ], iCNormal );
        end
        else
          VTIG_FreeLabel( Player.Inv.Slot[efWeapon].GetInvName, iPos + Point(31,1), WeaponColor(Player.Inv.Slot[efWeapon]) );
      end;

    if Player.Inv.Slot[efTorso] = nil
      then VTIG_FreeLabel( 'none',                                iPos + Point(31,0), iCBold )
      else VTIG_FreeLabel( Player.Inv.Slot[efTorso].GetInvName,  iPos + Point(31,0), ArmorColor(Player.Inv.Slot[efTorso].Durability) );

    iColor := Red;
    if Level.Empty
      then iColor := Blue
      else if Level.Flags[ LF_ENRAGE ]
        then iColor := LightMagenta;

    VTIG_FreeLabel( Level.Name, Point( -2-Length( Level.Name), iBottom ), iColor );
    VTIG_FreeLabel( FSeedHUDText, Point( FSeedHUDOffset, iBottom+1 ) );

    iTraitStr := Player.GetPerkSummary;
    if iTraitStr <> '' then
      VTIG_FreeLabel( iTraitStr, Point( iPos.X+1, iBottom ) );
  end;

  iOffset := -2;

  if FHintOverlay <> ''
    then VTIG_FreeLabel( ' '+FHintOverlay+' ', Point( iOffset-VTIG_Length( FHintOverlay ), 2 ), Yellow )
    else if ( (FHint <> '') and ( not FSettings.HideHints ) and ( not GraphicsVersion ) )
      then VTIG_FreeLabel( ' '+FHint+' ', Point( iOffset-VTIG_Length( FHint ), 2 ), Yellow )
      else if FHintTarget <> ''
        then VTIG_FreeLabel( ' '+FHintTarget+' ', Point( iOffset-VTIG_Length( FHintTarget ), 2 ), Brown );

  if GraphicsVersion and ( FHintStatus <> '' ) and ( ( FHintOverlay <> '' ) or ( FHintTarget <> '' ) ) then
    VTIG_FreeLabel( ' '+FHintStatus+' ', Point( iOffset-VTIG_Length( FHintStatus ), 3 ), Yellow );
  
  if GraphicsVersion and ( FHint <> '' ) and ( not FSettings.HideHints ) then
    VTIG_FreeLabel( ' '+FHint+' ', Point( 20, 4 ), Yellow );

  if ( Level <> nil ) and ( Level.Boss <> 0 ) then
  begin
    iBoss := Level.Context.UIDs.Get( Level.Boss ) as TBeing;
    if iBoss <> nil then
    begin
      VTIG_FreeLabel( iBoss.Name, Point( 40 - Ceil(Length( iBoss.Name ) / 2), 3 ), iCBold );
      iOffset := Round(iBoss.HPMax / 5);
      i       := Round(iBoss.HP / 5);
      if (i = 0) and (iBoss.HP > 0) then i := 1;
      VTIG_FreeLabel( '[{R'+StringOfChar('#',i)+'}{r'+StringOfChar('-',iOffset-i)+'}]', Point( 40 - Ceil(iOffset / 2), 4 ), iCBold );
    end;
  end;

  iOffset := 2;
  for i := 1 to 2 do
  begin
    if i > FMessages.Size then Continue;
    VTIG_HighColor := i <= FMessages.Active;
    iCurrent := iCNormal;
    if FNarrowMode and ( i <= FMessages.Active ) then
      iCurrent := iCBold;
    VTIG_FreeLabel( FMessages.Content[ -i ], Point(iOffset,2-i), iCurrent );
    VTIG_HighColor := False;
  end;
end;

function TDRLLayer.GetIO : TDRLIO;
begin
  Exit( TDRLIO( FLayerOwner ) );
end;

procedure TDRLIO.BindStore( aStore : TStoreInterface );
begin
  FStore := aStore;
end;

procedure TDRLIO.BindRunStatus( aStatus : TRunStatus );
begin
  FRunStatus := aStatus;
end;

procedure TDRLIO.BindAutoTarget( aList : TAutoTarget );
begin
  FAutoTarget := aList;
end;

function TDRLIO.GetPlayer : TPlayer;
begin
  Exit( TPlayer( FPlayer ) );
end;

function TDRLIO.GetLevel : TLevel;
begin
  Exit( TLevel( FLevel ) );
end;

procedure TDRLIO.SetHint ( const aText : AnsiString ) ;
begin
  FHint       := aText;
end;

function TDRLIO.ScreenshotCallback ( aEvent : TIOEvent ) : Boolean;
begin
  Screenshot;
  Exit(True);
end;

procedure TDRLIO.ASCIILoader ( aStream : TStream; aName : Ansistring; aSize : DWord ) ;
var iNewImage   : TIOStringArray;
    iIdent      : Ansistring;
begin
  iIdent  := LowerCase(LeftStr(aName,Length(aName)-4));
  Log('Registering ascii file '+aName+' as '+iIdent+'...');
  iNewImage  := TIOStringArray.Create;
  while (aStream.Position < aSize) and (iNewImage.Size < 25) do
    iNewImage.Push( ReadLineFromStream( aStream, aSize ) );
  FASCII.Items[iIdent] := iNewImage;
end;

procedure TDRLIO.EventMore;
var iHudEnabled : Boolean;
begin
  if not FSettings.MorePrompt then Exit;
  iHudEnabled := FHudEnabled;
  FHudEnabled := True;
  WaitForLayer( PushLayer( TMoreLayer.Create( True ) ) );
  FHudEnabled := iHudEnabled;
end;

procedure TDRLIO.LoadStart;
begin
  if FLoading = nil then
    FLoading := PushLayer( TLoadingView.Create( 100 ) ) as TLoadingView;
end;

function TDRLIO.LoadCurrent : DWord;
begin
  if Assigned( FLoading ) then Exit( FLoading.Current );
  Exit( 0 );
end;

procedure TDRLIO.LoadProgress ( aProgress : DWord ) ;
begin
  if Assigned( FLoading ) then FLoading.Current := aProgress;
  FullUpdate;
end;

procedure TDRLIO.LoadStop;
begin
  if Assigned( FLoading ) then
  begin
    FLoading.Finished := True;
    FLoading := nil;
  end;
end;

function TDRLIO.GetHeartbeatVolume : Integer;
var iPlayer : TBeing;
begin
  if ( FRunStatus = nil ) or ( FRunStatus.State <> DSPlaying ) then Exit( 0 );
  iPlayer := Player;
  if ( iPlayer = nil ) or iPlayer.Dying or ( iPlayer.HP * 2 >= iPlayer.HPMax ) then Exit( 0 );
  Result := Round( 200.0 * ( iPlayer.HPMax - 2 * iPlayer.HP ) / Max( iPlayer.HPMax - 2, 1 ) );
  Result := Clamp( Result, 0, 100 );
end;

procedure TDRLIO.Update( aMSec : DWord );
begin
  if Assigned( Sound ) then
    Sound.Update;
  if Assigned( FStore ) then
    FStore.Update;

  if ControllerActionHeld( CONTROLLER_MODIFIER_ALT )
    and ( FRunStatus <> nil ) and ( FRunStatus.State = DSPlaying )
    and (FTargeting or ( not isModal)) and ( FLastTarget <> FAutoTarget.Current ) then
    begin
      FLastTarget := FAutoTarget.Current;
      if (FLastTarget.X * FLastTarget.Y <> 0) and (FLastTarget <> Player.Position) then
        LookDescription(FLastTarget);
    end;

  if not ControllerActionHeld( CONTROLLER_MODIFIER_ALT )
    and (FLastTarget.X * FLastTarget.Y <> 0) then
  begin
    FHintOverlay := '';
    FLastTarget.Create(0,0);
  end;

  FTime += aMSec;
  if Player <> nil then
    FAudio.Update( aMSec, Player.Position, GetHeartbeatVolume )
  else
    FAudio.Update( aMSec );

  inherited Update( aMSec );
 // if aMSec > 200 then
 //   VTIG_EventClear;
end;

procedure TDRLIO.PlaySound( aSoundID : Word; aCoord : TCoord2D; aDelay : DWord );
begin
  if Player = nil then Exit;
  FAudio.PlaySound( aSoundID, aCoord, Player.Position, aDelay );
end;

function TDRLIO.ResolveSoundID( const aResolveIDs : array of AnsiString ) : Word;
begin
  Exit( FAudio.ResolveSoundID( aResolveIDs ) );
end;

procedure TDRLIO.PlayWaitSound;
begin
  if FSettings.WaitSound then
    FAudio.PlaySound( 'wait', 50 );
end;

function TDRLIO.EventToUIInput( const aEvent : TIOEvent ) : Integer;
var iAction : TBindingAction;
begin
  if ( aEvent.EType = VEVENT_SYSTEM ) and ( aEvent.System.Code = VIO_SYSEVENT_QUIT ) then
    if GodMode
       then Exit( Integer( INPUT_HARDQUIT ) )
       else Exit( Integer( INPUT_QUIT ) );
  if (aEvent.EType = VEVENT_MOUSEMOVE) then
  begin
    if Level <> nil then
    begin
      FMTarget := DevicePointToCoord( aEvent.MouseMove.Pos );
      if Level.isProperCoord( FMTarget ) then
        Exit( Integer( INPUT_MMOVE ) );
    end;
  end;
  if aEvent.EType = VEVENT_MOUSEDOWN then
  begin
    if Level <> nil then
    begin
      FMTarget := DevicePointToCoord( aEvent.Mouse.Pos );
      if Level.isProperCoord( FMTarget ) then
      begin
        case aEvent.Mouse.Button of
          VMB_BUTTON_LEFT     : Exit( Integer( INPUT_MLEFT ) );
          VMB_BUTTON_MIDDLE   : Exit( Integer( INPUT_MMIDDLE ) );
          VMB_BUTTON_RIGHT    : Exit( Integer( INPUT_MRIGHT ) );
          VMB_WHEEL_UP        : Exit( Integer( INPUT_MSCRUP ) );
          VMB_WHEEL_DOWN      : Exit( Integer( INPUT_MSCRDOWN ) );
        end;
      end;
    end;
  end;
  if aEvent.EType = VEVENT_KEYDOWN then
  begin
    FKeyCode := IOKeyEventToIOKeyCode( aEvent.Key );
    // Keys typed into a text field are not game commands.
    if FIODriver.TextInput then Exit( inherited EventToUIInput( aEvent ) );
    iAction := FGameBindings.ResolveKey( FKeyCode );
    if ( iAction >= Ord( Low( TInputKey ) ) ) and
       ( iAction <= Ord( High( TInputKey ) ) ) then
      Exit( iAction );
  end;
  Exit( inherited EventToUIInput( aEvent ) );
end;

function TDRLIO.CommandEventPending : Boolean;
var iEvent : TIOEvent;
begin
  repeat
    if not FIODriver.PeekEvent( iEvent ) then Exit( False );
    if not ( iEvent.EType in [ VEVENT_KEYDOWN, VEVENT_MOUSEDOWN, VEVENT_PADDOWN ] ) then
    begin
      FIODriver.PollEvent( iEvent );
      OnEvent( iEvent );
      Continue;
    end;
    Break;
  until False;
  Exit( iEvent.EType in [ VEVENT_KEYDOWN, VEVENT_MOUSEDOWN, VEVENT_PADDOWN ] );
end;

procedure TDRLIO.Focus(aCoord: TCoord2D);
begin
  FConsole.MoveCursor(aCoord.x+1,aCoord.y+2);
end;

procedure TDRLIO.FinishTargeting;
begin
  FHintOverlay := '';
  FConsole.HideCursor;
  FTargeting := False;
  FTargetEnabled := False;
end;

procedure TDRLIO.SetLookTarget( aTarget : TCoord2D );
begin
end;

procedure TDRLIO.ToggleGrid;
begin
end;

procedure TDRLIO.PaceMultiMove;
begin
end;

function TDRLIO.DevicePointToCoord( aPoint : TPoint ) : TCoord2D;
begin
  Exit( NewCoord2D( 0, 0 ) );
end;

procedure TDRLIO.LookDescription(aWhere: TCoord2D);
var LookDesc : string;
begin
  LookDesc := Level.GetLookDescription( aWhere );
  if Level.isVisible(aWhere) and (Level.Being[aWhere] <> nil) then
  begin
    if isGamepad
      then LookDesc += ' | <{LA}> more'
      else LookDesc += ' | <{Lm}>ore';
    FHintStatus := Level.Being[ aWhere ].GetPerkSummary;
  end
  else
    FHintStatus := '';
  FHintOverlay := LookDesc;
end;

procedure TDRLIO.MsgUpDate;
begin
  inherited MsgUpdate;
  FHintOverlay := '';
end;

procedure TDRLIO.ErrorReport(const aText: AnsiString);
begin
  Msg('{RError:} '+aText);
  RunLayer( TMoreLayer.Create( False ) );
  Msg('{yError written to error.log, please report!}');
end;

(**************************** LUA UI *****************************)

function LuaIO( L : PLua_State ) : TDRLIO; inline;
begin
  Exit( TDRLIO( lua_touserdata( L, lua_upvalueindex( 1 ) ) ) );
end;

function lua_ui_set_hint(L: Plua_State): Integer; cdecl;
var State : TLuaGameStack;
begin
  State.Init(L);
  LuaIO( L ).SetHint( State.ToString( 1 ) );
  Result := 0;
end;

{$HINTS OFF} // To supress Hint: Parameter "x" not found

function lua_ui_blood_slide(L: Plua_State): Integer; cdecl;
begin
  LuaIO( L ).BloodSlideDown(20);
  Result := 0;
end;

{$HINTS ON}

function lua_ui_blink(L: Plua_State): Integer; cdecl;
var State : TLuaGameStack;
begin
  State.Init(L);
  LuaIO( L ).Blink( State.ToInteger(1), State.ToInteger(2), State.ToInteger(3));
  Result := 0;
end;

function lua_ui_plot_screen(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iIO    : TDRLIO;
begin
  iState.Init(L);
  iIO := LuaIO( L );
  if ( iIO.RunStatus <> nil ) and ( iIO.RunStatus.State = DSFinished ) then
    iIO.FadeLevel( 1.0 );
  iIO.RunLayer( TPlotView.Create( iState.ToString(1), iState.ToIOColor(2), iState.ToString(3,'') ), True );
  Result := 0;
end;

function lua_ui_msg(L: Plua_State): Integer; cdecl;
var State : TLuaGameStack;
begin
  State.Init(L);
  LuaIO( L ).Msg(State.ToString(1));
  Result := 0;
end;

function lua_ui_msg_clear(L: Plua_State): Integer; cdecl;
begin
  LuaIO( L ).MsgReset();
  Result := 0;
end;

function lua_ui_msg_enter(L: Plua_State): Integer; cdecl;
var State : TLuaGameStack;
    iIO   : TDRLIO;
begin
  State.Init(L);
  if State.StackSize = 0 then Exit(0);
  iIO := LuaIO( L );
  iIO.Msg(State.ToString(1));
  iIO.RunLayer( TMoreLayer.Create( False ) );
  iIO.MsgUpDate;
  Result := 0;
end;

function lua_ui_msg_history(L: Plua_State): Integer; cdecl;
var State : TLuaGameStack;
    Idx   : Integer;
    Msg   : AnsiString;
begin
  State.Init(L);
  if State.StackSize = 0 then Exit(0);
  Idx := State.ToInteger(1)+1;
  if Idx > LuaIO( L ).MsgGetRecent.Size then
    State.PushNil
  else
  begin
    Msg := LuaIO( L ).MsgGetRecent[-Idx];
    if Msg <> '' then
      State.Push( Msg )
    else
      State.PushNil;
  end;
  Result := 1;
end;

function lua_ui_strip_encoding(L: Plua_State): Integer; cdecl;
var State : TLuaGameStack;
begin
  State.Init(L);
  if State.StackSize = 0 then Exit(0);
  State.Push( VTIG_StripTags( State.ToString(1) ) );
  Result := 1;
end;

function lua_ui_choice(L: Plua_State): Integer; cdecl;
var State     : TLuaGameStack;
    iView     : TChoiceView;
    i, iCount : Integer;
    iEntry    : TChoiceViewChoice;
begin
  State.Init(L);
  if State.StackSize < 1 then Exit(0);
  if not State.IsTable( 1 ) then State.Error('Table expected as parameter 1!');

  with TLuaTable.Create( L, 1 ) do
    try
      iView := TChoiceView.Create;
      if IsString('title')      then iView.Title  := GetString( 'title' );
      if IsString('header')     then iView.Header := GetString( 'header' );
      if IsString('hint')       then iView.Hint   := GetString( 'hint' );
      if IsNumber('delay')      then iView.Delay  := GetInteger( 'delay' );
      if IsNumber('width')      then iView.Width  := GetInteger( 'width' );
      if IsNumber('height')     then iView.Height := GetInteger( 'height' );
      if not IsNil('cancel')    then iView.Cancel := GetValue( 'cancel' );
      if not IsNil('escape')    then iView.Escape := GetBoolean( 'escape' );
      if not IsNil('reset')     then iView.Reset  := GetBoolean( 'reset' );
      if not IsTable('entries') then State.Error('Choice call without entries!');
      iCount := GetTableSize('entries');
      for i := 1 to iCount do
        with GetTable(['entries',i]) do
        try
          iEntry.Name    := GetString( 'name', 'ERROR' );
          iEntry.Desc    := GetString( 'desc', '' );
          iEntry.Enabled := GetBoolean( 'enabled', True );
          iEntry.Value   := i;
          if not IsNil('value') then iEntry.Value := GetValue( 'value' );
          iView.Add( iEntry );
        finally
          Free;
        end;
    finally
      Free;
    end;
  LuaIO( L ).RunLayer( iView );
  State.PushVariant(TChoiceView.Result);
  Result := 1;
end;

function lua_ui_set_style_color(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iEntry : TTIGStyleColorEntry;
begin
  iState.Init(L);
  if iState.StackSize < 2 then Exit(0);
  iEntry := TTIGStyleColorEntry( iState.ToInteger(1) );
  VTIGDefaultStyle.Color[iEntry] := iState.ToIOColor( 2 );
  Result := 0;
end;

function lua_ui_set_style_frame(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iEntry : TTIGStyleFrameEntry;
begin
  iState.Init(L);
  if iState.StackSize < 2 then Exit(0);
  iEntry := TTIGStyleFrameEntry( iState.ToInteger(1) );
  VTIGDefaultStyle.Frame[iEntry] := iState.ToString(2);
  Result := 0;
end;

function lua_ui_set_style_padding(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iEntry : TTIGStylePaddingEntry;
begin
  iState.Init(L);
  if iState.StackSize < 2 then Exit(0);
  iEntry := TTIGStylePaddingEntry( iState.ToInteger(1) );
  VTIGDefaultStyle.Padding[iEntry] := iState.ToPoint(2);
  Result := 0;
end;

function lua_ui_set_narrow_mode(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init(L);
  LuaIO( L ).FNarrowMode := iState.ToBoolean(1);
  Result := 0;
end;

function lua_ui_update_styles(L: Plua_State): Integer; cdecl;
begin
  LuaIO( L ).UpdateStyles;
  Result := 0;
end;

function lua_ui_is_pad(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init(L);
  iState.Push( LuaIO( L ).IsGamepad );
  Result := 1;
end;

function lua_ui_get_target(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init(L);
  iState.PushCoord( LuaIO( L ).AutoTarget.Current );
  Result := 1;
end;

function lua_ui_play_music(L: Plua_State): Integer; cdecl;
var State : TLuaGameStack;
begin
  State.Init(L);
  LuaIO( L ).Audio.PlayMusic(State.ToString(1));
  Result := 0;
end;

function lua_ui_time_ms(L: Plua_State): Integer; cdecl;
var State : TLuaGameStack;
begin
  State.Init(L);
  State.Push( LongInt(LuaIO( L ).Driver.GetMs) );
  Result := 1;
end;

function lua_ui_visual_random(L: Plua_State): Integer; cdecl;
begin
  Exit( vlua_rng_random( L, LuaIO( L ).VisualRNG ) );
end;

const lua_ui_lib : array[0..20] of luaL_Reg = (
      ( name : 'msg';           func : @lua_ui_msg ),
      ( name : 'msg_clear';     func : @lua_ui_msg_clear ),
      ( name : 'msg_enter';     func : @lua_ui_msg_enter ),
      ( name : 'msg_history';   func : @lua_ui_msg_history ),
      ( name : 'choice';        func : @lua_ui_choice ),
      ( name : 'blood_slide';   func : @lua_ui_blood_slide),
      ( name : 'blink';         func : @lua_ui_blink),
      ( name : 'plot_screen';   func : @lua_ui_plot_screen),
      ( name : 'set_hint';      func : @lua_ui_set_hint ),
      ( name : 'strip_encoding';func : @lua_ui_strip_encoding ),
      ( name : 'set_style_color';   func : @lua_ui_set_style_color ),
      ( name : 'set_style_frame';   func : @lua_ui_set_style_frame ),
      ( name : 'set_style_padding'; func : @lua_ui_set_style_padding ),
      ( name : 'set_narrow_mode';   func : @lua_ui_set_narrow_mode ),
      ( name : 'update_styles';     func : @lua_ui_update_styles ),
      ( name : 'is_pad';            func : @lua_ui_is_pad ),
      ( name : 'get_target';        func : @lua_ui_get_target ),
      ( name : 'time_ms';           func : @lua_ui_time_ms ),
      ( name : 'visual_random';     func : @lua_ui_visual_random ),
      ( name : 'play_music';        func : @lua_ui_play_music ),
      ( name : nil;          func : nil; )
);

procedure TDRLIO.RunLauncherLayer( aLayer : TIOLayer );
begin
  RunLayer( aLayer, True );
end;

function TDRLIO.RunModuleChoice( aModules : TModuleList ) : AnsiString;
begin
  Result := '';
  RunLauncherLayer( TModuleChoiceView.Create( aModules, @Result ) );
end;

function TDRLIO.RunModuleAPIWarning( aModules : TModuleList ) : Boolean;
begin
  RunLauncherLayer( TModuleAPIWarningView.Create( aModules, @Result ) );
end;

procedure TDRLIO.RegisterLuaAPI( aLua : TLua );
begin
  lua_pushlightuserdata( aLua.Raw, Self );
  aLua.Register( 'ui', lua_ui_lib, 1 );
end;

procedure TDRLIO.LoadGraphics( aData : TVDataFile );
begin
end;

procedure TDRLIO.LoadGraphics( const aPath : AnsiString );
begin
end;

procedure TDRLIO.PrepareGraphics;
begin
end;

// Set once a crash was reported; the application handler then sees the same
// exception re-raised by the Session.
var CrashInfoEmitted : Boolean = False;

procedure EmitCrashInfo ( const aInfo : AnsiString; aInGame : Boolean ) ;
{$IFDEF WINDOWS}
function Iff(expr : Boolean; const str : AnsiString) : AnsiString;
begin
  if expr then exit(str) else exit('');
end;
var iErrorMessage : AnsiString;
{$ENDIF}
begin
  if CrashInfoEmitted then Exit;
  CrashInfoEmitted := True;
  {$IFDEF WINDOWS}
  if GraphicsVersion then
  begin
    iErrorMessage := 'DRL crashed!'#10#10'Reason : '+aInfo+#10#10
     +'If this reason doesn''t seem your fault, please submit a bug report at http://forum.chaosforge.org/'#10
     +'Be sure to include the last entries in your error.log that will get created once you hit OK.'
     +Iff(aInGame and not GodMode,#10'DRL will also attempt to save your game, so you may continue on the next level.');
    MessageBox( 0, PChar(iErrorMessage),
     'DRL - Fatal Error!', MB_OK or MB_ICONERROR );
  end
  else
  {$ENDIF}
  begin
    DoneVideo;
    Writeln;
    Writeln;
    Writeln;
    Writeln('Abnormal program termination!');
    Writeln;
    Writeln('Reason : ',aInfo);
    Writeln;
    Writeln('If this reason doesn''t seem your fault, please submit a bug report at' );
    Writeln('http://forum.chaosforge.org/, be sure to include the last entries in');
    Writeln('your error.log that will get created once you hit Enter.');
    if aInGame and not GodMode then
    begin
      Writeln( 'DRL will also attempt to save your game, so you may continue on' );
      Writeln( 'the next level.' );
    end;
    Readln;
  end;
end;

end.
