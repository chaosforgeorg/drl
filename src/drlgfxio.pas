{$INCLUDE drl.inc}
{
 ----------------------------------------------------
Copyright (c) 2002-2025 by Kornel Kisielewicz
----------------------------------------------------
}
unit drlgfxio;
interface
uses classes, vglquadrenderer, vgltypes, vluaconfig, vioevent, viotypes, vimage,
     vrltools, vutil, vtextures, vvector, vbitmapfont, vio, vsdlio, vparticleengine, vluamapnode, vlua, vdf,
     drlio, drlspritemapbase, drlspritemap, drlanimation, drlminimap, dfdata, dfthing, dfitem, dfbeing, dflevel, drlconfig, drlconfiguration, drlmodule, drlvisual;

type

// TDRLGFXIO
//
// Architectural boundary: owns the concrete graphical rendering and
// animation backend. Gameplay policy belongs outside this adapter.

 TDRLGFXIO = class( TDRLIO )
    // Creates the SDL driver the constructor takes ownership of.
    class function CreateDriver( aSettings : TDRLConfiguration ) : TSDLIODriver;
    constructor Create( aDriver : TSDLIODriver; aSettings : TDRLConfiguration; aConfig : TDRLConfig ); reintroduce;
    procedure Reset; override;
    procedure VisualChanged; override;
    procedure WritePresentationData( aStream : TStream ); override;
    procedure ReadPresentationData( aStream : TStream ); override;
    procedure EnterLevel( aCoord : TCoord2D ); override;
    procedure Initialize( aCoreModule : TDRLModule ); override;
    procedure PrepareGraphics; override;
    procedure RegisterLuaAPI( aLua : TLua ); override;
    procedure LoadGraphics( aData : TVDataFile ); override; overload;
    procedure LoadGraphics( const aPath : AnsiString ); override; overload;
    procedure Configure( aConfig : TDRLConfig; aReload : Boolean ); override; overload;
    procedure Update( aMSec : DWord ); override;
    function PushLayer( aLayer : TIOLayer ) : TIOLayer; override;
    function OnEvent( const iEvent : TIOEvent ) : Boolean; override;
    procedure UpdateMinimap;
    destructor Destroy; override;

    function AnimationsRunning : Boolean; override;
    function AnimationsBlockingFinished : Boolean; override;
    procedure ClearAnimations; override;
    procedure Blink( aColor : Byte; aDuration : Word = 100; aDelay : DWord = 0); override;
    procedure addScreenShakeAnimation( aDuration : DWord; aDelay : DWord; aStrength : Single; aDirection : TDirection ); override;
    procedure addMoveAnimation( aDuration : DWord; aDelay : DWord; aThing : TThing; aFrom, aTo : TCoord2D; aWipeBump : Boolean; aFinishBeforeNext : Boolean = False ); override;
    procedure addBumpAnimation( aDuration : DWord; aDelay : DWord; aBeing : TBeing; aFrom, aTo : TCoord2D; aAmount : Single ); override;
    procedure addScreenMoveAnimation( aDuration : DWord; aTo : TCoord2D; aDelay : DWord = 0 ); override;
    procedure addCellAnimation( aDuration : DWord; aDelay : DWord; aCoord : TCoord2D; aSprite : TSprite; aValue : Integer ); override;
    procedure addItemAnimation( aDuration : DWord; aDelay : DWord; aItem : TItem; aValue : Integer ); override;
    procedure addKillAnimation( aDuration : DWord; aDelay : DWord; aBeing : TBeing; aKind : TKillAnimation = KillAnimDeath ); override;
    procedure HideThing( aThing : TThing; aDelay : Integer ); override;
    procedure LingerThing( aThing : TThing; aDelay : Integer ); override;
    procedure addMissileAnimation( aDuration : DWord; aDelay : DWord; aSource, aTarget : TCoord2D; aColor : Byte; aPic : Char; aDrawDelay : Word; aSprite : TSprite; aRay : Boolean = False; aTrailNID : Word = 0 ); override;
    procedure addMarkAnimation( aDuration : DWord; aDelay : DWord; aCoord : TCoord2D; aSprite : TSprite; aColor : Byte; aPic : Char ); override;
    procedure addFXAnimation( aDuration : DWord; aDelay : DWord; aCoord : TCoord2D; aSprite : TSprite ); override;
    procedure addParticleBurstAnimation( aDelay : DWord; aEmitterID : Word; aPosition : TCoord2D;
      aDirection : TDirection; aCount : Word; aDistanceScale, aSpreadScale : Single ); override;
    procedure addSoundAnimation( aDelay : DWord; aPosition : TCoord2D; aSoundID : DWord ); override;
    procedure PulseBlood( aValue : Single ); override;
    procedure BloodDecal( aPosition : TCoord2D; aFrom : TDirection; aAmount : LongInt; aRange : Single; aDelay : Integer ); override;
    procedure ClearDecals( const aCoord : TCoord2D ); override;
    procedure ClearLevel; override;

    procedure DeviceChanged;
    function DeviceCoordToConsoleCoord( aCoord : TIOPoint ) : TIOPoint; override;
    function ConsoleCoordToDeviceCoord( aCoord : TIOPoint ) : TIOPoint; override;
    procedure RenderUIBackgroundBlock( aUL, aBR : TIOPoint; aOpacity : Single = 0.85; aZ : Integer = 0 ); override;
    procedure RenderUIBackground( aTexture : TTextureID; aZ : Integer = 0 ); override;

    procedure SetTarget( aTarget : TCoord2D; aColor : Byte; aRange : Byte ); override;
    procedure SetAutoTarget( aTarget : TCoord2D ); override;
    procedure Focus( aCoord : TCoord2D ); override;
    procedure ResetCamera( aCoord : TCoord2D );
    procedure FinishTargeting; override;
    procedure SetLookTarget( aTarget : TCoord2D ); override;
    procedure ToggleGrid; override;
    procedure BloodSlideDown( aDelayTime : Word ); override;
    function DevicePointToCoord( aPoint : vutil.TPoint ) : TCoord2D; override;

    // Gamepad
    function GetPadLDir : TCoord2D; override;
    function IsGamepad  : Boolean; override;

    // Fade control
    procedure FadeIn( aForce : Boolean = False ); override;
    procedure FadeOut( aTime : Single = 0.5; aWait : Boolean = False ); override;
    procedure FadeReset; override;
    procedure FadeWait; override;

 protected
    procedure RunLauncherLayer( aLayer : TIOLayer ); override;
    procedure DoReconfigure( aConfig : TLuaConfig ); override;
    procedure QueueRumble( aDelay : DWord; aLow, aHigh : Word; aDuration : DWord ); override;
    procedure DrawHUD; override;
    function ReadDefaultFont : TBitmapFont;
    procedure ExplosionMark( aCoord : TCoord2D; const aData : TExplosionData; aDelay : DWord; aSeen : Boolean ); override;
    procedure ExplosionEmitter( aWhere : TCoord2D; const aData : TExplosionData; aDelay : DWord ); override;
    procedure DisplayChanged; override;
    procedure RecalculateScaling;
    procedure CalculateConsoleParams;
    procedure SetMinimapScale( aScale : Byte );
  private
    procedure UpdateStickMenuNav( aValue : Integer );
  private
    FQuadSheet   : TGLQuadList;
    FTextSheet   : TGLQuadList;
    FPostSheet   : TGLQuadList;
    FQuadRenderer: TGLQuadRenderer;
    FProjection  : TMatrix44;

    FFontMult    : Byte;
    FTileMult    : Byte;
    FMiniScale   : Byte;
    FLinespace   : Word;
    FVPadding    : DWord;
    FTileScale   : Single;
    FScaledScreen: TGLVec2i;

    FCellX       : Integer;
    FCellY       : Integer;
    FFontSizeX   : Integer;
    FFontSizeY   : Integer;

    FGPLeft      : TVec2f;
    FGPRight     : TVec2f;
    FGPLeftDir   : TCoord2D;
    FGPStickUp   : Boolean;
    FGPStickDown : Boolean;
    FGPCamera    : Single;
    FGPDetected  : Boolean;

    FBloodValue       : Single;
    FBloodValueTarget : Single;

    FLastMouseTime : QWord;
    FMouseLock     : Boolean;
    FMCursor       : TDRLMouseCursor;
    FMinimap       : TMinimap;

    FAnimations       : TAnimationManager;
    FSpriteMap        : TDRLSpriteMap;
    FTextures         : TTextureManager;
    FParticleEngine   : TParticleEngine;

    FFadeDirection  : Integer;
    FFadeAlpha      : Single;
    FFadeTime       : Single;
    FFadeTimer      : Single;

    FConsoleSizeX : Integer;
    FConsoleSizeY : Integer;
  public
    property QuadSheet   : TGLQuadList read FQuadSheet;
    property TextSheet   : TGLQuadList read FTextSheet;
    property PostSheet   : TGLQuadList read FPostSheet;
    property FontMult    : Byte        read FFontMult;
    property TileScale   : Single      read FTileScale;
    property ScaledScreen: TGLVec2i    read FScaledScreen;
    property MCursor     : TDRLMouseCursor read FMCursor;
    property Textures       : TTextureManager read FTextures;
    property ParticleEngine  : TParticleEngine read FParticleEngine;
  end;

implementation

uses sysutils, math,
     vdebug, vlog, vmath, vgl3library, vuid, vvision, vlualibrary, vluagamestack,
     vglimage, vcolor, vglconsole, vioconsole,
     vtig, vtigstyle, vtigio,
     drlcontrollerbindings;


// Scales from the settings and the drawable; DisplayChanged applies them.
procedure TDRLGFXIO.RecalculateScaling;
var iWidth        : Integer;
    iHeight       : Integer;
    iDisplay      : TIOPoint;
begin
  iWidth      := FIODriver.GetSizeX;
  iHeight     := FIODriver.GetSizeY;
  // Automatic follows the display, so resizing the window keeps it.
  iDisplay    := TSDLIODriver( FIODriver ).DisplaySize;
  FFontMult   := FUserConfig.GetInteger( 'font_multiplier' );
  FTileMult   := FUserConfig.GetInteger( 'tile_multi' );
  FMiniScale  := FUserConfig.GetInteger( 'minimap_multi' );

  if FFontMult = 0 then
  begin
    if FFontSizeX = 8 then
    begin
      if (iDisplay.X >= 1920) and (iDisplay.Y >= 1080)
        then FFontMult := 3
        else FFontMult := 2;
    end
    else
      if (iDisplay.X >= 1600) and (iDisplay.Y >= 900)
        then FFontMult := 2
        else FFontMult := 1;
  end;
  // A window too small for the console drops to the largest scale that fits.
  FFontMult := TGLConsoleRenderer.FitScale( FFontMult, vutil.Point( FConsoleSizeX, FConsoleSizeY ),
    vutil.Point( FFontSizeX, FFontSizeY ), vutil.Point( iWidth, iHeight - 2 * FVPadding ) );
  if FTileMult  = 0 then
    if (iDisplay.X >= 1050) and (iDisplay.Y >= 1050)
      then FTileMult := 3
      else FTileMult := 1;
  if FMiniScale = 0 then
  begin
    FMiniScale := iDisplay.X div 220;
    FMiniScale := Max( 3, FMiniScale );
    FMiniScale := Min(10, FMiniScale );
  end
  else
  begin
    if FMiniScale = 7 then FMiniScale := 10;
    if FMiniScale = 6 then FMiniScale := 8;
    if FMiniScale = 5 then FMiniScale := 6;
  end;

  FTileScale   := Single(FTileMult - 1);
  if FTileMult = 1 then FTileScale := 1.0;
  if FTileMult = 2 then FTileScale := 1.5;
  FScaledScreen.Init( Round( iWidth / FTileScale ), Round( iHeight / FTileScale ) );
end;

class function TDRLGFXIO.CreateDriver( aSettings : TDRLConfiguration ) : TSDLIODriver;
var iSetup : TIOWindowSetup;
begin
  ReleaseConsole( GodMode );
  iSetup := TIO.WindowSetup( aSettings, DisplayLaunch );
  // The launcher console; Initialize sets the module's.
  iSetup.MinimumPixels := vutil.Point( 80 * 10, 25 * 19 );
  Result := TSDLIODriver.CreateWindow( iSetup, False );
end;

constructor TDRLGFXIO.Create( aDriver : TSDLIODriver; aSettings : TDRLConfiguration; aConfig : TDRLConfig );
begin
  FIODriver   := aDriver;

  FTextures  := TTextureManager.Create( False );
  TSDLIODriver( FIODriver ).ShowMouse( False );

  FMCursor   := TDRLMouseCursor.Create( FTextures );
  FQuadSheet := TGLQuadList.Create;
  FTextSheet := TGLQuadList.Create;
  FPostSheet := TGLQuadList.Create;
  FQuadRenderer := TGLQuadRenderer.Create;

  FAnimations := TAnimationManager.Create;
  FSpriteMap  := TDRLSpriteMap.Create( Self, FTextures, FMCursor, FAnimations, Vec2i( FIODriver.GetSizeX, FIODriver.GetSizeY ) );
  FMinimap    := TMinimap.Create;
  inherited Create( aSettings, aConfig );
  FParticleEngine := TParticleEngine.Create( VisualRNG );
  FParticleEngine.DecalCallback := @FSpriteMap.AddDecal;
  FSpriteMap.Glow := FSettings.Glow;
  TSDLIODriver( FIODriver ).MouseSupport := FSettings.Mouse;
  BindWindowSettings( aSettings );
end;

procedure TDRLGFXIO.PrepareGraphics;
begin
  FTextures.Upload;
  FSpriteMap.WarmUp;
end;

procedure TDRLGFXIO.LoadGraphics( aData : TVDataFile );
begin
  aData.RegisterLoader( FILETYPE_IMAGE, @FTextures.LoadTextureCallback );
  aData.Load( 'graphics' );
end;

procedure TDRLGFXIO.LoadGraphics( const aPath : AnsiString );
begin
  FTextures.LoadTextureFolder( aPath );
end;

function LuaGFXIO( L : PLua_State ) : TDRLGFXIO; inline;
begin
  Exit( TDRLGFXIO( lua_touserdata( L, lua_upvalueindex( 1 ) ) ) );
end;

function lua_ui_texture_upload(L: Plua_State): Integer; cdecl;
var State    : TLuaGameStack;
    iTexture : TTexture;
begin
  State.Init(L);
  iTexture := LuaGFXIO( L ).FTextures.Textures[ State.ToString(1) ];
  if iTexture = nil then State.Error( 'Texture not found: '+State.ToString(1) );
  if State.IsBoolean( 2 ) and State.ToBoolean( 2 ) then iTexture.Blend := True;
  if State.IsBoolean( 3 ) and State.ToBoolean( 3 ) then iTexture.is3D  := True;
  if iTexture.GLTexture = 0
    then iTexture.Upload
    else Log( LOGWARN, 'Texture redefinition: '+State.ToString(1) );
  Result := 0;
end;

function lua_ui_register_sprite_sheet(L: Plua_State): Integer; cdecl;
var State     : TLuaGameStack;
    iIO       : TDRLGFXIO;
    iTextures : TTextureManager;
    iNormal   : TTexture;
    iCosplay  : TTexture;
    iGlow     : TTexture;
    iEmissive : TTexture;

  function LoadTexture( aIndex : Integer ) : TTexture;
  begin
    if not State.IsString( aIndex ) then Exit( nil );
    LoadTexture := iTextures.Textures[ State.ToString( aIndex ) ];
    if LoadTexture = nil then State.Error( 'register_sprite_sheet - texture not found : "'+State.ToString( aIndex )+'"!');
    if LoadTexture.GLTexture = 0 then
      LoadTexture.Upload;
    if LoadTexture.Size.X * LoadTexture.Size.Y = 0 then State.Error( 'register_sprite_sheet - texture malformed : "'+State.ToString( aIndex )+'"!');
  end;

begin
  State.Init(L);
  iIO       := LuaGFXIO( L );
  iTextures := iIO.FTextures;
  iNormal   := LoadTexture( 1 );
  iCosplay  := LoadTexture( 2 );
  iGlow     := LoadTexture( 3 );
  iEmissive := LoadTexture( 4 );
  if iNormal = nil then State.Error( 'Bad parameters passes to register_sprite_sheet!');
  // Optional sixth argument declares support for procedural sprite transitions.
  State.Push( Integer( iIO.FSpriteMap.Engine.Add( iNormal, iCosplay, iEmissive, iGlow, State.ToInteger( 5 ), State.ToBoolean( 6, False ) ) * 100000 ) );
  Result := 1;
end;

const lua_ui_gfx_lib : array[0..2] of luaL_Reg = (
      ( name : 'texture_upload';        func : @lua_ui_texture_upload),
      ( name : 'register_sprite_sheet'; func : @lua_ui_register_sprite_sheet),
      ( name : nil;                     func : nil; )
);

procedure TDRLGFXIO.RegisterLuaAPI( aLua : TLua );
begin
  inherited RegisterLuaAPI( aLua );
  lua_pushlightuserdata( aLua.Raw, Self );
  aLua.Register( 'ui', lua_ui_gfx_lib, 1 );
end;

procedure TDRLGFXIO.Reset;
begin
  inherited Reset;
  FTextures.Clear;
  FAnimations.Clear;
  FMCursor.Reset;
  FSpriteMap.Reset;

  FadeReset;
  FLastMouseTime := 0;
  FMouseLock     := True;
  FGPDetected    := False;

  FLoading := nil;

  FVPadding := 0;
  FFontMult := 1;
  FTileMult := 1;
  FBloodValue       := 0;
  FBloodValueTarget := 0;
  FConsoleSizeX     := 80;
  FConsoleSizeY     := 25;

  FQuadSheet.Reset;
  FTextSheet.Reset;
  FPostSheet.Reset;

  FGPRight.Init();
  FGPLeft.Init();
  FGPLeftDir.Create(0,0);
  FGPCamera := 0.0;
end;

function TDRLGFXIO.ReadDefaultFont : TBitmapFont;
var iImage       : TImage;
    iFontTexture : TTextureID;
begin
  iImage := LoadImage( 'font.dat' );
  iImage.SubstituteColor( ColorBlack, ColorZero );
  iFontTexture := FTextures.AddImage( 'default_font', iImage, False );
  FTextures[ iFontTexture ].Image.SubstituteColor( ColorBlack, ColorZero );
  FTextures[ iFontTexture ].Upload;
  Exit( TBitmapFont.CreateFromGrid( FTextures[ iFontTexture ], 32, 256-32, 32 ) );
end;

procedure TDRLGFXIO.Initialize( aCoreModule : TDRLModule );
var iCoreData   : TVDataFile;
    iImage      : TImage;
    iFontTexture: TTextureID;
    iFont       : TBitmapFont;
    iRenderer   : TGLConsoleRenderer;
    iStream     : TStream;
    iFontName   : Ansistring;
    iFontFormat : Ansistring;
    iReadRaw    : Boolean;
    iModule     : TDRLModule;
begin
  FGPDetected := Store.IsSteamDeck;
  iModule     := aCoreModule;
  iReadRaw    := not iModule.Path.EndsWith('.wad');
  if iReadRaw then
  begin
    iFontFormat := ReadFileString( iModule.Path + 'fonts' + DirectorySeparator + 'default' );
  end
  else
  begin
    iCoreData := TVDataFile.Create( iModule.Path );
    iCoreData.DKKey := LoveLace;
    iStream := iCoreData.GetFile( 'default', 'fonts' );
    iFontFormat := ReadFileString( iStream, iCoreData.GetFileSize( 'default', 'fonts' ) );
    FreeAndNil( iStream );
  end;

  SScanf( iFontFormat, '%s %d %d %d %d', [@iFontName, @FFontSizeX, @FFontSizeY, @FConsoleSizeX, @FConsoleSizeY ] );

  if iReadRaw then
    iImage := LoadImage( iModule.Path + 'fonts' + DirectorySeparator + iFontName )
  else
  begin
    iStream := iCoreData.GetFile( iFontName, 'fonts' );
    iImage := LoadImage( iStream, iStream.Size );
    FreeAndNil( iStream );
    FreeAndNil( iCoreData );
  end;
  iFontTexture := FTextures.AddImage( iFontName, iImage, False );
  FTextures[ iFontTexture ].Image.SubstituteColor( ColorBlack, ColorZero );
  FTextures[ iFontTexture ].Upload;

  iFont := TBitmapFont.CreateFromGrid( FTextures[ iFontTexture ], 32, 256-32, 32 );

  TSDLIODriver( FIODriver ).SetMinimumPixels( vutil.Point( FConsoleSizeX * FFontSizeX,
    FConsoleSizeY * FFontSizeY + 2 * FVPadding ) );
  RecalculateScaling;

  CalculateConsoleParams;
  iRenderer := TGLConsoleRenderer.Create( FIODriver, iFont, FConsoleSizeX, FConsoleSizeY, FLineSpace, [VIO_CON_CURSOR, VIO_CON_BGCOLOR, VIO_CON_EXTCOLOR ] );
  TGLConsoleRenderer( iRenderer ).GlyphStretch := True;

  TGLConsoleRenderer( iRenderer ).SetPositionScale(
    (FIODriver.GetSizeX - FConsoleSizeX*FFontSizeX*FFontMult) div 2,
    0,
    FLineSpace,
    FFontMult
  );

  inherited Initialize( iRenderer );

  SetMinimapScale( FMiniScale );
end;

procedure TDRLGFXIO.DoReconfigure( aConfig : TLuaConfig );
var iOpacity : Integer;
begin
  FadeReset;
  FSpriteMap.Glow := FSettings.Glow;
  iOpacity:= FUserConfig.GetInteger( 'minimap_opacity' );
  FMinimap.SetOpacity( iOpacity );
  UpdateMinimap;

  ApplyDisplaySettings;
  TSDLIODriver(FIODriver).GamePadSupport := Store.IsSteamDeck or FUserConfig.GetBoolean( 'enable_gamepad' );
  TSDLIODriver(FIODriver).MouseSupport := FSettings.Mouse;
  if not FSettings.Mouse then FMCursor.Active := False;

  inherited DoReconfigure( aConfig );
end;

destructor TDRLGFXIO.Destroy;
begin
  FreeAndNil( FMCursor );
  FreeAndNil( FQuadSheet );
  FreeAndNil( FTextSheet );
  FreeAndNil( FPostSheet );
  FreeAndNil( FQuadRenderer );

  FreeAndNil( FMinimap );
  FreeAndNil( FAnimations );

  FreeAndNil( FParticleEngine );
  FreeAndNil( FSpriteMap );
  FreeAndNil( FTextures );

  inherited Destroy;
end;

function TDRLGFXIO.AnimationsRunning : Boolean;
begin
  if not ( FRunStatus.State in [ DSPlaying, DSEnding ] ) then Exit(False);
  Exit( ( not FAnimations.Finished ) or PresentationBusy or FSpriteMap.DecalsPending );
end;

function TDRLGFXIO.AnimationsBlockingFinished : Boolean;
begin
  if not ( FRunStatus.State in [ DSPlaying, DSEnding ] ) then Exit(True);
  Exit( FAnimations.BlockingFinished );
end;

procedure TDRLGFXIO.ClearAnimations;
begin
  FAnimations.Clear;
  FSpriteMap.Offset := Vec2i( 0, 0 );
  FSpriteMap.SynchronizeDecals;
  inherited ClearAnimations;
end;

procedure TDRLGFXIO.Blink( aColor : Byte; aDuration : Word = 100; aDelay : DWord = 0);
begin
  if FSettings.Flash then
    FAnimations.AddAnimation( TGFXBlinkAnimation.Create( FPostSheet, FIODriver, aDuration, aDelay, aColor ) );
end;

procedure TDRLGFXIO.addScreenShakeAnimation( aDuration : DWord; aDelay : DWord; aStrength : Single; aDirection : TDirection );
begin
  if not ( FRunStatus.State in [ DSPlaying, DSEnding ] ) then Exit;
  if FSettings.ScreenShake then
    FAnimations.addAnimation( TGFXScreenShakeAnimation.Create( FSpriteMap, FVisualRNG, aDuration, aDelay, aStrength, aDirection ) );
end;

procedure TDRLGFXIO.addMoveAnimation ( aDuration : DWord; aDelay : DWord; aThing : TThing; aFrom, aTo : TCoord2D; aWipeBump : Boolean; aFinishBeforeNext : Boolean );
var iCount : Integer;
begin
  if not CanAnimateLevel then Exit;
  iCount := 0;
  if aWipeBump then
    with FAnimations do
      if Animations.Size > 0 then
      repeat
        if ( Animations[iCount].UID = aThing.UID ) and ( Animations[iCount] is TGFXMoveAnimation )
          and TGFXMoveAnimation( Animations[iCount] ).IsBump
          then Animations.Delete( iCount )
          else Inc( iCount );
      until iCount >= Animations.Size;
  FAnimations.AddAnimation( TGFXMoveAnimation.Create( FSpriteMap, Level, FVisual, aDuration, aDelay, aThing, aFrom, aTo, 0.0, aFinishBeforeNext ),
    FSettings.AnimationBlending and ( not aWipeBump ) );
end;

procedure TDRLGFXIO.addBumpAnimation( aDuration : DWord; aDelay : DWord; aBeing : TBeing; aFrom, aTo : TCoord2D; aAmount : Single );
begin
  if not CanAnimateLevel then Exit;
  FAnimations.AddAnimation( TGFXBumpAnimation.Create( FSpriteMap, Level, FVisual, aDuration, aDelay, aBeing,
    aFrom, aTo, aAmount, FSettings.AnimationBlending ), FSettings.AnimationBlending );
end;

procedure TDRLGFXIO.addScreenMoveAnimation( aDuration : DWord; aTo : TCoord2D; aDelay : DWord );
begin
  if not ( FRunStatus.State in [ DSPlaying, DSEnding ] ) then Exit;
  if not TGFXScreenMoveAnimation.Update( aDuration, aDelay, aTo ) then
    FAnimations.addAnimation( TGFXScreenMoveAnimation.Create( FSpriteMap, aDuration, aDelay, aTo ) );
end;

procedure TDRLGFXIO.addCellAnimation( aDuration : DWord; aDelay : DWord; aCoord : TCoord2D; aSprite : TSprite; aValue : Integer );
begin
  if not CanAnimateLevel then Exit;
  FAnimations.addAnimation( TGFXCellAnimation.Create( FSpriteMap, Level, FVisual, aDuration, aDelay, aCoord, aSprite, aValue ) );
end;

procedure TDRLGFXIO.addItemAnimation( aDuration : DWord; aDelay : DWord; aItem : TItem; aValue : Integer );
begin
  if not CanAnimateLevel then Exit;
  FAnimations.AddAnimation( TGFXItemAnimation.Create( FSpriteMap, Level, FVisual, aDuration, aDelay, aItem, aValue ) );
end;

procedure TDRLGFXIO.addKillAnimation( aDuration : DWord; aDelay : DWord; aBeing : TBeing; aKind : TKillAnimation = KillAnimDeath );
var iCoord : TCoord2D;
    iStart : DWord;
begin
  if not CanAnimateLevel then Exit;
  if not ( SF_PAINANIM in aBeing.Sprite.Flags ) then Exit;
  iCoord := aBeing.Position;
  // Clips of the same being run in sequence, so the start may be later.
  iStart := FAnimations.AddAnimation( TGFXKillAnimation.Create( FSpriteMap, Level, FVisual, aDuration, aDelay, aBeing, aKind ) );
  // The remains appear as the death clip ends.
  if aKind = KillAnimDeath then
    FVisual.Hold( iCoord, iStart + aDuration );
end;

procedure TDRLGFXIO.HideThing( aThing : TThing; aDelay : Integer );
begin
  if not CanAnimateLevel then Exit;
  FAnimations.AddAnimation( TGFXAppearAnimation.Create( FSpriteMap, Level, FVisual, aDelay, aThing ) );
end;

procedure TDRLGFXIO.LingerThing( aThing : TThing; aDelay : Integer );
begin
  if not CanAnimateLevel then Exit;
  // A thing removed before it appeared is never shown.
  if FSpriteMap.Appearing( aThing.UID ) then Exit;
  FAnimations.AddAnimation( TGFXLingerAnimation.Create( FSpriteMap, Level, FVisual, aDelay, aThing ) );
end;


procedure TDRLGFXIO.addMissileAnimation(aDuration: DWord; aDelay: DWord; aSource,
  aTarget: TCoord2D; aColor: Byte; aPic: Char; aDrawDelay: Word;
  aSprite: TSprite; aRay: Boolean; aTrailNID : Word);
begin
  if not CanAnimateLevel then Exit;
  FAnimations.addAnimation(
    TGFXMissileAnimation.Create( FSpriteMap, Level, FVisual, aDuration, aDelay, aSource,
      aTarget, aDrawDelay, aSprite, aRay, aTrailNID ) );
end;

procedure TDRLGFXIO.addMarkAnimation(aDuration: DWord; aDelay: DWord;
  aCoord: TCoord2D; aSprite : TSprite; aColor: Byte; aPic: Char);
begin
  if not CanAnimateLevel then Exit;
  FAnimations.addAnimation( TGFXMarkAnimation.Create( FSpriteMap, FVisual, aDuration, aDelay, aCoord, aSprite ) )
end;

procedure TDRLGFXIO.addFXAnimation(aDuration: DWord; aDelay: DWord;
  aCoord: TCoord2D; aSprite : TSprite);
begin
  if not CanAnimateLevel then Exit;
  FAnimations.addAnimation( TGFXFXAnimation.Create( FSpriteMap, aDuration, aDelay, aCoord, aSprite ) )
end;

procedure TDRLGFXIO.addParticleBurstAnimation( aDelay : DWord; aEmitterID : Word;
  aPosition : TCoord2D; aDirection : TDirection; aCount : Word;
  aDistanceScale, aSpreadScale : Single );
begin
  if not CanAnimateLevel then Exit;
  if ( aEmitterID = 0 ) or ( aCount = 0 ) then Exit;
  FAnimations.AddAnimation( TGFXParticleBurstAnimation.Create(
    Level.Particles, aDelay, aEmitterID, aPosition, aDirection, aCount, aDistanceScale, aSpreadScale,
    FEngine.BloodDecals ) );
end;

procedure TDRLGFXIO.addSoundAnimation(aDelay: DWord; aPosition: TCoord2D; aSoundID: DWord);
begin
  if not ( FRunStatus.State in [ DSPlaying, DSEnding ] ) then Exit;
  if aSoundID > 0 then
    FAnimations.addAnimation( TSoundEventAnimation.Create( Self, aDelay, aPosition, aSoundID ) )
end;

procedure TDRLGFXIO.QueueRumble( aDelay : DWord; aLow, aHigh : Word; aDuration : DWord );
begin
  if not ( FRunStatus.State in [ DSPlaying, DSEnding ] ) then Exit;
  if aDelay = 0
    then FIODriver.Rumble( aLow, aHigh, aDuration )
    else FAnimations.addAnimation( TRumbleEventAnimation.Create( FIODriver, aDelay, aLow, aHigh, aDuration ) );
end;

procedure TDRLGFXIO.PulseBlood( aValue : Single );
begin
  if FSettings.BloodPulse and ( aValue > FBloodValueTarget ) then
    FBloodValueTarget := aValue;
end;

procedure TDRLGFXIO.BloodDecal( aPosition : TCoord2D; aFrom : TDirection; aAmount : LongInt; aRange : Single; aDelay : Integer );
begin
  FSpriteMap.BloodDecal( aPosition, aFrom, aAmount, aRange, aDelay );
end;

procedure TDRLGFXIO.ClearDecals( const aCoord : TCoord2D );
begin
  FSpriteMap.ClearDecals( aCoord );
end;

procedure TDRLGFXIO.ClearLevel;
begin
  FSpriteMap.DropDecals;
end;

procedure TDRLGFXIO.WritePresentationData( aStream : TStream );
begin
  // Saved as shown once every hold has ended.
  FSpriteMap.SynchronizeDecals;
  FSpriteMap.Decals.WriteToStream( aStream );
end;

procedure TDRLGFXIO.ReadPresentationData( aStream : TStream );
begin
  FSpriteMap.DropDecals;
  if aStream.Size > 0 then FSpriteMap.Decals.ReadFromStream( aStream );
end;

procedure TDRLGFXIO.ExplosionMark( aCoord : TCoord2D; const aData : TExplosionData; aDelay : DWord; aSeen : Boolean );
var iVisualMap : TDRLVisualMap;
begin
  if not CanAnimateLevel then Exit;
  // Each mark is shown while its cell is presented as visible, so cells
  // revealed by the blast itself show it once their walls are gone.
  iVisualMap := FVisual;
  if efAlwaysVisible in aData.Flags then iVisualMap := nil;
  if aData.Sprite.SpriteID[0] <> 0
    then FAnimations.AddAnimation( TGFXMarkAnimation.Create( FSpriteMap, iVisualMap,
      aData.Sprite.Frametime * aData.Sprite.Frames - 1, aDelay, aCoord, aData.Sprite ) )
    else FAnimations.AddAnimation( TGFXExplodeMarkAnimation.Create( FSpriteMap, iVisualMap,
      3 * aData.Delay, aDelay, aCoord, aData.Color, FEngine.Explosion ) );
end;

procedure TDRLGFXIO.ExplosionEmitter( aWhere : TCoord2D; const aData : TExplosionData; aDelay : DWord );
var iVisualMap : TDRLVisualMap;
begin
  if not CanAnimateLevel then Exit;
  if aData.EmitterID = 0 then Exit;
  iVisualMap := FVisual;
  if efAlwaysVisible in aData.Flags then iVisualMap := nil;
  FAnimations.AddAnimation( TGFXEmitterAnimation.Create( Level.Particles, iVisualMap, aDelay, aData.EmitterID, aWhere ) );
end;

procedure TDRLGFXIO.SetTarget( aTarget : TCoord2D; aColor : Byte; aRange : Byte );
begin
  FSpriteMap.SetTarget( aTarget, NewColor( aColor ), Player )
end;

procedure TDRLGFXIO.SetAutoTarget( aTarget : TCoord2D );
var iLevel  : TLevel;
    iSprite : TSprite;
    iCoord  : TCoord2D;
    iFirst  : TCoord2D;

  procedure Trace( aT : TCoord2D; aMain : Boolean );
  var iRay      : TBresenhamRay;
      iBlock    : TCoord2D;
      iFinalize : Boolean;
  begin
    iFinalize := False;
    iRay.Init( aT, Player.Position );
    repeat
      iRay.Next;
      if iRay.Done or ( not iLevel.isProperCoord( iRay.Current ) ) then Break;
      if iLevel.blocksVision( iRay.Current ) then
      begin
        iBlock    := iRay.Current;
        iFinalize := True;
      end
      else
        if iFinalize then Break;
    until False;

    if iFinalize then
    begin
      if aMain
        then begin iSprite.Color := NewColor(0,160,0); iSprite.Frames := FEngine.ShieldFrames; end
        else begin iSprite.Color := NewColor(64,64,64);iSprite.Frames := 1; end;

      iLevel.Markers.Add( iBlock, iSprite, 0 );
    end;
  end;

  procedure MarkCollision;
  var iTargetLine : TAssistedRay;
      iCurrent    : TCoord2D;
  begin
    iTargetLine.Init( iLevel, Player.Position, aTarget, Distance( Player.Position, aTarget ), Player.Vision, Player.GetVisionMap );
    repeat
      iTargetLine.Next;
      iCurrent := iTargetLine.Current;
      if iTargetLine.Steps > 10 then Exit;
      if not iLevel.isProperCoord( iCurrent ) then Exit;
      if iTargetLine.Done then Exit;
      if not iLevel.isVisible( iCurrent ) then Exit;
      if not iLevel.isShotPassable( iCurrent ) then
      begin
        iSprite.Color  := NewColor(160,0,0);
        iSprite.Frames := FEngine.ShieldFrames;
        iLevel.Markers.Add( iCurrent, iSprite, 0 );
        Exit;
      end;
    until False;
  end;

begin
  inherited SetAutoTarget( aTarget );
  FSpriteMap.SetAutoTarget( Player.Position, aTarget );

  if ( FRunStatus.State <> DSPlaying ) then Exit;
  iLevel := Level;
  if ( iLevel = nil )              then Exit;
  iLevel.Markers.Wipe(0);
  if ( aTarget = Player.Position ) or ( not iLevel.isProperCoord( aTarget ) ) then Exit;
  FillChar( iSprite, SizeOf( iSprite ), 0 );
  iSprite.SpriteID[0] := FEngine.Shield;
  iSprite.Frames      := FEngine.ShieldFrames;
  iSprite.FrameTime   := 125;

  Include( iSprite.Flags, SF_COSPLAY );
  if iLevel.isVisible( aTarget ) then
    begin
      iFirst := FAutoTarget.Current;
      repeat
        iCoord := FAutoTarget.Next;
        if ( iCoord <> Player.Position ) and ( iCoord <> aTarget ) then
          Trace( iCoord, False );
      until iCoord = iFirst;
      Trace( aTarget, True );
    end;
  MarkCollision;
end;

procedure TDRLGFXIO.Focus( aCoord : TCoord2D );
var iDiff     : TCoord2D;
const RangeX = 9;
      RangeY = 7;
begin
  inherited Focus( aCoord );
  if FTargeting and (not FMCursor.Active) and ( aCoord <> Player.Position ) then
  begin
    iDiff := aCoord - Player.Position;
    if iDiff.X > RangeX then iDiff.X -= RangeX else if iDiff.X < -RangeX then iDiff.X += RangeX else iDiff.X := 0;
    if iDiff.Y > RangeY then iDiff.Y -= RangeY else if iDiff.Y < -RangeY then iDiff.Y += RangeY else iDiff.Y := 0;
    if ( iDiff.X <> 0 ) or ( iDiff.Y <> 0 ) then
    begin
      FSpriteMap.NewShift := FSpriteMap.ShiftValue( Player.Position + iDiff );
    end;
  end;
end;

procedure TDRLGFXIO.ResetCamera( aCoord : TCoord2D );
begin
  FMouseLock := True;
  FGPRight.Init;
  FGPCamera := 0.0;
  FSpriteMap.NewShift := FSpriteMap.ShiftValue( aCoord );
end;

procedure TDRLGFXIO.FinishTargeting;
begin
  inherited FinishTargeting;
  FSpriteMap.ClearTarget;
  FSpriteMap.NewShift := FSpriteMap.ShiftValue( Player.Position );
end;

procedure TDRLGFXIO.SetLookTarget( aTarget : TCoord2D );
begin
  FSpriteMap.SetTarget( aTarget, NewColor( White ) );
end;

procedure TDRLGFXIO.ToggleGrid;
begin
  FSpriteMap.ToggleGrid;
end;

procedure TDRLGFXIO.BloodSlideDown( aDelayTime : Word );
begin
  if Player <> nil then
    FSpriteMap.NewShift := FSpriteMap.ShiftValue( Player.Position );
end;

function TDRLGFXIO.DevicePointToCoord( aPoint : vutil.TPoint ) : TCoord2D;
begin
  Exit( FSpriteMap.DevicePointToCoord( aPoint ) );
end;

function TDRLGFXIO.GetPadLDir     : TCoord2D;
begin
  Exit( FGPLeftDir );
end;

function TDRLGFXIO.IsGamepad      : Boolean;
begin
  Exit( FGPDetected );
end;

procedure TDRLGFXIO.FadeIn( aForce : Boolean = False );
begin
  if not FSettings.Fade then
  begin
    FadeReset;
    Exit;
  end;
  FFadeTimer     := 0.0;
  FFadeTime      := 0.5;
  FFadeDirection := 1;
  if aForce then FFadeAlpha := 0.0;
end;

procedure TDRLGFXIO.FadeOut( aTime : Single = 0.5; aWait : Boolean = False );
begin
  if not FSettings.Fade then
  begin
    FadeReset;
    Exit;
  end;
  FFadeTimer     := 0.0;
  FFadeTime      := aTime;
  FFadeDirection := -1;
  if aWait then
  begin
    FadeWait;
    FadeReset;
  end;
end;

procedure TDRLGFXIO.FadeReset;
begin
  FFadeTimer     := 0.0;
  FFadeDirection := 0;
  FFadeAlpha     := 1.0;
  FFadeTime      := 0.5;
end;

procedure TDRLGFXIO.FadeWait;
var iTime : DWord;
begin
  if FFadeDirection < 0 then
  begin
    iTime := FIODriver.GetMs;
    while ( FFadeAlpha > 0.0 ) and ( FIODriver.GetMs - iTime < 3000 ) do
      Delay(5);
  end;
end;

procedure TDRLGFXIO.Configure( aConfig : TDRLConfig; aReload : Boolean );
begin
  inherited Configure( aConfig, aReload );
  DeviceChanged;
end;

procedure TDRLGFXIO.Update( aMSec : DWord );
var iMousePoint : TIOPoint;
    iMousePos   : TVec2i;
    iMax        : TVec2i;
    iActive     : TVec2i;
    iValue      : TVec2f;
    iSizeY      : DWord;
    iSizeX      : DWord;
    iMinus      : Integer;
    iAbsolute   : TIORect;
    iP1, iP2    : TIOPoint;
    iMouse      : Boolean;
    iDrawLevel  : Boolean;
    iBloodValue : Single;
    iBloodTarget: Single;
begin
  if not Assigned( FQuadRenderer ) then Exit;

  if (FMCursor <> nil) and FMCursor.Active and (FTime - FLastMouseTime > 3000) then
  begin
    FMCursor.Active := False;
    if not isModal then
      FHintOverlay := '';
  end;

  iMouse := (FMCursor <> nil) and (FMCursor.Active) and FIODriver.GetMousePos( iMousePoint );

  if iMouse and (not FMouseLock) and (not isModal) and (FSettings.MouseEdgePan) and (FGPCamera = 0.0) then
  begin
    iMousePos := Vec2i( iMousePoint.X, iMousePoint.Y );
    iMax      := Vec2i( FIODriver.GetSizeX, FIODriver.GetSizeY );
    iActive   := Vec2i( iMax.X div 8, iMax.Y div 8 );
    iValue    := Vec2f;
    if iMousePos.X < iActive.X        then iValue.X :=-((iActive.X -        iMousePos.X) / iActive.X);
    if iMousePos.X > iMax.X-iActive.X then iValue.X := ((iActive.X -(iMax.X-iMousePos.X)) /iActive.X);
    if iMousePos.Y < iActive.Y        then iValue.Y :=-((iActive.Y -        iMousePos.Y) / iActive.Y) / 2;
    if iMousePos.Y > iMax.Y-iActive.Y then iValue.Y := ((iActive.Y -(iMax.Y-iMousePos.Y)) /iActive.Y) / 2;

    if (iValue.X <> 0) or (iValue.Y <> 0) then
    begin
      FSpriteMap.NewShift := Clamp( FSpriteMap.Shift + vvector.Ceil( iValue.Scaled( aMSec ) ), FSpriteMap.MinShift, FSpriteMap.MaxShift );
      FMouseLock :=
        ((FSpriteMap.NewShift.X = FSpriteMap.MinShift.X) or (FSpriteMap.NewShift.X = FSpriteMap.MaxShift.X))
     and ((FSpriteMap.NewShift.Y = FSpriteMap.MinShift.Y) or (FSpriteMap.NewShift.Y = FSpriteMap.MaxShift.Y));
    end;
  end;

  // Lean mode
  {
  if (not isModal) and (( FGPRight.X <> 0.0 ) or (FGPRight.Y <> 0.0 )) then
  begin
    FGPCamera := Minf( FGPCamera + aMSec * 0.005, Maxf( Abs(FGPRight.X), Abs(FGPRight.Y) ) );
    iActive := FSpriteMap.ShiftValue( Player.Position );
    iMax    := Vec2i( FIODriver.GetSizeX div 2, FIODriver.GetSizeX div 2 );
    FSpriteMap.NewShift := Clamp( iActive + Round(FGPRight * Vec2f(iMax).Scaled(FGPCamera)) , FSpriteMap.MinShift, FSpriteMap.MaxShift );
  end
  else if FGPCamera > 0.0 then
  begin
    FSpriteMap.NewShift := FSpriteMap.ShiftValue( Player.Position );
    FGPCamera := 0.0;
  end;
  }
  // Pan mode
  if (FTargeting or ( not isModal)) and (( FGPRight.X <> 0.0 ) or (FGPRight.Y <> 0.0 )) then
  begin
    FSpriteMap.NewShift := Clamp( FSpriteMap.Shift + vvector.Ceil( FGPRight.Scaled( aMSec ) ), FSpriteMap.MinShift, FSpriteMap.MaxShift );
  end;

  if (FTargeting or ( not isModal)) and (( FGPLeftDir.X <> 0 ) or (FGPLeftDir.Y <> 0 )) then
  begin
    if FTargeting
      then FSpriteMap.Marker := FSpriteMap.Target + FGPLeftDir
      else if ControllerActionHeld( CONTROLLER_MODIFIER_ALT )
        then FSpriteMap.Marker := FAutoTarget.Current + FGPLeftDir
        else FSpriteMap.Marker := Player.Position + FGPLeftDir;
  end
  else
    FSpriteMap.Marker := NewCoord2D(-1,-1);

  // Running screen shakes add their offsets to this.
  FSpriteMap.Offset := Vec2i( 0, 0 );
  FAnimations.Update( aMSec );
  UpdatePresentation( aMSec );

  iSizeY    := FIODriver.GetSizeY-2*FVPadding;
  iSizeX    := FIODriver.GetSizeX;
  glViewport( 0, FVPadding, iSizeX, iSizeY );

  glEnable( GL_TEXTURE_2D );
  glDisable( GL_DEPTH_TEST );
  glEnable( GL_BLEND );
  glBlendFunc( GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA );
  FProjection := GLCreateOrtho( 0, iSizeX, iSizeY, 0, -16384, 16384 );

  iDrawLevel := ( FRunStatus <> nil ) and ( FVisual <> nil )
    and ( ( FRunStatus.State in [ DSPlaying, DSEnding, DSFinished ] ) or ( FFadeDirection < 0 ) );
  if iDrawLevel then
  begin
    if FTIGConsoleView = nil then
       FConsole.HideCursor;
    //if not UI.AnimationsRunning then FSpriteMap.NewShift := FSpriteMap.ShiftValue( Player.Position );

    FSpriteMap.Update( aMSec, FProjection, Player.Flags[ BF_DARKNESS ] );
    Level.Particles.Update( aMSec * 0.001, @FSpriteMap.ParticlePlacement );
    FParticleEngine.Render( FSpriteMap.Engine );
    FAnimations.Draw;
    glEnable( GL_DEPTH_TEST );
    FSpriteMap.Draw;
    glDisable( GL_DEPTH_TEST );
  end;

  if FHudEnabled and ( FVisual <> nil ) then
  begin
    FMinimap.Render( FQuadSheet );

    iAbsolute := vutil.Rectangle( 1,1,FConsoleSizeX,FConsoleSizeY );
    iP1 := ConsoleCoordToDeviceCoord( iAbsolute.Pos );
    iP2 := ConsoleCoordToDeviceCoord( vutil.Point( iAbsolute.x2+1, iAbsolute.y+2 ) );
    QuadSheet.PushColoredQuad( TGLVec2i.Create( iP1.x, iP1.y ), TGLVec2i.Create( iP2.x, iP2.y ), TGLVec4f.Create( 0,0,0,0.8 ) );

    iMinus := 1;
    if FEffect = StatusInvert then
      iMinus := 2;
    iP1 := ConsoleCoordToDeviceCoord( vutil.Point( iAbsolute.x, iAbsolute.y2-iMinus ) );
    iP2 := ConsoleCoordToDeviceCoord( vutil.Point( iAbsolute.x2+1, iAbsolute.y2+2 ) );
    QuadSheet.PushColoredQuad( TGLVec2i.Create( iP1.x, iP1.y ), TGLVec2i.Create( iP2.x, iP2.y ), TGLVec4f.Create( 0,0,0,0.8 ) );
  end;

  FQuadRenderer.Update( FProjection );
  FQuadRenderer.Render( FQuadSheet );
  inherited Update( aMSec );

  if FSettings.BloodPulse then
  begin
    iBloodTarget := FBloodValueTarget;
    if iDrawLevel then
    begin
      iBloodValue := 0;

      if Player.HP < (Player.HPMax div 3) then
        iBloodValue += ( 0.8 - ( Player.HP / (Player.HPMax div 2) ) ) + Sin( (FTime / 1000)*5 ) * 0.2;

      if iBloodValue > 0.0 then
        iBloodTarget := Maxf( iBloodValue, FBloodValueTarget );
    end;

    if iBloodTarget > FBloodValue then
      FBloodValue += Minf( ( iBloodTarget - FBloodValue ), aMSec / 500 )
    else if iBloodTarget < FBloodValue then
      FBloodValue -= Minf( ( FBloodValue - iBloodTarget ), aMSec / 500 );

    if FBloodValueTarget > 0 then
      FBloodValueTarget -= Minf( FBloodValueTarget, aMSec / 500 );

    if iDrawLevel and (FBloodValue > 0.02) then
    begin
      FPostSheet.PushTexturedQuad(
        GLVec2i(1,1), GLVec2i( FIODriver.GetSizeX, FIODriver.GetSizeY ),
        GLVec4f(1,1,1,Clampf( FBloodValue, 0.0, 1.0 )),
        GLVec2f(), GLVec2f(1,1), FTextures['low_life_glow'].GLTexture );
    end;
  end;

  if FFadeDirection <> 0 then
  begin
    FFadeTimer += ( 0.001 * aMSec );
    FFadeAlpha := SmoothFade( FFadeTimer, FFadeTime, FFadeDirection > 0 );
    if FFadeTimer > FFadeTime then
    begin
      if FFadeDirection > 0 then FFadeAlpha := 1.0 else FFadeAlpha := 0.0;
      FFadeDirection := 0;
    end;
  end;

  if FFadeAlpha < 1.0 then
  begin
    FPostSheet.PushColoredQuad(
      GLVec2i(1,1), GLVec2i( FIODriver.GetSizeX, FIODriver.GetSizeY ),
      GLVec4f(0,0,0,Clampf( 1.0-FFadeAlpha, 0.0, 1.0 )), 16001 );
  end;

  if  FTextSheet <> nil             then FQuadRenderer.Render( FTextSheet );
  if (FPostSheet <> nil) and iMouse then FMCursor.Draw( iMousePoint, FLastUpdate, FPostSheet );
  if  FPostSheet <> nil             then FQuadRenderer.Render( FPostSheet );
end;

// The console keeps its size; only its scale and placement follow the drawable.
procedure TDRLGFXIO.DisplayChanged;
begin
  RecalculateScaling;
  // No console between the launcher and Initialize.
  if FConsole <> nil then
  begin
    CalculateConsoleParams;
    TGLConsoleRenderer( FConsole ).SetPositionScale( (FIODriver.GetSizeX - FConsoleSizeX*FFontSizeX*FFontMult) div 2, 0, FLineSpace, FFontMult );
    DeviceChanged;
  end;
  SetMinimapScale(FMiniScale);
  FSpriteMap.Recalculate( FTileScale, FFontMult, FScaledScreen );
  if Player <> nil then
    FSpriteMap.NewShift := FSpriteMap.ShiftValue( Player.Position );
end;

procedure TDRLGFXIO.CalculateConsoleParams;
begin
  FLineSpace := Max((FIODriver.GetSizeY - FConsoleSizeY*FFontSizeY*FFontMult - 2*FVPadding) div FConsoleSizeY div FFontMult,0);
end;

// Optionally presents the left stick's vertical axis as held UI up/down, so
// menus get their usual press and repeat behavior. Outside menus, or while
// targeting, the stick keeps its gameplay role and any held state is released.
procedure TDRLGFXIO.UpdateStickMenuNav( aValue : Integer );
const StickPress   = 16000;
      StickRelease = 12000;
var iUp   : Boolean;
    iDown : Boolean;
begin
  iUp   := False;
  iDown := False;
  if FSettings.StickMenuNav and isModal and ( not FTargeting ) then
  begin
    iUp   := ( aValue < -StickPress ) or ( FGPStickUp   and ( aValue < -StickRelease ) );
    iDown := ( aValue >  StickPress ) or ( FGPStickDown and ( aValue >  StickRelease ) );
  end;
  if iUp <> FGPStickUp then
    VTIG_GetIOState.EventState.SetState( VTIG_IE_UP, iUp );
  if iDown <> FGPStickDown then
    VTIG_GetIOState.EventState.SetState( VTIG_IE_DOWN, iDown );
  FGPStickUp   := iUp;
  FGPStickDown := iDown;
end;

function TDRLGFXIO.OnEvent( const iEvent : TIOEvent ) : Boolean;
var
  iValue                : Integer;
  iPhysicalLeftTrigger  : Boolean;
begin
  if ( iEvent.EType = VEVENT_PADAXIS ) then
  begin
    iValue := iEvent.PadAxis.Value;
    if iValue > 32000  then iValue := 32000;
    if iValue < -32000 then iValue := -32000;
    if ( iValue < 5000 ) and ( iValue > -5000 ) then iValue := 0;
    case iEvent.PadAxis.Axis of
      VPAD_AXIS_RIGHT_X : FGPRight.X := iValue / 32000;
      VPAD_AXIS_RIGHT_Y : FGPRight.Y := iValue / 32000;
      VPAD_AXIS_LEFT_X  : FGPLeft.X  := iValue / 32000;
      VPAD_AXIS_LEFT_Y  : FGPLeft.Y  := iValue / 32000;
    end;

    if iEvent.PadAxis.Axis in [ VPAD_AXIS_LEFT_X, VPAD_AXIS_LEFT_Y] then
      FGPLeftDir := AxisToDirection( FGPLeft );
    if iEvent.PadAxis.Axis = VPAD_AXIS_LEFT_Y then
      UpdateStickMenuNav( iEvent.PadAxis.Value );
  end;

  if ( iEvent.EType = VEVENT_PADDEVICE ) then
  begin
    FGPRight.Init();
    FGPLeft.Init();
    FGPLeftDir.Create(0,0);
    UpdateStickMenuNav( 0 );
  end;

  if ( iEvent.EType = VEVENT_PADDOWN ) then FGPDetected := True;
  if ( iEvent.EType = VEVENT_KEYDOWN ) then FGPDetected := False;

  if iEvent.EType in [ VEVENT_MOUSEMOVE, VEVENT_MOUSEDOWN ] then
  begin
    if ( FMCursor <> nil ) then FMCursor.Active := True;
    FLastMouseTime := FTime;
    FMouseLock     := False;

    if ( iEvent.EType = VEVENT_MOUSEMOVE ) and ( VMB_BUTTON_MIDDLE in iEvent.MouseMove.ButtonState ) then
        if ( FRunStatus <> nil ) and ( FRunStatus.State = DSPlaying ) and ( not isModal ) then
        begin
          FSpriteMap.NewShift := Clamp(
            Vec2i(
              FSpriteMap.NewShift.X - iEvent.MouseMove.RelPos.X,
              FSpriteMap.NewShift.Y - iEvent.MouseMove.RelPos.Y
            )
            , FSpriteMap.MinShift, FSpriteMap.MaxShift );
        end;
  end;

  if ( iEvent.EType = VEVENT_PADDOWN ) or ( iEvent.EType = VEVENT_PADUP ) then
  begin
    iPhysicalLeftTrigger := PadState.Active( VPAD_BUTTON_LEFTTRIGGER );
    case iEvent.Pad.Button of
      VPAD_BUTTON_DPAD_UP     : begin VTIG_GetIOState.EventState.SetState( VTIG_IE_1, iPhysicalLeftTrigger and iEvent.Pad.Pressed ); if iPhysicalLeftTrigger and iEvent.Pad.Pressed then Exit( isModal ) end;
      VPAD_BUTTON_DPAD_DOWN   : begin VTIG_GetIOState.EventState.SetState( VTIG_IE_4, iPhysicalLeftTrigger and iEvent.Pad.Pressed ); if iPhysicalLeftTrigger and iEvent.Pad.Pressed then Exit( isModal ) end;
      VPAD_BUTTON_DPAD_LEFT   : begin VTIG_GetIOState.EventState.SetState( VTIG_IE_2, iPhysicalLeftTrigger and iEvent.Pad.Pressed ); if iPhysicalLeftTrigger and iEvent.Pad.Pressed then Exit( isModal ) end;
      VPAD_BUTTON_DPAD_RIGHT  : begin VTIG_GetIOState.EventState.SetState( VTIG_IE_3, iPhysicalLeftTrigger and iEvent.Pad.Pressed ); if iPhysicalLeftTrigger and iEvent.Pad.Pressed then Exit( isModal ) end;
    end;
  end;

  Exit( inherited OnEvent( iEvent ) )
end;

procedure TDRLGFXIO.DrawHUD;
var i       : Byte;
    iItem   : TItem;
    iPosX   : Integer;
    iPosY   : Integer;
    iPoint  : vutil.TPoint;
    iCoord  : TCoord2D;
begin
  if ( Player <> nil ) and ( Level <> nil ) and (not isModal)
    and (FMCursor <> nil) and FMCursor.Active and FIODriver.GetMousePos( iPoint )
    and AnimationsBlockingFinished then
  begin
    iCoord := FSpriteMap.DevicePointToCoord( iPoint );
    if Level.isProperCoord( iCoord ) then
      if Level.isVisible(iCoord) and ( Level.Being[ iCoord ] <> nil )
        then
        begin
          FHintOverlay := Level.GetTargetDescription( Player, iCoord );
          FHintStatus  := Level.Being[ iCoord ].GetPerkSummary;
        end
        else
        begin
          FHintOverlay := Level.GetLookDescription(iCoord);
          FHintStatus  := '';
        end;
  end;

  inherited DrawHUD;
  if Player = nil then Exit;

  if IsGamepad and ControllerActionHeld( CONTROLLER_MODIFIER_RUN )
    and ( not isModal ) then
  begin
    iPosY := 4;
    iPosX := 2;
    if Player.Position.X < 20 then
      iPosX := 40;
    for i := 1 to 4 do
    begin
      iItem := nil;
      with Player.FQuickSlots[ i ] do
      begin
             if UID <> 0 then iItem := Player.Context.UIDs[ UID ] as TItem
        else if ID <> '' then iItem := Player.Inv.Find( ID );
      end;
      if iItem <> nil then
      begin
        VTIG_FreeLabel( '[{!{0}}] {1}', vutil.Point(iPosX,iPosY), [ PadQSlotChar[ i ], iItem.GetInvName ], ItemMenuColor( iItem ) );
        Inc( iPosY );
      end;
    end;
  end;
end;

function TDRLGFXIO.PushLayer(  aLayer : TIOLayer ) : TIOLayer;
begin
  if FMCursor <> nil then
  begin
    if ( FMCursor.Size = 0 ) and ( FTextures.Exists('cursor') ) then
      FMCursor.SetTextureID( FTextures.TextureID['cursor'], 32 );
    FMCursor.Active := FSettings.Mouse;
  end;
  Result := inherited PushLayer( aLayer );
end;

procedure TDRLGFXIO.VisualChanged;
begin
  FSpriteMap.SetVisual( FVisual );
end;

procedure TDRLGFXIO.EnterLevel( aCoord : TCoord2D );
begin
  UpdateMinimap;
  ResetCamera( aCoord );
end;

procedure TDRLGFXIO.UpdateMinimap;
begin
  if ( FRunStatus <> nil ) and ( FRunStatus.State in [ DSPlaying, DSEnding ] ) then
    FMinimap.Redraw( Level );
end;

procedure TDRLGFXIO.SetMinimapScale ( aScale : Byte ) ;
begin
  FMinimap.SetScale( aScale );
  FMinimap.SetPosition( Vec2i(
    FIODriver.GetSizeX - aScale*(MAXX+2) - 10,
    FIODriver.GetSizeY - aScale*(MAXY+2) - ( 10 + FFontMult*20*3 )
  ) );
  UpdateMinimap;
end;

procedure TDRLGFXIO.DeviceChanged;
begin
  FadeReset;
  FCellX := (FConsole.GetDeviceArea.Dim.X) div (FConsole.SizeX);
  FCellY := (FConsole.GetDeviceArea.Dim.Y) div (FConsole.SizeY);
end;

function TDRLGFXIO.DeviceCoordToConsoleCoord( aCoord : TIOPoint ) : TIOPoint;
begin
  aCoord := aCoord - FConsole.GetDeviceArea.Pos;
  aCoord.x := ( aCoord.x div FCellX );
  aCoord.y := ( aCoord.y div FCellY );
  Exit( PointUnit + aCoord );
end;

function TDRLGFXIO.ConsoleCoordToDeviceCoord( aCoord : TIOPoint ) : TIOPoint;
begin
  aCoord := aCoord - PointUnit;
  aCoord.x := ( aCoord.x * FCellX );
  aCoord.y := ( aCoord.y * FCellY );
  Exit( FConsole.GetDeviceArea.Pos + aCoord );
end;

procedure TDRLGFXIO.RenderUIBackgroundBlock( aUL, aBR : TIOPoint; aOpacity : Single = 0.85; aZ : Integer = 0 );
var iP1,iP2 : TIOPoint;
begin
  iP1 := ConsoleCoordToDeviceCoord( aUL + PointUnit );
  iP2 := ConsoleCoordToDeviceCoord( aBR + PointUnit );
  QuadSheet.PushColoredQuad( TGLVec2i.Create( iP1.x, iP1.y ), TGLVec2i.Create( iP2.x, iP2.y ), TGLVec4f.Create( 0,0,0,aOpacity ), aZ );
end;

procedure TDRLGFXIO.RenderUIBackground( aTexture : TTextureID; aZ : Integer = 0 );
var iImage          : TImage;
    iMin, iMax      : TGLVec2f;
    iSize, iSz, iTC : TGLVec2f;
begin
  if aTexture = 0 then Exit;
  iImage := FTextures.Texture[ aTexture ].Image;
  iTC.Init( iImage.RawX / iImage.SizeX, iImage.RawY / iImage.SizeY );

  iSize.Init( Driver.GetSizeX, Driver.GetSizeY );
  iMin.Init( 0,0 );
  iMax := iSize - GLVec2f( 1, 1 );

  if (iImage.RawX / iImage.RawY) > (iSize.X / iSize.Y) then
  begin
    iSz.X  := iImage.RawX * (FIODriver.GetSizeY / iImage.RawY);
    iMin.X := ( FIODriver.GetSizeX - iSz.X ) / 2;
    iMax.X := iMin.X + iSz.X;
  end
  else
  begin
    iSz.Y  := iImage.RawY * (FIODriver.GetSizeX / iImage.RawX);
    iMin.Y := ( FIODriver.GetSizeY - iSz.Y ) / 2;
    iMax.Y := iMin.Y + iSz.Y;
  end;

  QuadSheet.PushTexturedQuad(
    GLVec2i(Floor(iMin.X), Floor(iMin.Y)),
    GLVec2i(Floor(iMax.X), Floor(iMax.Y)),
    GLVec2f(0,0),iTC,
    FTextures.Texture[ aTexture ].GLTexture,
    aZ
  );
end;

procedure TDRLGFXIO.RunLauncherLayer( aLayer : TIOLayer );
var iRenderer : TGLConsoleRenderer;
    iTIGStyle : TTIGStyle;
begin
  RecalculateScaling;
  FConsoleSizeY := 25;
  FFontSizeY    := 19;
  FConsoleSizeX := 80;
  FFontSizeX    := 10;
  CalculateConsoleParams;
  iTIGStyle := VTIGDefaultStyle;
  iRenderer := TGLConsoleRenderer.Create( FIODriver, ReadDefaultFont, 80, 25, 0, [VIO_CON_CURSOR, VIO_CON_BGCOLOR, VIO_CON_EXTCOLOR ] );
  iRenderer.SetPositionScale( (FIODriver.GetSizeX - 80*10*FFontMult) div 2, 0, FLineSpace, FFontMult );
  iRenderer.GlyphStretch := True;
  TSDLIODriver(FIODriver).GamePadSupport := Store.IsSteamDeck or FUserConfig.GetBoolean( 'enable_gamepad' );
  inherited Initialize( iRenderer );
  DeviceChanged;
  iTIGStyle.Color[ VTIG_SELECTED_BACKGROUND_COLOR ] := DarkGray;
  VTIG_PushStyle( @iTIGStyle );
  inherited RunLauncherLayer( aLayer );
  VTIG_PopStyle;
  inherited Initialize( TIOConsoleRenderer( nil ) );
  Reset;
end;


end.
