{$INCLUDE drl.inc}
{
----------------------------------------------------
DFLEVEL.PAS -- Level data and handling for DRL
Copyright (c) 2002-2025 by Kornel Kisielewicz
----------------------------------------------------
}
unit dflevel;
interface
uses sysutils, classes,
     vluagamestack, vluaentitynode, vutil, vvision, vrltools, vnode, vluamapnode, vlua, vrandom, vvector, vparticleengine,
     dfdata, dfmap, dfthing, dfbeing, dfitem, dfplayer, drlhooks, drlperk, drlmarkers, drldecals, drlparticles, drlgamedata,
     drlpresentation;

type

{ TLevel }

TLevel = class(TLuaMapNode)
    constructor Create( aContext : TNodeContext; aGameRNG : TRNG; aData : TGameData ); reintroduce;
    procedure Init( aTable : TLuaTable; aIndex : Integer; aDifficulty : Byte );
    procedure InitializeParticles( aEngine : TParticleEngine );
    procedure BindPlayer( aPlayer : TPlayer );
    procedure BindRunStatus( aStatus : TRunStatus );
    procedure BindPresentation( aPresentation : IDRLPresentation );
    // Actions and AI may continue: the run is undecided and the player has not
    // been killed. Read at the moment of the check.
    function IsActive : Boolean;
    procedure AfterGeneration;
    procedure Enter;
    // Applies the deferred effects of PlaceFluid: recalculates fluid edges and
    // removes decals now on liquid. Called by the presentation, before it
    // samples the map.
    procedure UpdateFluids;
    procedure Clear;
    procedure FullClear;
    procedure Tick;
    procedure NukeTick;
    procedure NukeRun;
    procedure NukeCell( where : TCoord2D );
     
    function blocksVision( const aCoord : TCoord2D ) : boolean; override;
	
	{ Determines if the cell is explored by the player. }
	function CellExplored( coord : TCoord2D ) : boolean;
	
	{ Determine if the coord has an item visible to the player. }
	function ItemVisible( coord: TCoord2D; aItem: TItem ) : boolean;
	
	{ Determine if the coord has an item explored by the player. }
    { In console mode, these items are gray; in graphics they are darker. }
	function ItemExplored( coord: TCoord2D; aItem: TItem ) : boolean;
	
	{ Determine if the coord has a being visible to the player. }
	function BeingVisible( coord: TCoord2D; aBeing: TBeing ) : boolean;
	
    { Determine if the coord has a being explored by the player. }
    { In console mode, there is no difference, but in graphics they are darker. }
    function BeingExplored( coord: TCoord2D; aBeing: TBeing ) : boolean;
    
    { Determines if the coord has a being that the player can sense by Intuition. }
    function BeingIntuited( coord: TCoord2D; aBeing: TBeing ) : boolean;

    function AnimationVisible( aCoord: TCoord2D; aBeing: TBeing ) : boolean;

    {$IFDEF CORNERMAP}
    function  Corner( coord : TCoord2D ) : boolean;
    {$ENDIF}

    function CallHook( aHook : TCellHook; aCellID : Word; aWhat : TThing ) : Variant; overload;
    function CallHook( coord : TCoord2D;  Hook : TCellHook ) : Variant; overload;
    function CallHook( coord : TCoord2D; What : TThing; Hook : TCellHook ) : Variant; overload;
    procedure CallHook( aHook : Byte; const aParams : array of const );

    procedure DropCorpse( aCoord : TCoord2D; CellID : Byte );
    // The single way to place a fluid after generation: places aFluid at
    // aCoord with the fluid's hit points, unless the cell there is
    // CF_CRITICAL; returns whether it was placed. With a CF_HAZARD fluid, a
    // cell that was not CF_LIQUID calls its OnDestroy hook ( after the
    // change ), and an item that is neither IF_UNIQUE nor IF_NODESTROY is
    // destroyed. Fluid
    // edges and decals are updated by UpdateFluids. Generation writes cells
    // directly; Enter covers it.
    function PlaceFluid( const aCoord : TCoord2D; aFluid : Byte ) : Boolean;
    // Delays are presentation delays on the current action's timeline; the
    // destroy hooks run with HookDelay set to aDelay.
    function DamageTile( aCoord : TCoord2D; aDamage : Integer; aDamageType : TDamageType; aDelay : Integer; aFloor : Boolean = True ) : Boolean;
    // aKilledBy, if set, names the player's killer while it resolves.
    // aItem receives OnAreaDamage for each cell reached; a feature is not
    // credited as the source of the damage.
    procedure Explosion( aDelay : Integer; aCoord : TCoord2D; aData : TExplosionData; aItem : TItem; aKnockback : TDirection; aDamageMult : Single = 1.0; const aKilledBy : AnsiString = '' );
    procedure Shotgun( aSource, aTarget : TCoord2D; aDamage : TDiceRoll; aDamageMul : Single; aDamageType : TDamageType; aItem : TItem; aDelay : DWord );
    function Respawn( aCoord : TCoord2D ) : TBeing; overload;
    procedure Respawn( aChance : byte ); overload;
    function isEyeContact( const a : TLuaEntityNode; b : TCoord2D ) : boolean; override; overload;
    function isEyeContact( const a, b : TLuaEntityNode ) : boolean; override; overload;
    function isPassable( const aCoord : TCoord2D ) : Boolean; override;
    function isPassableExt( const aCoord : TCoord2D; aFlag : Byte = CF_BLOCKMOVE ) : Boolean;
    function isShotPassable( const aCoord : TCoord2D ) : Boolean;
    function isEmpty( const aCoord : TCoord2D; aEmptyFlags : TFlags32 = []) : Boolean; override;
    function cellFlagSet( coord : TCoord2D; Flag : byte) : Boolean;
    procedure playSound( const aSoundID : DWord; aCoord : TCoord2D; aDelay : DWord = 0 ); overload;
    procedure playSound( const SoundID : string; coord : TCoord2D; aDelay : DWord = 0 ); overload;
    procedure playSound( const BaseID,SoundID : string; coord : TCoord2D ); overload;
    function GetEnemiesVisible : Word;

    function DropItem ( aItem  : TItem;  aCoord : TCoord2D; aNoHazard : Boolean; aDropAnim : Boolean ) : boolean;  // raises EPlacementException
    function SpawnBeing( aNID : Byte; aCoord : TCoord2D; aRespawn : Boolean = False ) : TBeing;
    procedure DropBeing( aBeing : TBeing; aCoord : TCoord2D ); // raises EPlacementException

    procedure Remove( Node : TNode ); override;
    procedure Add( aThing : TThing; aWhere : TCoord2D ); reintroduce;

    procedure ScriptLevel(script : string);

    function RandomCoord( aEmptyFlags : TFlags32 ) : TCoord2D; // raises EPlacementException

    destructor Destroy; override;

    procedure DestroyItem( coord : TCoord2D );
    procedure Blood( aCoord : TCoord2D ); overload;
    procedure Blood( aPosition : TCoord2D; aFrom : TDirection; aAmount : LongInt; aSpray : Boolean;
      aDelay : Integer = 0; aOverkill : Boolean = False ); overload;
    // Decals placed now appear after aDelay ms.
    procedure BloodDecal( aPosition : TCoord2D; aFrom : TDirection; aAmount : LongInt; aRange : Single; aDelay : Integer );
    procedure Kill( aBeing : TBeing );
    procedure UpdateKillState;
    function ActiveBeing : TBeing;
    procedure CalculateVision( aCoord : TCoord2D; aVisionRange : Byte );

    procedure Place( aThing : TThing; aCoord : TCoord2D );
    function EntityFromStream( aStream : TStream; aEntityID : Byte ) : TLuaEntityNode; override;
    constructor CreateFromStream( aStream : TStream; aContext : TNodeContext; aGameRNG : TRNG; aData : TGameData ); reintroduce;
    procedure WriteToStream( aStream : TStream ); override;

    function EnemiesLeft( aUnique : Boolean = False ) : DWord;
    function GetLookDescription( aWhere : TCoord2D ) : Ansistring;
    function GetTargetDescription( aSource : TBeing; aWhere : TCoord2D ) : Ansistring;
    procedure UpdateAutoTarget( aAutoTarget : TAutoTarget; aBeing : TBeing; aRange : Integer );
    function PushItem( aWho : TBeing; aWhat : TItem; aFrom, aTo : TCoord2D ) : Boolean;
    function SwapBeings( aA, aB : TCoord2D ) : Boolean;
    procedure CalculateRotation( aCoord : TCoord2D ); inline;

    class procedure RegisterLuaAPI( aLua : TLua );

    function HasHook( aHook : Word ) : Boolean; override;
    function GetPerkList : TPerkList;
    function GetPerkLabel( aID : Integer ) : AnsiString;
    function GetPerkDescription( aID : Integer ) : AnsiString;

  private
    procedure RecalcFluids;
    procedure WipeLiquidDecals;
    function GetCellRotationMask( aCell : TCoord2D ) : Byte;
    function GetCellDoorRotation( aCell : TCoord2D ) : Byte;
    // Whether a landed particle's decal is one of the engine's blood decals.
    function IsBloodDecal( aSprite : DWord ) : Boolean;
    function GetBloodDecalSprite( aCoord, aOrigin : TCoord2D; aFloorSprite : DWord = 0 ) : DWord;
    procedure AddDecal( const aPosition : TVec3f; aDecalSprite : DWord; const aOrigin : TVec3f );
    function CellToID( const aCell : Byte ) : AnsiString; override;
    function  getCell( const aWhere : TCoord2D ) : byte; override;
    procedure putCell( const aWhere : TCoord2D; const aWhat : byte ); override;
    function  getBeing( const coord : TCoord2D ) : TBeing; override;
    function  getItem( const coord : TCoord2D ) : TItem; override;
    // Calls the cell's OnDestroy( coord, damage_type ) hook, if defined.
    procedure CallDestroyHook( aCoord : TCoord2D; aCellID : Word; aDamageType : TDamageType );
    // Presents a change of the cell with the current HookDelay.
    procedure HoldCellChange( const aCoord : TCoord2D );
  private
    FPlayer        : TPlayer; // Borrowed from Session; nil before/after a run.
    FRunStatus     : TRunStatus; // Borrowed from Session, which outlives the level.
    FPresentation  : IDRLPresentation; // Borrowed from IO, which outlives the level.
    FData          : TGameData;
    FMap           : TMap;
    FIndex         : Integer;
    FStatus        : Word; // level result
    FStyle         : Byte;
    FBoss          : TUID;

    FLTime         : DWord;
    FEmpty         : Boolean;

    FDangerLevel   : Word;
    FAccuracyBonus : Integer;

    FActiveBeing   : TBeing;
    FHookDelay     : Integer;
    // Set by PlaceFluid and Enter; cleared by UpdateFluids.
    FFluidsDirty   : Boolean;

    FFeeling       : AnsiString;
    FMusicID       : AnsiString;
    FSName         : AnsiString;
    FAbbr          : AnsiString;

    FMarkers       : TMarkerStore;
    FDecals        : TDecalStore;
    FParticles     : TParticleStore;
    FPerks         : TPerks;
  private
    function getCellBottom( Index : TCoord2D ): Byte;
    function getCellTop( Index : TCoord2D ): Byte;
    function getRotation( Index : TCoord2D ): Byte;
    function getStyle( Index : TCoord2D ): Byte;
    function getFStyle( Index : TCoord2D ): Byte;
    function getDeco( Index : TCoord2D ): Byte;
    function getFloorCell( Index : TCoord2D ): Byte;
    function getSpriteTop( Index : TCoord2D ): TSprite;
    function getSpriteBottom( Index : TCoord2D ): TSprite;
  public
    property Player    : TPlayer                    read FPlayer;
    property RunStatus : TRunStatus                 read FRunStatus;
    property Presentation : IDRLPresentation       read FPresentation;
    property Perks     : TPerks                     read FPerks;
    property Data      : TGameData                  read FData;
    property Markers   : TMarkerStore               read FMarkers;
    property Particles : TParticleStore             read FParticles;
    property Decals    : TDecalStore                read FDecals;
    property AccuracyBonus : Integer                read FAccuracyBonus;
    // Presentation delay of the event being resolved, on the current
    // action's timeline. Cell changes and things added or removed meanwhile
    // are presented after it, and Lua explosion delays are relative to it.
    // Set and restored by the routines that know the timing: DamageTile,
    // Explosion, Shotgun, TBeing.Kill and TBeing.Knockback.
    property HookDelay     : Integer                read FHookDelay write FHookDelay;
    property Item     [ Index : TCoord2D ] : TItem  read getItem;
    property Being    [ Index : TCoord2D ] : TBeing read getBeing;
    property CellBottom [ Index : TCoord2D ] : Byte read getCellBottom;
    property CellTop    [ Index : TCoord2D ] : Byte read getCellTop;
    property CStyle   [ Index : TCoord2D ] : Byte   read getStyle;
    property FlrStyle [ Index : TCoord2D ] : Byte   read getFStyle;
    property Deco     [ Index : TCoord2D ] : Byte   read getDeco;
    property Floor    [ Index : TCoord2D ] : Byte   read getFloorCell;
    property Rotation [ Index : TCoord2D ] : Byte   read getRotation;

    property SpriteTop    [ Index : TCoord2D ] : TSprite read getSpriteTop;
    property SpriteBottom [ Index : TCoord2D ] : TSprite read getSpriteBottom;
  published
    property LTime        : DWord      read FLTime;
    property Boss         : TUID       read FBoss        write FBoss;
    property Empty        : Boolean    read FEmpty;
    property Status       : Word       read FStatus      write FStatus;
    property Name         : AnsiString read FName        write FName;
    property SName        : AnsiString read FSName       write FSName;
    property Abbr         : AnsiString read FAbbr        write FAbbr;
    property Danger_Level : Word       read FDangerLevel write FDangerLevel;
    property Style        : Byte       read FStyle;
    property Feeling      : AnsiString read FFeeling     write FFeeling;
    property id           : AnsiString read FID;
    property Music_ID     : AnsiString read FMusicID     write FMusicID;
    property Index        : Integer    read FIndex;
    property EnemiesVisible: Word      read GetEnemiesVisible;
  end;

implementation

uses math, typinfo,
     vlualibrary, vluatools, vdebug, vmath;

procedure TLevel.ScriptLevel(script : string);
begin
  with FContext.Lua.GetTable( ['levels', script] ) do
  try
    FID := Script;

    if IsString('welcome') then
    begin
      FPresentation.Msg( GetString('welcome') );
      FFeeling := GetString('welcome');
    end;
    FStatus := 0;
    FBoss   := 0;
    FName   := GetString( 'name' );
    FSName  := GetString( 'sname','' );
    FAbbr   := GetString( 'abbr','' );
    if FSName = '' then FSName := FName;
    Call('Create',[]);
    Include( FFlags, LF_SCRIPT );
  finally
    Free;
  end;
  AfterGeneration;
end;

function TLevel.RandomCoord( aEmptyFlags : TFlags32 ) : TCoord2D;
const LIMES = 10000;
var iCount : Word;
begin
  iCount := 0;
  repeat
    RandomCoord := FArea.RandomInnerCoord( FGameRNG );
    Inc( iCount );
  until isEmpty( RandomCoord, aEmptyFlags ) or ( iCount > LIMES );
  if ( iCount > LIMES ) then raise EPlacementException.Create('');
end;

function TLevel.isEmpty( const aCoord : TCoord2D; aEmptyFlags : TFlags32 = []) : Boolean;
var iItem : TItem;
begin
  if aEmptyFlags = [] then aEmptyFlags := [EF_NOITEMS,EF_NOBEINGS,EF_NOBLOCK,EF_NOSTAIRS];
  if not inherited isEmpty( aCoord, aEmptyFlags ) then Exit( False );
  isEmpty := True;
  iItem := Item[ aCoord ];
  if EF_NOBLOCKFLY in aEmptyFlags then
  begin
    if cellFlagSet(aCoord,CF_BLOCKFLY) then Exit(False);
    if (iItem <> nil) and (iItem.Flags[IF_BLOCKMOVE]) then Exit(False);
  end;
  if EF_NOVISION in aEmptyFlags then if blocksVision(aCoord) then Exit(False);
  if EF_NOSTAIRS in aEmptyFlags then if CellHook_OnExit in FData.Cells[Cell[aCoord]].Hooks then Exit(False);
  if EF_NOTELE   in aEmptyFlags then if (iItem <> nil) and (iItem.IType = ITEMTYPE_TELE) then Exit(False);
  if EF_NOHARM   in aEmptyFlags then if cellFlagSet(aCoord,CF_HAZARD) then Exit(False);
  if EF_NOLIQUID in aEmptyFlags then if cellFlagSet(aCoord,CF_LIQUID) then Exit(False);
  if EF_NOSAFE   in aEmptyFlags then if Distance(aCoord,FPlayer.Position) < PlayerSafeZone then Exit(False);
  if EF_NOSPAWN  in aEmptyFlags then if LightFlag[ aCoord, lfNoSpawn ] then Exit(False);
  if EF_CANTELE  in aEmptyFlags then if LightFlag[ aCoord, lfNoTele ] then Exit(False);
end;

function TLevel.cellFlagSet( coord : TCoord2D; Flag : byte) : Boolean;
begin
  Exit(Flag in FData.Cells[ GetCell( coord ) ].Flags);
end;

procedure TLevel.playSound( const aSoundID: DWord; aCoord : TCoord2D; aDelay : DWord = 0 );
begin
  FPresentation.PlaySound(aSoundID, aCoord, aDelay);
end;

procedure TLevel.playSound(const SoundID: string; coord : TCoord2D; aDelay : DWord = 0 );
begin
  FPresentation.PlaySound(FPresentation.ResolveSoundID([SoundID]), coord, aDelay );
end;

procedure TLevel.playSound(const BaseID, SoundID: string; coord : TCoord2D );
begin
  FPresentation.PlaySound(FPresentation.ResolveSoundID([BaseID+'.'+SoundID,SoundID]), coord );
end;

function TLevel.GetEnemiesVisible : Word;
var iNode  : TNode;
begin
  GetEnemiesVisible := 0;
  for iNode in Self do
    if iNode is TBeing then
      if TBeing(iNode).isVisible then
        if not TBeing(iNode).isPlayer then
          if not TBeing(iNode).Flags[ BF_FRIENDLY ] then
            if not TBeing(iNode).Flags[ BF_NOKILL ] then
            Inc(GetEnemiesVisible);
end;

procedure TLevel.Place( aThing: TThing; aCoord: TCoord2D);
begin
  aThing.Position := aCoord;
  Add( aThing, aCoord );
end;


function TLevel.EntityFromStream ( aStream : TStream; aEntityID : Byte ) : TLuaEntityNode;
begin
  case aEntityID of
    ENTITY_BEING : Exit( TBeing.CreateFromStream( aStream, FContext, FData.Perks ) );
    ENTITY_ITEM  : Exit( TItem.CreateFromStream( aStream, FContext, FData.Perks ) );
  end;
end;

constructor TLevel.CreateFromStream( aStream : TStream; aContext : TNodeContext; aGameRNG : TRNG; aData : TGameData );
begin
  FData := aData;
  inherited CreateFromStream( aStream, aContext, aGameRNG );

  aStream.Read( FMap,   SizeOf( FMap ) );
  aStream.Read( FIndex, SizeOf( FIndex ) );
  FStatus := aStream.ReadWord();
  FStyle  := aStream.ReadByte();
  FLTime  := aStream.ReadDWord();
  aStream.Read( FBoss, SizeOf( FBoss ) );
  aStream.Read( FEmpty, SizeOf( FEmpty ) );
  FDangerLevel := aStream.ReadWord();
  aStream.Read( FAccuracyBonus, SizeOf( FAccuracyBonus ) );
  FID          := aStream.ReadAnsiString();
  FFeeling     := aStream.ReadAnsiString();
  FMusicID     := aStream.ReadAnsiString();
  FSName       := aStream.ReadAnsiString();
  FAbbr        := aStream.ReadAnsiString();

  FMarkers     := TMarkerStore.CreateFromStream( aStream );
  FDecals      := TDecalStore.CreateFromStream( aStream );
  FParticles   := TParticleStore.Create( FContext.UIDs );
  FPerks       := TPerks.CreateFromStream( aStream, Self, FData.Perks );

  FActiveBeing := nil;
end;

procedure TLevel.WriteToStream( aStream : TStream );
var aID : Ansistring;
begin
  aID := FID;
  FID := 'default';
  inherited WriteToStream( aStream );

  aStream.Write( FMap, SizeOf( FMap ) );
  aStream.Write( FIndex, SizeOf( FIndex ) );
  aStream.WriteWord( FStatus );
  aStream.WriteByte( FStyle );
  aStream.WriteDWord( FLTime );
  aStream.Write( FBoss, SizeOf( FBoss ) );
  aStream.Write( FEmpty, SizeOf( FEmpty ) );
  aStream.WriteWord( FDangerLevel );
  aStream.Write( FAccuracyBonus, SizeOf( FAccuracyBonus ) );
  aStream.WriteAnsiString( aID );
  aStream.WriteAnsiString( FFeeling );
  aStream.WriteAnsiString( FMusicID );
  aStream.WriteAnsiString( FSName );
  aStream.WriteAnsiString( FAbbr );

  FMarkers.WriteToStream( aStream );
  FDecals.WriteToStream( aStream );
  FPerks.WriteToStream( aStream );

//    FActiveBeing : TBeing;
end;

function TLevel.EnemiesLeft( aUnique : Boolean = False ) : DWord;
var iEnemies : DWord;
    iNode    : TNode;
begin
  iEnemies := 0;
  for iNode in Self do
    if iNode is TBeing then
      if ( not TBeing(iNode).isPlayer ) and ( not iNode.Flags[ BF_FRIENDLY ] ) and ( not iNode.Flags[ BF_ILLUSION ] ) and ( not iNode.Flags[ BF_NOKILL ] ) then
        if ( not aUnique ) or ( not iNode.Flags[ BF_RESPAWN ] ) then
          Inc( iEnemies );
  Exit( iEnemies );
end;

constructor TLevel.Create( aContext : TNodeContext; aGameRNG : TRNG; aData : TGameData );
begin
  FData := aData;
  inherited Create( 'default', MaxX, MaxY, 15, aContext, aGameRNG );

  Assert( dfdata.EF_NOBLOCK  = vluamapnode.EF_NOBLOCK );
  Assert( dfdata.EF_NOITEMS  = vluamapnode.EF_NOITEMS );
  Assert( dfdata.EF_NOBEINGS = vluamapnode.EF_NOBEINGS );

  FMarkers   := TMarkerStore.Create;
  FDecals    := TDecalStore.Create;
  FParticles := TParticleStore.Create( FContext.UIDs );
  FPerks     := TPerks.Create( Self, FData.Perks );
  FIndex     := 0;
end;

procedure TLevel.BindPlayer( aPlayer : TPlayer );
begin
  FPlayer := aPlayer;
end;

procedure TLevel.BindRunStatus( aStatus : TRunStatus );
begin
  FRunStatus := aStatus;
end;

procedure TLevel.BindPresentation( aPresentation : IDRLPresentation );
begin
  FPresentation := aPresentation;
end;

function TLevel.IsActive : Boolean;
begin
  Exit( FRunStatus.Undecided and ( not FPlayer.Killed ) );
end;

procedure TLevel.InitializeParticles( aEngine : TParticleEngine );
begin
  FParticles.Initialize( FData.Emitters, aEngine );
  if aEngine <> nil then aEngine.DecalCallback := @AddDecal;
end;

function TLevel.IsBloodDecal( aSprite : DWord ) : Boolean;
var iDecal : DWord;
begin
  if aSprite = 0 then Exit( False );
  for iDecal in FPresentation.EngineSprites.BloodDecals do
    if iDecal = aSprite then Exit( True );
  Exit( False );
end;

procedure TLevel.AddDecal( const aPosition : TVec3f; aDecalSprite : DWord; const aOrigin : TVec3f );
var iPos    : TVec2i;
    iCoord  : TCoord2D;
    iOrigin : TCoord2D;
begin
  iPos.X := Round( aPosition.X ) + 16;
  iPos.Y := Round( aPosition.Y ) + 16;
  iCoord := NewCoord2D( ( iPos.X + 16 ) div 32, ( iPos.Y + 16 ) div 32 );
  if IsBloodDecal( aDecalSprite ) then
  begin
    iOrigin := NewCoord2D( ( Round( aOrigin.X ) + 32 ) div 32,
      ( Round( aOrigin.Y ) + 32 ) div 32 );
    aDecalSprite := GetBloodDecalSprite( iCoord, iOrigin, aDecalSprite );
    if aDecalSprite = 0 then Exit;
  end
  else
  begin
    if not isProperCoord( iCoord ) then Exit;
    if cellFlagSet( iCoord, CF_LIQUID ) then Exit;
    if cellFlagSet( iCoord, CF_BLOCKMOVE ) then Exit;
  end;
  FDecals.Add( iPos, aDecalSprite );
end;

procedure TLevel.Init( aTable : TLuaTable; aIndex : Integer; aDifficulty : Byte );
begin
  FContext.Lua.Stack.ClearLuaProperties( Self );
  FActiveBeing := nil;

  FIndex := aIndex;
  FBoss := 0;
  FLTime  := 0;
  FStyle := aTable.GetInteger( 'style', 0 );
  FullClear;
  FName := aTable.GetString( 'name', '' );
  FSName := FName;
  FAbbr  := '';
  FDangerLevel := aTable.GetInteger( 'danger', 0 );
  FID := 'level'+IntToStr(FIndex);
  FFlags := [];
  FEmpty := False;
  FHooks := [];
  FFeeling := '';
  FMusicID := '';
 
  if FContext.Lua.Get( [ 'diff', aDifficulty, 'respawn' ] ) then Include( FFlags, LF_RESPAWN );
  FAccuracyBonus := FContext.Lua.Get( [ 'diff', aDifficulty, 'accuracybonus' ] );
  if aTable.IsString( 'sname' ) then FSName := aTable.GetString( 'sname' );
  if aTable.IsString( 'abbr' ) then FAbbr := aTable.GetString( 'abbr' );
end;

procedure TLevel.AfterGeneration;
var iCoord : TCoord2D;
    iCell  : Integer;
    iFlags : TFlags;
    iBase  : Integer;
    iWall  : Integer;
    iFloor : Integer;
begin
  iFloor := FContext.Lua.Defines[ FContext.Lua.Get(['generator','styles',FStyle,'floor'] ) ];
  iWall  := FContext.Lua.Defines[ FContext.Lua.Get(['generator','styles',FStyle,'wall'] ) ];
  for iCoord in FArea do
  begin
    iCell   := GetCell(iCoord);
    iFlags  := FData.Cells[iCell].Flags;
    if CF_OVERLAY in iFlags then
    begin
      if (CF_STICKWALL in iFlags) and (not (CF_OPENABLE in iFlags)) then
        iBase := iWall
      else
      begin
        iBase := Floor[iCoord];
        if iBase = 0 then iBase := iFloor;
      end;
      PutCell(iCoord,iBase);
      PutCell(iCoord,iCell);
    end;
  end;
end;

procedure TLevel.Enter;
var iCoord : TCoord2D;
begin
  for iCoord in FArea do
    CalculateRotation( iCoord );
  FFluidsDirty := True;
  for iCoord in FArea do
    HitPoints[iCoord] := FData.Cells[GetCell(iCoord)].HP;
end;

function TLevel.GetCellRotationMask( aCell : TCoord2D ) : Byte;
var iT,iB,iL,iR : Boolean;
  function IsWall( aCoord : TCoord2D ) : Boolean; inline;
  begin
    if not isProperCoord( aCoord ) then Exit(True);
    if ((CF_STICKWALL in FData.Cells[CellBottom[ aCoord ]].Flags) or
      ((CellTop[ aCoord ] <> 0) and
      (CF_STICKWALL in FData.Cells[CellTop[ aCoord ]].Flags))) then Exit( True );
    Exit( False );
  end;
  function AddIf( aBool : Boolean; aValue : Byte ) : Byte; inline;
  begin
    if aBool then Exit( aValue ) else Exit( 0 );
  end;
begin
  iT := IsWall( aCell.ifInc(  0, -1 ) );
  iB := IsWall( aCell.ifInc(  0,  1 ) );
  iL := IsWall( aCell.ifInc( -1,  0 ) );
  iR := IsWall( aCell.ifInc(  1,  0 ) );
  GetCellRotationMask :=
    AddIf( ( iT and iL ) and IsWall( aCell.ifInc( -1,-1) ),  1 ) +
    AddIf( iT, 2 ) +
    AddIf( ( iT and iR ) and IsWall( aCell.ifInc(  1,-1) ),  4 ) +
    AddIf( iL, 8 ) +

    AddIf( iR, 16 ) +
    AddIf( ( iB and iL ) and IsWall( aCell.ifInc( -1,1) ),  32 ) +
    AddIf( iB, 64 ) +
    AddIf( ( iB and iR ) and IsWall( aCell.ifInc(  1,1) ),  128 );
end;

function TLevel.GetCellDoorRotation( aCell : TCoord2D ) : Byte;
  function IsWall( aCoord : TCoord2D ) : Boolean; inline;
  begin
    if not isProperCoord( aCoord ) then Exit( True );
    if ((CF_STICKWALL in FData.Cells[CellBottom[ aCoord ]].Flags) or
      ((CellTop[ aCoord ] <> 0) and
      (CF_STICKWALL in FData.Cells[CellTop[ aCoord ]].Flags))) then Exit( True );
    Exit( False );
  end;
begin
  GetCellDoorRotation := 0;
  if IsWall( aCell.ifInc( 0, -1 ) ) and IsWall( aCell.ifInc( 0, 1 ) ) then
    GetCellDoorRotation := 1;
end;

procedure TLevel.CalculateRotation( aCoord : TCoord2D ); inline;
var iFlags : TFlags;
    iCell  : Byte;
begin
  iFlags := FData.Cells[CellBottom[aCoord]].Sprite[0].Flags;
  if SF_MULTI in iFlags    then FMap.Rotation[aCoord.x,aCoord.y] := GetCellRotationMask( aCoord );
  if SF_DOORHACK in iFlags then FMap.Rotation[aCoord.x,aCoord.y] := GetCellDoorRotation( aCoord );
  iCell := CellTop[aCoord];
  if iCell <> 0 then
  begin
    iFlags := FData.Cells[iCell].Sprite[0].Flags;
    if SF_DOORHACK in iFlags then FMap.Rotation[aCoord.x,aCoord.y] := GetCellDoorRotation( aCoord );
  end;
  NoteChange;
end;

procedure TLevel.UpdateFluids;
begin
  if not FFluidsDirty then Exit;
  FFluidsDirty := False;
  RecalcFluids;
  WipeLiquidDecals;
end;

procedure TLevel.WipeLiquidDecals;
var i      : Integer;
    iDecal : TDecal;
    iCoord : TCoord2D;
begin
  for i := 0 to FDecals.Data.Size - 1 do
  begin
    iDecal := FDecals.Data[i];
    if iDecal.Sprite = 0 then Continue;
    iCoord := NewCoord2D( ( iDecal.Position.X + 16 ) div 32, ( iDecal.Position.Y + 16 ) div 32 );
    if isProperCoord( iCoord ) and cellFlagSet( iCoord, CF_LIQUID ) then
      FDecals.Remove( i );
  end;
end;

procedure TLevel.RecalcFluids;
var iC                 : TCoord2D;
    iNX, iPX, iNY, iPY : Byte;
    iValue             : Byte;

  function FluidFlag( c : TCoord2D; Value : Byte ) : Byte;
  begin
    if not isProperCoord( c ) then Exit(0);
    if not (SF_FLUID in FData.Cells[CellBottom[ c ]].Sprite[0].Flags)
      then Exit( Value )
      else Exit( 0 );
  end;
begin
  if LF_SHARPFLUID in FFlags then Exit;
  for iC in FArea do
    if SF_FLUID in FData.Cells[CellBottom[ iC ]].Sprite[0].Flags then
    begin
      iNY := FluidFlag( iC.ifInc( 0,-1), 1 );
      iPY := FluidFlag( iC.ifInc( 0,+1), 2 );
      iNX := FluidFlag( iC.ifInc(-1, 0), 4 );
      iPX := FluidFlag( iC.ifInc(+1, 0), 8 );
      iValue := iNX + iPX + iNY + iPY;

      if FData.Rules.NewFloorLayout then
      begin
        if ( iNX + iNY = 0 ) then iValue += FluidFlag( iC.ifInc(-1,-1), 16 );
        if ( iNX + iPY = 0 ) then iValue += FluidFlag( iC.ifInc(-1,+1), 32 );
        if ( iPX + iNY = 0 ) then iValue += FluidFlag( iC.ifInc(+1,-1), 64 );
        if ( iPX + iPY = 0 ) then iValue += FluidFlag( iC.ifInc(+1,+1), 128 );
      end;

      FMap.Rotation[iC.x,iC.y] := iValue;
  end;
  NoteChange;
end;

procedure TLevel.Clear;
begin
  FHooks := [];
  DestroyChildren;
  ClearEntities;
  FMarkers.Clear;
  FDecals.Clear;
  FPerks.Clear;
  FParticles.Clear;
end;

procedure TLevel.FullClear;
var x,y         : Byte;
    iFloorCell  : Integer;
    iFloorStyle : Byte;
begin
  ClearAll;
  ClearEntities;
  FMarkers.Clear;
  FDecals.Clear;
  iFloorCell  := 0;
  iFloorStyle := 0;
  if FStyle > 0 then
  begin
    iFloorCell     := FContext.Lua.Defines[FContext.Lua.Get(['generator','styles',FStyle,'floor'])];
    iFloorStyle    := FContext.Lua.Get(['generator','styles',FStyle,'style'],0);
  end;
  with FMap do
  for x := 1 to MaxX do
    for y := 1 to MaxY do
    begin
      Style[x,y]    := 0;
      Deco[x,y]     := 0;
      Overlay[x,y]  := 0;
      Rotation[x,y] := 0;
      Floor[x,y]    := iFloorCell;
      FStyle[x,y]   := iFloorStyle;
      if (x = 1) or (y = 1) or ( x = MaxX ) or ( y = MaxY ) then LightFlag[ NewCoord2D(x,y), lfPermanent ] := True;
    end;
end;

function TLevel.CellExplored( coord: TCoord2D ): boolean;
begin
  if FPlayer.Flags[ BF_DARKNESS ] and not isVisible( coord ) then Exit(False);
  if FPlayer.Flags[ BF_STAIRSENSE ] and (CF_STAIRSENSE in FData.Cells[ GetCell(coord) ].Flags) then Exit(True);
  Exit(isExplored( coord ));
end;

function TLevel.ItemVisible( coord: TCoord2D; aItem: TItem ) : boolean;
begin
  if aItem = nil then Exit(False);
  if isVisible( coord ) then Exit(True);
  if aItem.Flags[ IF_REVEALED ] then Exit(True);
  if FPlayer.Flags[ BF_DARKNESS ] then Exit(False);
  if ( LF_ITEMSVISIBLE in FFlags ) and ( ( not aItem.isFeature ) or ( aItem.Flags[IF_HIGHLIGHT] ) ) then Exit(True);
  Exit(False);
end;

function TLevel.ItemExplored( coord: TCoord2D; aItem: TItem ) : boolean;
begin
  if aItem = nil then Exit(False);
  if FPlayer.Flags[ BF_DARKNESS ] and not isVisible( coord ) then Exit(False);
  Exit(isExplored( coord ));
end;
	
function TLevel.BeingVisible( coord: TCoord2D; aBeing: TBeing ) : boolean;
begin
  if aBeing = nil then Exit(False);
  Exit(isVisible( coord ));
end;

function TLevel.BeingExplored( coord: TCoord2D; aBeing: TBeing ) : boolean;
begin
  if aBeing = nil then Exit(False);
  if aBeing.Flags[ BF_VISIBLE ] then Exit( True );
  if FPlayer.Flags[ BF_DARKNESS ] and not isVisible( coord ) then Exit(False);
  Exit( LF_BEINGSVISIBLE in FFlags );
end;

function TLevel.BeingIntuited( coord: TCoord2D; aBeing: TBeing ) : boolean;
begin
  if aBeing = nil then Exit(False);
  Exit(aBeing.Flags[ BF_INTUITED ]);
end;

function TLevel.AnimationVisible( aCoord : TCoord2D; aBeing : TBeing ) : boolean;
begin
   if aBeing = nil then Exit(False);
   if isVisible( aCoord ) then Exit( True );
   if aBeing.Flags[ BF_VISIBLE ] then Exit( True );
   if FPlayer.Flags[ BF_DARKNESS ] then Exit(False);
   Exit( LF_BEINGSVISIBLE in FFlags );
end;

{$IFDEF CORNERMAP}
function TLevel.Corner ( coord : TCoord2D ) : boolean;
begin
  Exit( LightFlag[ coord, lfCorner ] );
end;
{$ENDIF CORNERMAP}

function TLevel.CallHook( aHook: TCellHook; aCellID : Word; aWhat: TThing ) : Variant;
begin
  if aHook in FData.Cells[ aCellID ].Hooks
    then CallHook := FContext.Lua.ProtectedCall( [ 'cells', aCellID, CellHooks[ aHook ] ], [aWhat] )
    else CallHook := False;
end;

function TLevel.CallHook( coord : TCoord2D; Hook: TCellHook ) : Variant;
var iCellID : Byte;
begin
  iCellID := GetCell( coord );
  if Hook in FData.Cells[ iCellID ].Hooks
    then CallHook := FContext.Lua.ProtectedCall( [ 'cells', iCellID, CellHooks[ Hook ] ], [LuaCoord(coord)] )
    else CallHook := False;
end;

procedure TLevel.CallDestroyHook( aCoord : TCoord2D; aCellID : Word; aDamageType : TDamageType );
begin
  if CellHook_OnDestroy in FData.Cells[ aCellID ].Hooks then
    FContext.Lua.ProtectedCall( [ 'cells', aCellID, CellHooks[ CellHook_OnDestroy ] ], [ LuaCoord( aCoord ), Ord( aDamageType ) ] );
end;

procedure TLevel.HoldCellChange( const aCoord : TCoord2D );
begin
  if FHookDelay > 0 then FPresentation.HoldCell( aCoord, FHookDelay );
end;

function TLevel.CallHook(coord: TCoord2D; What: TThing; Hook: TCellHook) : Variant;
begin
  if Hook in FData.Cells[ GetCell(coord) ].Hooks
    then CallHook := FContext.Lua.ProtectedCall( [ 'cells', Cell[ coord ], CellHooks[ Hook ] ], [LuaCoord(coord),What] )
    else CallHook := False;
end;

function TLevel.HasHook( aHook : Word ) : Boolean;
begin
  if inherited HasHook( aHook ) then Exit( True );
  if aHook in FPerks.Hooks then Exit( True );
  Exit( False );
end;

function TLevel.GetPerkList : TPerkList;
begin
  Exit( FPerks.List );
end;

function TLevel.GetPerkLabel( aID : Integer ) : AnsiString;
begin
  Exit( FPerks.GetLabel( aID ) );
end;

function TLevel.GetPerkDescription( aID : Integer ) : AnsiString;
begin
  Exit( FPerks.GetDescription( aID ) );
end;

procedure TLevel.CallHook( aHook : Byte; const aParams : array of const ) ;
begin
  FPerks.CallHook( aHook, aParams );
end;

function TLevel.DamageTile( aCoord : TCoord2D; aDamage : Integer; aDamageType : TDamageType; aDelay : Integer; aFloor : Boolean = True ) : Boolean;
var iCellID    : Byte;
    iHeavy     : Boolean;
    iFeature   : TItem;
    iNode      : TNode;
    iDamage    : Integer;
    iHookDelay : Integer;
begin
  Result := False;
  if not isProperCoord( aCoord )      then Exit;
  if LightFlag[ aCoord, lfPermanent ] then Exit;
  if LightFlag[ aCoord, lfFresh ]     then Exit;

  iHookDelay := FHookDelay;
  FHookDelay := aDelay;

  iHeavy   := aDamageType in [Damage_Acid, Damage_Fire, Damage_Plasma, Damage_SPlasma];
  iCellID  := Cell[ aCoord ];
  iFeature := Item[ aCoord ];
  if Assigned( iFeature ) and ( not iFeature.isFeature ) then
    iFeature := nil;

  if ( not aFloor ) and ( CF_CORPSE in FData.Cells[ iCellID ].Flags ) then
    iCellID := 0;

  if ( iCellID > 0 ) and ( FData.Cells[ iCellID ].DR > 0 ) and ( FData.Cells[ iCellID ].DR < aDamage ) and ( iHeavy or ( CF_FRAGILE in FData.Cells[ iCellID ].Flags ) ) then
  begin
    iDamage := aDamage - FData.Cells[ iCellID ].DR;
    if CF_CORPSE in FData.Cells[ iCellID ].Flags then
    case aDamageType of
      Damage_Acid    : iDamage := iDamage * 2;
      Damage_SPlasma : iDamage := iDamage * 3;
      Damage_Plasma  : iDamage := Round( iDamage * 1.5 );
    end;

    HitPoints[ aCoord ] := Max( 0, HitPoints[ aCoord ] - iDamage );
    if HitPoints[ aCoord ] = 0 then
    begin

      if CF_CORPSE in FData.Cells[ iCellID ].Flags then
        playSound( 'gib', aCoord, aDelay );

      if FData.Cells[ iCellID ].destroyto = '' then
      begin
        FMap.Style[aCoord.x,aCoord.y] := FlrStyle[aCoord];
        NoteChange;
        Cell[ aCoord ] := Floor[aCoord];
      end
      else
        Cell[ aCoord ] := FContext.Lua.Defines[ FData.Cells[ iCellID ].destroyto ];

      Result := True;
      CallDestroyHook( aCoord, iCellID, aDamageType );
    end;
  end;

  if Assigned( iFeature ) and ( iFeature.HP > 0 ) and ( iFeature.Armor < aDamage ) then
  begin
    iFeature.HP := iFeature.HP - ( aDamage - iFeature.Armor );
    if iFeature.HP <= 0 then
    begin
      Result := True;
      SetItem( aCoord, nil );
      iFeature.Detach;
      iFeature.CallHook( Hook_OnDestroy, [ LuaCoord( aCoord ) ] );
      // The hook may discard the feature together with its contents.
      if not iFeature.Dead then
        for iNode in iFeature do
          DropItem( iNode as TItem, aCoord, False, True );
      iFeature.Discard;
    end;
  end;

  iCellID := Cell[ aCoord ];
  if ( aDamage > 0 ) and ( aDamageType in FData.Cells[ iCellID ].AffectedBy ) and ( HitPoints[ aCoord ] > 0 ) then
  begin
    HitPoints[ aCoord ] := Max( 0, HitPoints[ aCoord ] - aDamage );
    if HitPoints[ aCoord ] = 0 then
    begin
      Result := True;
      CallDestroyHook( aCoord, iCellID, aDamageType );
    end;
  end;

  FHookDelay := iHookDelay;
end;


destructor TLevel.Destroy;
begin
  // Stop effects before entity destruction; no bindings survive level destruction.
  FParticles.Reset;
  Clear;
  FreeAndNil( FParticles );
  FreeAndNil( FMarkers );
  FreeAndNil( FDecals );
  FreeAndNil( FPerks );
  inherited Destroy;
end;

function TLevel.DropItem( aItem : TItem; aCoord : TCoord2D; aNoHazard : Boolean; aDropAnim : Boolean ) : Boolean;
var iParent : TNode;
begin
  DropItem := true;
  if aItem = nil then Exit;
  if aNoHazard
    then aCoord := DropCoord( aCoord, [ EF_NOITEMS,EF_NOBLOCK,EF_NOHARM,EF_NOSTAIRS ], True )
    else aCoord := DropCoord( aCoord, [ EF_NOITEMS,EF_NOBLOCK,EF_NOSTAIRS ], True );

  iParent := aItem.Parent;

  if aDropAnim and isVisible( aCoord ) then aItem.Appear := 1;
  Add( aItem, aCoord );
  aItem.CallHook( Hook_OnDrop, [iParent] );

  if cellFlagSet(aCoord,CF_HAZARD) then
  begin
    DestroyItem( aCoord );
    DropItem := False;
  end;
end;

function TLevel.SpawnBeing( aNID : Byte; aCoord : TCoord2D; aRespawn : Boolean ) : TBeing;
begin
  Result := TBeing.Create( aNID, FContext, FGameRNG );
  try
    CallHook( Hook_OnCreateBeing, [ Result ] );
    if aRespawn then Result.Flags[ BF_RESPAWN ] := True;
    DropBeing( Result, aCoord );
  except
    on EPlacementException do FreeAndNil( Result );
    else
    begin
      Result.Free;
      raise;
    end;
  end;
end;

procedure TLevel.DropBeing( aBeing : TBeing; aCoord : TCoord2D );
var iBlockFlag : Byte;
begin
  if aBeing = nil then Exit;
  if aBeing.Flags[ BF_FLY ]
    then iBlockFlag := EF_NOBLOCKFLY
    else iBlockFlag := EF_NOBLOCK;
  aCoord := DropCoord( aCoord, [ EF_NOTELE,EF_NOBEINGS,iBlockFlag,EF_NOSTAIRS ], False );
  Add( aBeing, aCoord );
  if ( not aBeing.IsPlayer ) and ( not aBeing.Flags[ BF_FRIENDLY ] ) and ( not aBeing.Flags[ BF_ILLUSION ] ) and ( not aBeing.Flags[ BF_NOKILL ] ) then
  begin
    FPlayer.FKills.MaxCount := FPlayer.FKills.MaxCount + 1;
    if not aBeing.Flags[ BF_RESPAWN ] then FPlayer.FKillMax := FPlayer.FKillMax + 1;
  end;
end;

procedure TLevel.Remove ( Node : TNode ) ;
begin
  if FActiveBeing = Node then FActiveBeing := nil;
  if ( FHookDelay > 0 ) and ( Node is TThing ) then
    FPresentation.LingerThing( TThing( Node ), FHookDelay );
  inherited Remove( Node );
end;

procedure TLevel.Add ( aThing : TThing; aWhere : TCoord2D );
begin
  inherited Add( aThing );
  aThing.Position := aWhere;
  if aThing is TBeing then
    TBeing(aThing).LastPos := aWhere;
  Displace( aThing, aWhere );
  if FHookDelay > 0 then
    FPresentation.HideThing( aThing, FHookDelay );
end;

procedure TLevel.DropCorpse(aCoord: TCoord2D; CellID: Byte);
var iFlags : TFlags;
begin
  iFlags := FData.Cells[ Cell[ aCoord ] ].Flags;
  if ( CF_CORPSE in iFlags ) or not ( ( CF_BLOCKMOVE in iFlags ) or ( CF_NOCHANGE in iFlags ) ) then
  begin
    Cell[ aCoord ] := CellID;
    LightFlag[ aCoord, lfFresh ]     := True;
    LightFlag[ aCoord, lfPermanent ] := False;
  end;
end;

procedure TLevel.Explosion( aDelay : Integer; aCoord : TCoord2D; aData : TExplosionData; aItem : TItem; aKnockback : TDirection; aDamageMult : Single = 1.0; const aKilledBy : AnsiString = '' );
type TExplosionTarget = record
       Coord    : TCoord2D;
       Distance : Integer;
       Delay    : Integer;
       Damage   : Integer;
       Being    : TBeing;
       Item     : TItem;
     end;
var iC            : TCoord2D;
    iChain        : TExplosionData;
    iCells        : array of TCoord2D;
    iTargets      : array of TExplosionTarget;
    iTarget       : TExplosionTarget;
    iBeings       : array of Integer;
    iCount        : Integer;
    iBeingCount   : Integer;
    iIndex        : Integer;
    iSwap         : Integer;
    iTemp         : Integer;
    iDamage       : Integer;
    iDistance     : Integer;
    iDir          : TDirection;
    iKnockback    : Byte;
    iBeing        : TBeing;
    iKilledBy     : Boolean;
    iPrevKilledBy : AnsiString;
    iPrevMelee    : Boolean;
    iHookDelay    : Integer;
    iAreaHook     : Boolean;
    iSource       : TItem;

  function ShotContact( aTarget : TCoord2D ) : Boolean;
  var iRay      : TVisionRay;
      iRayCoord : TCoord2D;
  begin
    if aTarget = aCoord then Exit( True );
    iRay.Init( Self, aCoord, aTarget );
    repeat
      iRay.Next;
      iRayCoord := iRay.Current;
      if not isProperCoord( iRayCoord ) then Exit( False );
      if iRayCoord = aTarget then Exit( True );
      if not isShotPassable( iRayCoord ) then Exit( False );
    until iRay.Done;
    Exit( True );
  end;

  // Fills iCells with the cells in range the explosion reaches, or all of
  // them if aAll; returns their count.
  function CollectCells( aAll : Boolean ) : Integer;
  var iCell : TCoord2D;
  begin
    SetLength( iCells, Sqr( 2 * aData.Range + 1 ) );
    Result := 0;
    for iCell in NewArea( aCoord, aData.Range ).Clamped( FArea ) do
      if ( Distance( iCell, aCoord ) <= aData.Range ) and ( aAll or ShotContact( iCell ) ) then
      begin
        iCells[ Result ] := iCell;
        Inc( Result );
      end;
  end;

begin
  if not isProperCoord( aCoord ) then Exit;

  if aData.Damage.IsZero then
  begin
    // Only visual; no gameplay follows.
    iCount := CollectCells( efAlwaysVisible in aData.Flags );
    FPresentation.Explosion( aDelay, aCoord, aData, Slice( iCells, iCount ) );
    Exit;
  end;

  ClearLightMapBits( [lfFresh] );

  if efChain in aData.Flags then
  begin
    iChain           := aData;
    iChain.Range     := Max( aData.Range div 2 - 1, 1 );
    iChain.SoundID   := '';
    iChain.Flags     := [];
    iChain.Damage.Reset;
  end;

  // A feature (e.g. a barrel) is where the blast comes from, not a weapon.
  iSource := aItem;
  if ( iSource <> nil ) and iSource.isFeature then iSource := nil;
  iAreaHook := ( aItem <> nil ) and aItem.HasHook( Hook_OnAreaDamage );

  iKilledBy := ( aKilledBy <> '' ) and ( not FPlayer.Dying );
  if iKilledBy then
  begin
    iPrevKilledBy := FPlayer.KilledBy;
    iPrevMelee    := FPlayer.KilledMelee;
    FPlayer.SetKilledBy( aKilledBy, False );
  end;

  // Resolve contact, damage, and what each cell holds against the state at
  // the start of the blast, so that destroyed walls, knockback, and kills
  // cannot change which cells and things it reaches. Destruction is
  // deferred, so the recorded references stay valid and are checked through
  // Dead.
  iCount := CollectCells( False );
  SetLength( iTargets, iCount );
  SetLength( iBeings, iCount );
  iBeingCount := 0;
  for iIndex := 0 to iCount - 1 do
  begin
    iC        := iCells[ iIndex ];
    iDistance := Distance( iC, aCoord );
    iDamage   := aData.Damage.Roll( FGameRNG );
    if not ( efNoDistanceDrop in aData.Flags ) then
      iDamage := iDamage div Max( 1, ( iDistance + 1 ) div 2 );
    iTarget.Coord    := iC;
    iTarget.Distance := iDistance;
    iTarget.Delay    := aDelay + iDistance * aData.Delay;
    iTarget.Damage   := Math.Floor( iDamage * aDamageMult );
    iTarget.Being    := Being[ iC ];
    iTarget.Item     := Item[ iC ];
    iTargets[ iIndex ] := iTarget;
    if iTarget.Being <> nil then
    begin
      iBeings[ iBeingCount ] := iIndex;
      Inc( iBeingCount );
    end;
  end;

  FPresentation.Explosion( aDelay, aCoord, aData, Slice( iCells, iCount ) );

  // What happens to each target is presented when the blast reaches it.
  iHookDelay := FHookDelay;

  // Farthest first, so that knockback clears the way for the beings behind.
  for iIndex := 1 to iBeingCount - 1 do
  begin
    iSwap := iIndex;
    while ( iSwap > 0 ) and ( iTargets[ iBeings[ iSwap - 1 ] ].Distance < iTargets[ iBeings[ iSwap ] ].Distance ) do
    begin
      iTemp                := iBeings[ iSwap ];
      iBeings[ iSwap ]     := iBeings[ iSwap - 1 ];
      iBeings[ iSwap - 1 ] := iTemp;
      Dec( iSwap );
    end;
  end;

  for iIndex := 0 to iBeingCount - 1 do
  begin
    iTarget := iTargets[ iBeings[ iIndex ] ];
    iBeing  := iTarget.Being;
    FHookDelay := iTarget.Delay;
    if iBeing.Dead then Continue;
    if ( efSelfSafe in aData.Flags ) and ( iBeing = FActiveBeing ) then Continue;
    if efChain in aData.Flags then
      Explosion( iTarget.Delay, iTarget.Coord, iChain, nil, NewDirection( 0 ) );
    iKnockback := aData.Knockback;
    if ( efSelfKnockback in aData.Flags ) and ( iBeing = FActiveBeing ) then iKnockback := 2;
    if iKnockback > 0 then
    begin
      if aCoord = iTarget.Coord
        then iDir := aKnockback
        else iDir.CreateSmooth( aCoord, iTarget.Coord );
      iBeing.Knockback( iDir, iTarget.Damage / iKnockback, iTarget.Delay );
    end;
    if iBeing.Dead then Continue;
    if iBeing.Flags[ BF_SPLASHIMMUNE ] and ( aCoord <> iTarget.Coord ) then Continue;
    iDamage := iTarget.Damage;
    if ( efSelfHalf in aData.Flags ) and ( iBeing = FActiveBeing ) then iDamage := iDamage div 2;
    iBeing.ApplyDamage( iDamage, Target_Torso, aData.DamageType, iSource, iTarget.Delay );
  end;

  for iIndex := 0 to iCount - 1 do
  begin
    iTarget := iTargets[ iIndex ];
    FHookDelay := iTarget.Delay;
    DamageTile( iTarget.Coord, iTarget.Damage, aData.DamageType, iTarget.Delay );
    // Only items lying here before the blast; drops from its kills survive.
    if ( iTarget.Damage > 10 ) and ( iTarget.Item <> nil ) and ( not iTarget.Item.isFeature )
      and ( Item[ iTarget.Coord ] = iTarget.Item ) then
    begin
      if efChain in aData.Flags then
        Explosion( iTarget.Delay, iTarget.Coord, iChain, nil, NewDirection( 0 ) );
      DestroyItem( iTarget.Coord );
    end;
    // An earlier callback may have destroyed the item.
    if iAreaHook and ( not aItem.Dead ) then
      aItem.CallHook( Hook_OnAreaDamage, [ LuaCoord( iTarget.Coord ), iTarget.Damage, iTarget.Distance ] );
  end;

  FHookDelay := iHookDelay;

  if iKilledBy and ( not FPlayer.Dying ) then
    FPlayer.SetKilledBy( iPrevKilledBy, iPrevMelee );
end;

procedure TLevel.Shotgun( aSource, aTarget : TCoord2D; aDamage : TDiceRoll; aDamageMul : Single; aDamageType : TDamageType; aItem : TItem; aDelay : DWord );
type TShotgunTarget = record
       Coord : TCoord2D;
       Being : TBeing;
     end;
var iDiff,iC : TCoord2D;
    iTC      : TCoord2D;
    iDist    : Single;
    iDmg     : Integer;
    iRange   : Integer;
    iSpread  : Integer;
    iHSprite : TSprite;
    iKnock   : Integer;
    iFalloff : Integer;
    iDir     : TDirection;
    iBeing   : TBeing;
    iTargets : array of TShotgunTarget;
    iCount   : Integer;
    iIndex   : Integer;
    iHookDelay : Integer;

    procedure SendShotgunBeam( aSrc : TCoord2D; aTgt : TCoord2D );
    var iSRay  : TVisionRay;
        iCount : Integer;
    begin
      iSRay.Init( Self, aSrc, aTgt, 0.4 );
      iCount := 0;
      repeat
        Inc(iCount);
        iSRay.Next;
        if not isProperCoord( iSRay.Current ) then Exit;
        LightFlag[ iSRay.Current, lfDamage ] := True;
        if not isShotPassable( iSRay.Current ) then Exit;
        if iSRay.Done then Exit;
      until iCount = iRange;
    end;
begin
  iRange   := Max( aItem.Range, 1 );
  iSpread  := Max( aItem.Spread, 1 );
  iFalloff := Max( aItem.Falloff, 0 );
  iKnock   := aItem.Knockback;
  iHSprite := aItem.HitSprite;
  if ( iSpread <= 0 ) then Exit;

  if aSource = aTarget then Exit;
  iDiff := aTarget - aSource;
  iDist := Sqrt( iDiff.x*iDiff.x+iDiff.y*iDiff.y);
  iC.x := Round((iDiff.x*iRange)/iDist);
  iC.y := Round((iDiff.y*iRange)/iDist);
  iC   += aSource;

  for iTC in NewArea( iC, iSpread ) do
    SendShotGunBeam( aSource, iTC );

  // A wide spread can overlap the firing tile.
  LightFlag[ aSource, lfDamage ] := False;

  // Resolve the cells hit and the beings in them before any damage, so that
  // knockback and kills cannot change who is hit. Destruction is deferred,
  // so the recorded references stay valid and are checked through Dead.
  SetLength( iTargets, 16 );
  iCount := 0;
  for iTC in FArea do
    if LightFlag[ iTC, lfDamage ] then
    begin
      if iCount = Length( iTargets ) then
        SetLength( iTargets, 2 * iCount );
      iTargets[ iCount ].Coord := iTC;
      iTargets[ iCount ].Being := Being[ iTC ];
      Inc( iCount );
    end;
  ClearLightMapBits( [lfDamage] );

  iHookDelay := FHookDelay;
  FHookDelay := aDelay;
  for iIndex := 0 to iCount - 1 do
  begin
    iTC  := iTargets[ iIndex ].Coord;
    iDmg := Round( aDamage.Roll( FGameRNG ) * (1.0-0.01*iFalloff*Max(0,Distance( aSource, iTC )-1)) );
    iDmg := Math.Floor( iDmg * aDamageMul );

    if iDmg < 1 then iDmg := 1;

    iBeing := iTargets[ iIndex ].Being;
    if ( iBeing <> nil ) and ( not iBeing.Dead ) then
    begin
      if iDmg > 10 then FPresentation.addMarkAnimation( 199, aDelay, iTC, iHSprite, Red, '*' )
        else if iDmg > 4 then FPresentation.addMarkAnimation( 199, aDelay, iTC, iHSprite, LightRed, '*' )
          else FPresentation.addMarkAnimation( 199, aDelay, iTC, iHSprite, LightGray, '*' );
      if iKnock > 0 then
      begin
        iDir.CreateSmooth( aSource, iTC );
        iBeing.Knockback( iDir, iDmg / iKnock, aDelay );
      end;
      iBeing.ApplyDamage( iDmg, Target_Torso, aDamageType, aItem, aDelay );
    end;

    DamageTile( iTC, iDmg, aDamageType, aDelay, False );
    if not isShotPassable( iTC ) then
      FPresentation.addMarkAnimation( 199, aDelay, iTC, iHSprite, LightGray,'*' );
  end;
  FHookDelay := iHookDelay;
end;


procedure TLevel.Respawn( aChance : byte );
var iCoord  : TCoord2D;
begin
  if LF_NORESPAWN in FFlags then Exit;
  for iCoord in FArea do
    if Being[ iCoord ] = nil then
      if cellFlagSet( iCoord, CF_RAISABLE ) then
        if not isVisible( iCoord ) then
          if isPassable( iCoord ) then
            if FGameRNG.RLongInt( 100 ) < aChance then
              Respawn( iCoord );
end;

function TLevel.Respawn( aCoord : TCoord2D ) : TBeing;
var iBeing  : TBeing;
    iItem   : TItem;
    iCellID : Byte;
begin
  iCellID := GetCell( aCoord );
  if FData.Cells[ iCellID ].raiseto = '' then Exit( nil );
  iBeing := SpawnBeing( FContext.Lua.Defines[ FData.Cells[ iCellID ].raiseto ], aCoord, True );
  if iBeing = nil then Exit( nil );
  Cell[ aCoord ] := FContext.Lua.Defines[ FData.Cells[ iCellID ].destroyto ];
  iBeing.Flags[ BF_NOEXP ] := True;
  for iItem in iBeing.Inv do
    iItem.Flags[ IF_NODROP ] := True;
  if BeingVisible( aCoord, iBeing ) or BeingExplored( aCoord, iBeing ) then
    FPresentation.addKillAnimation( 1000, 0, iBeing, KillAnimRaise );
  Exit( iBeing );
end;

function TLevel.isEyeContact( const a : TLuaEntityNode; b : TCoord2D ) : boolean;
begin
  if a is TPlayer then Exit( Vision.isVisible( b ) );
  Exit( inherited isEyeContact( a.Position, b ) );
end;

function TLevel.isEyeContact( const a, b : TLuaEntityNode ) : boolean;
begin
  if a is TPlayer then Exit( b.isVisible );
  if ( b is TPlayer ) and ( Distance( a.Position, b.Position ) <= TPlayer( b ).Vision ) then
    if not a.isVisible then Exit( False );
  Exit( inherited isEyeContact( a.Position, b.Position ) );
end;

function TLevel.isPassable ( const aCoord : TCoord2D ) : Boolean;
begin
  Exit( isPassableExt( aCoord ) );
end;

function TLevel.isPassableExt ( const aCoord : TCoord2D; aFlag : Byte ) : Boolean;
var iItem : TItem;
begin
  if cellFlagSet( aCoord, aFlag ) then Exit( False );
  iItem := GetItem( aCoord );
  if Assigned( iItem ) and iItem.Flags[ IF_BLOCKMOVE ] then Exit( False );
  Exit( True );
end;

function TLevel.isShotPassable ( const aCoord : TCoord2D ) : Boolean;
var iItem : TItem;
begin
  if not isProperCoord( aCoord ) then Exit( False );
  if cellFlagSet( aCoord, CF_BLOCKSHOT ) then Exit( False );
  iItem := GetItem( aCoord );
  if Assigned( iItem ) and ( iItem.Flags[ IF_BLOCKMOVE ] or iItem.Flags[ IF_BLOCKSHOT ] ) then Exit( False );
  Exit( True );
end;

procedure TLevel.DestroyItem( coord : TCoord2D );
var iItem : TItem;
begin
  iItem := Item[ coord ];
  if iItem = nil then Exit;
  if iItem.Flags[ IF_UNIQUE ] or iItem.Flags[ IF_NODESTROY ] then Exit;
  iItem.Discard;
end;

procedure TLevel.Blood( aCoord : TCoord2D );
var iCell : DWord;
begin
  iCell := GetCell( aCoord );
  if (FData.Cells[ iCell ].bloodto <> '') and (LightFlag[ aCoord, LFBLOOD ] or (FData.Cells[ iCell ].BloodColor = 0))
    then Cell[ aCoord ] := FContext.Lua.Defines[ FData.Cells[ iCell ].bloodto ]
    else
    begin
      LightFlag[ aCoord, LFBLOOD ] := True;
      HoldCellChange( aCoord );
    end;
end;

procedure TLevel.Blood( aPosition : TCoord2D; aFrom : TDirection; aAmount : LongInt; aSpray : Boolean; aDelay : Integer;
  aOverkill : Boolean );
var iCount          : Integer;
    iCoord          : TCoord2D;
    iAmount         : LongInt;
    iDistanceScale  : Single;
    iParticleAmount : LongInt;
    iSpreadScale    : Single;
begin
  if aAmount > 0 then
    for iCount := 1 to Min( aAmount, 20 ) do
    begin
      repeat
        case FPresentation.VisualRNG.RLongInt( 5 ) of
          0..1 : iCoord := aPosition;
          2..3 : iCoord := aPosition + aFrom;
          4    : iCoord := aPosition + NewCoord2D( FPresentation.VisualRNG.RLongInt( 3 ) - 1, FPresentation.VisualRNG.RLongInt( 3 ) - 1 );
        end;
      until isProperCoord( iCoord );
      Blood( iCoord );
    end;
  iAmount := Clamp( aAmount + FPresentation.VisualRNG.RLongInt( aAmount ), 1, 12 );
  if aSpray and isVisible( aPosition ) and ( FPresentation.EngineSprites.BloodEmitter <> 0 ) then
  begin
    iParticleAmount := iAmount * 2;
    iDistanceScale  := 0.66;
    iSpreadScale    := 1.0;
    if aOverkill then
    begin
      iParticleAmount *= 2;
      iDistanceScale := 1.0;
      iSpreadScale   := 2.0;
    end;
    FPresentation.addParticleBurstAnimation( aDelay, FPresentation.EngineSprites.BloodEmitter, aPosition, aFrom,
      iParticleAmount, iDistanceScale, iSpreadScale );
  end
  else
    BloodDecal( aPosition, aFrom, iAmount, 1.0, aDelay );
end;

function TLevel.GetBloodDecalSprite( aCoord, aOrigin : TCoord2D; aFloorSprite : DWord ) : DWord;
var iCell : TCell;
begin
  if not isProperCoord( aCoord ) then Exit( 0 );
  iCell := FData.Cells[ CellBottom[ aCoord ] ];
  if CF_LIQUID    in iCell.Flags then Exit( 0 );
  if CF_BLOCKMOVE in iCell.Flags then
  begin
    if aCoord.y >= aOrigin.y then Exit( 0 );
    if not ( CF_BLOCKLOS in iCell.Flags ) then Exit( 0 ); // void check
    aCoord.y := aCoord.y + 1;
    if not isProperCoord( aCoord ) then Exit( 0 );
    iCell := FData.Cells[ CellBottom[ aCoord ] ];
    if ( CF_BLOCKMOVE in iCell.Flags ) then Exit( 0 );
    Exit( FPresentation.EngineSprites.WallBloodDecals[1 + FPresentation.VisualRNG.RLongInt( 3 )] );
  end;
  if aFloorSprite <> 0 then Exit( aFloorSprite );
  Exit( FPresentation.EngineSprites.BloodDecals[1 + FPresentation.VisualRNG.RLongInt( 3 )] );
end;

procedure TLevel.BloodDecal( aPosition : TCoord2D; aFrom : TDirection; aAmount : LongInt; aRange : Single; aDelay : Integer );
var iFirst    : QWord;
    iCount    : Integer;
    iPosition : TVec2i;
    iOffset   : TVec2f;
    iDirOffset: TVec2f;
    iTCoord   : TCoord2D;
    iOrigin   : TCoord2D;
    iRange    : Single;
    iCanBleed : DWord;
    iSprite   : DWord;

  function RandomNorm : Single;
  var iU1, iU2 : Single;
  begin
    repeat iU1 := FPresentation.VisualRNG.RFloat until iU1 <> 0.0;
    iU2 := FPresentation.VisualRNG.RFloat;
    RandomNorm := Sqrt( -2.0 * Ln( iU1 ) ) * Cos( 2.0 * Pi * iU2 );
  end;

  function RandGuassian( aRadius : Single ) : TVec2f;
  begin
    if aRadius = 0.0 then Exit( Vec2f( 0.0, 0.0 ) );
    repeat
      Result.X := RandomNorm * aRadius * 0.3;
      Result.Y := RandomNorm * aRadius * 0.3;
    until ( Result.X * Result.X + Result.Y * Result.Y ) < aRadius * aRadius;
  end;

begin
  if ( not FPresentation.ShowsDecals ) or ( FPresentation.EngineSprites.BloodDecals[1] = 0 ) then Exit;
  iRange := Clampf( aAmount / 3.0, 0.75, 2.5 ) * aRange;
  iOrigin := aPosition;
  // Direct wall stains approach the exposed face from the cell below.
  if CF_BLOCKMOVE in FData.Cells[ CellBottom[ aPosition ] ].Flags then Inc( iOrigin.Y );
  iCanBleed := GetBloodDecalSprite( aPosition, iOrigin );
  iDirOffset.Init( aFrom.X * 0.5, aFrom.Y * 0.5 );
  iFirst := FDecals.Total;
  for iCount := 1 to aAmount do
  begin
    iOffset := RandGuassian( iRange );
    iPosition.Init(
      Math.Floor( ( aPosition.X + iOffset.X + iDirOffset.X ) * 32.0 ),
      Math.Floor( ( aPosition.Y + iOffset.Y + iDirOffset.Y ) * 32.0 )
    );
    iTCoord := NewCoord2D( ( iPosition.X + 16 ) div 32, ( iPosition.Y + 16 ) div 32 );
    if iTCoord = aPosition then
      iSprite := iCanBleed
    else
      iSprite := GetBloodDecalSprite( iTCoord, iOrigin );
    if iSprite <> 0 then
      FDecals.Add( iPosition, iSprite );
  end;
  FPresentation.HoldDecals( iFirst, FDecals.Total, aDelay );
end;

procedure TLevel.Kill( aBeing : TBeing );
begin
  FMarkers.Wipe( aBeing.UID );
  FParticles.Kill( aBeing.UID );
  aBeing.Discard;
  UpdateKillState;
end;

procedure TLevel.UpdateKillState;
var iEnemiesLeft       : Integer;
    iUniqueEnemiesLeft : Integer;
begin
  if not FRunStatus.Undecided then Exit;

  iEnemiesLeft       := EnemiesLeft();
  if ( iEnemiesLeft < 4 ) and ( not ( LF_NOBEINGREVEAL in FFlags ) ) then
    Include( FFlags, LF_BEINGSVISIBLE );

  if HasHook( Hook_OnKillAll ) then
  begin
    iUniqueEnemiesLeft := 0;
    if iEnemiesLeft > 0       then iUniqueEnemiesLeft := EnemiesLeft( True );
    if iUniqueEnemiesLeft = 0 then CallHook( Hook_OnKillAll,[ Boolean( iEnemiesLeft = 0 ) ] );
  end;

  if iEnemiesLeft = 0 then
  begin
    if (not (LF_RESPAWN in FFlags)) and ( EnemiesLeft() = 0 ) then
    begin
      if not HasHook( Hook_OnKillAll ) then
        FPresentation.Msg('You feel relatively safe now.');
      FEmpty := True;
      if ( not ( LF_NOITEMREVEAL in FFlags ) ) then
        Include( FFlags, LF_ITEMSVISIBLE );
    end;
  end;
end;

function TLevel.ActiveBeing: TBeing;
begin
  Exit( FActiveBeing );
end;

procedure TLevel.CalculateVision( aCoord : TCoord2D; aVisionRange : Byte );
{$IFDEF CORNERMAP}
var iCoord : TCoord2D;
{$ENDIF CORNERMAP}
begin
  ClearLightMapBits( [ lfFresh ] );
  RunVision( aCoord, aVisionRange );
  {$IFDEF CORNERMAP}
  begin
    ClearLightMapBits( [ lfCorner ] );
    for iCoord in FArea do
      if isVisible( iCoord ) then
        if not isEyeContact( iCoord, aCoord ) then
          LightFlag[ iCoord, lfCorner ] := True;
  end;
  {$ENDIF CORNERMAP}
end;

procedure TLevel.Tick;
var iNode : TNode;
begin
  FActiveBeing := nil;
  Inc(FLTime);
  FPerks.OnTick( FPlayer.Statistics.GameTime );
  FPlayer.Statistics.OnTick;

  CallHook( Hook_OnTick,[ FLTime ] );

  if LF_RESPAWN in FFlags  then
  begin
    if FLTime mod 100 = 0 then
      if ((FLTime div 100)+20) > DWord( FGameRNG.RLongInt( 100 ) ) then
        Respawn( Min( (FLTime div 1000) + 10, 100 ) );
  end;

  NukeTick;

  // Passive effects finish this step, also after a death or victory in it.
  if FRunStatus.State = DSPlaying then
  begin
    for iNode in Self do
    begin
      FActiveBeing := nil;
      if iNode is TBeing then
      begin
        FActiveBeing := TBeing(iNode);
        FActiveBeing.Tick( FPlayer.Statistics.GameTime );
      end;
      if FRunStatus.State <> DSPlaying then Break;
    end;
    FActiveBeing := nil;
  end;

  if IsActive then
  begin
    for iNode in Self do
    begin
      FActiveBeing := nil;
      if iNode is TBeing then
        if TBeing(iNode).SCount >= 5000 then
          if not TBeing(iNode).isPlayer then
            begin
              FActiveBeing := TBeing(iNode);
              FActiveBeing.Action;
            end;
      if not IsActive then Break;
    end;
  end;
  FActiveBeing := nil;

  if IsActive then
    FActiveBeing := FPlayer;
end;

procedure TLevel.NukeTick;
var iNuke : DWord;
begin
  // A pending exit or save escapes the nuke; the level change accounts for it.
  if FRunStatus.State <> DSPlaying then Exit;
  if FPlayer.NukeActivated <> 0 then
  begin
    Dec(FPlayer.NukeActivated);
    if (FPlayer.NukeActivated <> 0) then
    begin
      iNuke := FPlayer.NukeActivated;
      if (iNuke <= 100)   then begin if (iNuke mod 10  = 0) then FPresentation.Msg('Warning! Explosion in %d seconds!',[FPlayer.NukeActivated div 10]); end else
      if (iNuke <= 10*60) then begin if (iNuke mod 100 = 0) then FPresentation.Msg('Warning! Explosion in %d seconds!',[FPlayer.NukeActivated div 10]); end else
      if (iNuke mod (10*60) = 0) then FPresentation.Msg('Warning! Explosion in %d minutes!',[FPlayer.NukeActivated div 600]);
    end
    else
    begin
      FPlayer.Statistics.Increase('levels_nuked');
      Include( FFlags, LF_NUKED );

      NukeRun;

      FPlayer.NukeActivated := 0;
      FPlayer.ApplyDamage( 6000, Target_Internal, Damage_Plasma, nil, NukeDuration div 2 );

      CallHook(Hook_OnNuked,[FIndex,FID]);
    end;
  end;
end;

procedure TLevel.NukeRun;
var iCount     : Integer;
    iHookDelay : Integer;
    iExplosion : TExplosionData;
begin
  iExplosion := Default( TExplosionData );
  iExplosion.Range      := 8;
  iExplosion.Delay      := 10;
  iExplosion.Color      := LightRed;
  iExplosion.SoundID    := 'nuke';
  iExplosion.DamageType := Damage_Fire;
  iExplosion.Flags      := [ efAlwaysVisible ];
  for iCount := 1 to 10 do
  begin
    Explosion( iCount*200, RandomCoord( [ EF_NOBLOCK ] ),iExplosion, nil, NewDirection(0) );
    if iCount mod 2 = 0 then
    begin
      FPresentation.Blink( LightRed, 50, (iCount-1) * 200 );
      FPresentation.Blink( White,    50, (iCount-1) * 200 + 50 );
    end;
  end;
  FPresentation.Blink( White, NukeDuration div 2, NukeDuration div 2 );
  // What the blasts did not reach is flattened under the final flash.
  iHookDelay := FHookDelay;
  FHookDelay := NukeDuration div 2;
  FArea.ForAllCells( @NukeCell );
  FHookDelay := iHookDelay;
end;

procedure TLevel.NukeCell(where: TCoord2D);
var CellBeing : TBeing;
    CellItem  : TItem;
    MapEdge   : Boolean;
begin
  if (where.x = MaxX) or (where.y = MaxY) or (where.x = 1) or (where.y = 1) then MapEdge := true else MapEdge := false;
  if cellFlagSet( where, CF_BLOCKMOVE ) and ( ( not MapEdge ) or ( ( MapEdge ) and ( not GetLightFlag( where, LFPERMANENT ) ) ) ) or
    cellFlagSet( where, CF_CORPSE ) or
    cellFlagSet( where, CF_NUKABLE ) then
  if FData.Cells[ GetCell(where) ].destroyto = '' then
  begin
    FMap.Style[where.x,where.y] := FlrStyle[where];
    NoteChange;
    Cell[ where ] := Floor[where];
  end
  else
    Cell[ where ] := FContext.Lua.Defines[ FData.Cells[ GetCell(where) ].destroyto ];
  CellBeing := Being[ where ];
  CellItem  := Item [ where ];

  if ( CellBeing <> nil ) and ( not CellBeing.isPlayer ) then
    CellBeing.Kill( 15, True, nil, nil, FHookDelay, False );
  if ( CellItem <> nil ) and ( not ( CellItem.Flags[ IF_NUKERESIST ] ) ) then
    DestroyItem( where );
end;

function TLevel.blocksVision( const aCoord : TCoord2D ) : Boolean;
var iItem : TItem;
begin
  if not isProperCoord( aCoord )        then Exit( True );
  if cellFlagSet( aCoord, CF_BLOCKLOS ) then Exit( True );
  iItem := GetItem( aCoord );
  if Assigned( iItem ) and iItem.Flags[ IF_BLOCKLOS ] then Exit( True );
  Exit( False );
end;

function TLevel.getCell( const aWhere : TCoord2D ) : byte;
var iOverlay : Word;
begin
  iOverlay := FMap.Overlay[aWhere.x, aWhere.y];
  if iOverlay <> 0 then Exit( iOverlay );
  Result := inherited GetCell( aWhere );
end;

procedure TLevel.putCell( const aWhere : TCoord2D; const aWhat : byte );
var iFlags : TFlags;
begin
  iFlags := FData.Cells[ aWhat ].Flags;
  if CF_OVERLAY in iFlags
  then
     FMap.Overlay[aWhere.x, aWhere.y] := aWhat
  else
  begin
    inherited PutCell( aWhere, aWhat );
    FMap.Overlay[aWhere.x, aWhere.y] := 0;
  end;
  if CF_FLOOR in iFlags then
  begin
    FMap.Floor[aWhere.x, aWhere.y]  := aWhat;
    FMap.FStyle[aWhere.x, aWhere.y] := FMap.Style[aWhere.x, aWhere.y];
  end;
  NoteChange;
  HoldCellChange( aWhere );
end;

function TLevel.PlaceFluid( const aCoord : TCoord2D; aFluid : Byte ) : Boolean;
var iCellID : Byte;
    iItem   : TItem;
begin
  iCellID := GetCell( aCoord );
  if CF_CRITICAL in FData.Cells[ iCellID ].Flags then Exit( False );
  PutCell( aCoord, aFluid );
  HitPoints[ aCoord ] := FData.Cells[ aFluid ].HP;
  FFluidsDirty := True;
  if CF_HAZARD in FData.Cells[ aFluid ].Flags then
  begin
    if not ( CF_LIQUID in FData.Cells[ iCellID ].Flags ) then
      CallDestroyHook( aCoord, iCellID, Damage_None );
    iItem := Item[ aCoord ];
    if Assigned( iItem ) and not ( iItem.Flags[ IF_UNIQUE ] or iItem.Flags[ IF_NODESTROY ] ) then
      iItem.Discard;
  end;
  Exit( True );
end;

function TLevel.getBeing( const coord : TCoord2D ) : TBeing;
begin
  Exit( inherited GetBeing(coord) as TBeing );
end;

function TLevel.getItem( const coord : TCoord2D ) : TItem;
begin
  Exit( inherited GetItem(coord) as TItem );
end;

function TLevel.getCellBottom( Index : TCoord2D ): Byte;
begin
  Exit( inherited GetCell( Index ) );
end;

function TLevel.getCellTop( Index : TCoord2D ): Byte;
begin
  Exit( FMap.Overlay[Index.x, Index.y] );
end;

function TLevel.getRotation( Index : TCoord2D ): Byte;
begin
  Exit( FMap.Rotation[Index.x, Index.y] );
end;

function TLevel.getStyle( Index : TCoord2D ): Byte;
begin
  Exit( FMap.Style[Index.x, Index.y] );
end;

function TLevel.getFStyle( Index : TCoord2D ): Byte;
begin
  Exit( FMap.FStyle[Index.x, Index.y] );
end;

function TLevel.getDeco( Index : TCoord2D ): Byte;
begin
  Exit( FMap.Deco[Index.x, Index.y] );
end;

function TLevel.getFloorCell( Index : TCoord2D ): Byte;
begin
  Exit( FMap.Floor[Index.x, Index.y] );
end;

function TLevel.getSpriteTop( Index : TCoord2D ): TSprite;
var iCell  : TCell;
    iStyle : Byte;
begin
  iCell   := FData.Cells[ getCellTop( Index ) ];
  iStyle  := getStyle( Index );
  if iCell.Sprite[ iStyle ].SpriteID[0] <> 0 then
    Exit( iCell.Sprite[ iStyle ] );
  Exit( iCell.Sprite[ 0 ] );
end;

function TLevel.getSpriteBottom( Index : TCoord2D ): TSprite;
var iCell  : TCell;
    iStyle : Byte;
begin
  iCell   := FData.Cells[ getCellBottom( Index ) ];
  iStyle  := getStyle( Index );
  if iCell.Sprite[ iStyle ].SpriteID[0] <> 0 then
    Exit( iCell.Sprite[ iStyle ] );
  Exit( iCell.Sprite[ 0 ] );
end;

procedure TLevel.UpdateAutoTarget( aAutoTarget : TAutoTarget; aBeing : TBeing; aRange : Integer );
var iCoord    : TCoord2D;
    iBeing    : TBeing;
    iLongMode : Boolean;
    iIsPlayer : Boolean;

  // This is only needed for iLongMode
  function HasShotPath( aTarget : TCoord2D ) : Boolean;
  var iRay   : TAssistedRay;
      iCoord : TCoord2D;
      iCover : TItem;
  begin
    iRay.Init( Self, aBeing.Position, aTarget, Distance( aBeing.Position, aTarget ), aBeing.Vision, aBeing.GetVisionMap );
    repeat
      iRay.Next;
      iCoord := iRay.Current;
      if not isProperCoord( iCoord ) then Exit( False );
      if not isShotPassable( iCoord ) then
      begin
        if ( iCoord = aTarget ) or cellFlagSet( iCoord, CF_BLOCKSHOT ) then Exit( False );
        iCover := GetItem( iCoord );
        if ( iCover <> nil ) and iCover.Flags[ IF_BLOCKSHOT ] then Exit( False );
      end;
      if iCoord = aTarget then Exit( True );
    until iRay.Done;
    Exit( False );
  end;

begin
  iIsPlayer := aBeing.IsPlayer;
  iLongMode := iIsPlayer and (LF_BEINGSVISIBLE in FFlags) and ( not aBeing.Flags[ BF_DARKNESS ] );
  aAutoTarget.Clear( aBeing.Position );
  if iLongMode then aRange += 2;

  if iIsPlayer then
    if ( aBeing.Inv.Slot[ efWeapon ] <> nil ) then
      with aBeing.Inv.Slot[ efWeapon ] do
        if Flags[ IF_EXACTHIT ] and ( Range > 0 ) then
          aRange := Min( aRange, Range );

  for iCoord in NewArea( aBeing.Position, aRange ).Clamped( Area ) do
  begin
    iBeing := Being[ iCoord ];
    if ( iBeing <> nil ) and ( iBeing <> aBeing ) then
    begin
      if iIsPlayer then
      begin
        if iBeing.Flags[ BF_FRIENDLY ] then Continue;
        if not iBeing.isVisible then
        begin
          if iLongMode then
          begin
            if ( Distance( aBeing.Position, iCoord ) > aRange ) or
              ( not HasShotPath( iCoord ) ) then Continue;
          end
          else
            Continue;
        end;
      end;
      aAutoTarget.AddTarget( iCoord );
    end;
  end;
end;

function TLevel.PushItem( aWho : TBeing; aWhat : TItem; aFrom, aTo : TCoord2D ) : Boolean;
var iItemOld : TItem;
begin
  if ( aWho = nil ) or ( aWhat = nil ) or ( aWhat.Position <> aFrom ) then Exit( False );
  FPresentation.addMoveAnimation( aWho.VisualTime( aWho.getMoveCost, AnimationSpeedPush ), 0, aWhat, aFrom, aTo, False );
  iItemOld := Item[ aTo ];
  SetItem( aTo, aWhat );
  SetItem( aFrom, nil );
  aWhat.Position := aTo;
  if Assigned( iItemOld ) then
  begin
    SetItem( aFrom, iItemOld );
    iItemOld.Position := aFrom;
  end;
  aWho.ActionMove( aFrom, AnimationSpeedPush / AnimationSpeedMove );
end;

function TLevel.SwapBeings( aA, aB : TCoord2D ) : Boolean;
var iAB, iBB : TBeing;
    iAS, iBS : LongInt;
begin
  iAB := GetBeing( aA );
  iBB := GetBeing( aB );
  if ( not Assigned( iAB ) ) or ( not Assigned( iBB ) ) then Exit( False );
  iAS := iAB.SCount;
  iBS := iBB.SCount;
  SetBeing( aB, nil );
  iAB.ActionMove( aB );
  iBB.ActionMove( aA );
  iAB.SCount := iAS;
  iBB.SCount := iBS;
  Exit( True );
end;

function TLevel.GetLookDescription ( aWhere : TCoord2D ) : AnsiString;
var iCellID : DWord;
  procedure AddInfo( const what : AnsiString );
  begin
    if Result = '' then Result := what
                   else Result += ' | ' + what;
  end;
begin
  if isVisible( aWhere ) then
  begin
    Result := '';
    if Being[ aWhere ] <> nil then
    with Being[ aWhere ] do
      AddInfo( GetName( false ) + ' (' + WoundStatus + ')' );
    if Item[ aWhere ] <> nil then AddInfo( Item[ aWhere ].GetGroundDesc( False ) );
    if CellHook_getGroundDesc in FData.Cells[ Cell[ aWhere ] ].Hooks then
       AddInfo( CallHook( aWhere, CellHook_getGroundDesc ) )
    else
    begin
      iCellID := GetCell(aWhere);
      if LightFlag[ aWhere, LFBLOOD ] and (FData.Cells[ iCellID ].bldesc <> '')
        then AddInfo( FData.Cells[ GetCell(aWhere) ].bldesc )
        else AddInfo( FData.Cells[ GetCell(aWhere) ].desc );
    end;
  end
  else Result := 'out of vision';
  if GodMode then AddInfo( aWhere.ToString );
end;

function TLevel.GetTargetDescription( aSource : TBeing; aWhere : TCoord2D ) : Ansistring;
var iTarget : TBeing;
    iToHit  : Integer;
  function THColor : Char;
  begin
    if iToHit >= 100 then Exit( 'G' );
    if iToHit >= 75  then Exit( 'g' );
    if iToHit >= 50  then Exit( 'y' );
    if iToHit >= 25  then Exit( 'R' );
    Exit( 'r' );
  end;

begin
  if (aWhere.X * aWhere.Y = 0) or (aWhere = aSource.Position) then Exit('');
  if not isVisible( aWhere ) then Exit( 'out of vision' );
  iTarget := Being[aWhere];
  if iTarget = nil then Exit('');
  Result := iTarget.Name + ' (' + iTarget.WoundStatus + ')';
  iToHit := aSource.calculateToHit( iTarget );
  if iToHit > 0 then Result += ' {'+THColor+IntToStr( iToHit )+'}%';
end;

function lua_level_drop_being( L : Plua_State ) : Integer; cdecl;
var iState   : TLuaGameStack;
    iBeing   : TBeing;
    iLevel   : TLevel;
    iRespawn : Boolean;
begin
  iState.Init( L );
  iLevel := iState.ToObject( 1 ) as TLevel;
  iRespawn := iState.ToBoolean( 4, False );
  if iState.IsTable( 2 ) then
  begin
    iBeing := iState.ToObject( 2 ) as TBeing;
    if iRespawn then iBeing.Flags[ BF_RESPAWN ] := True;
    iLevel.DropBeing( iBeing, iState.ToCoord( 3 ) );
  end
  else
  begin
    if iState.IsNil( 3 ) then Exit( 0 );
    iBeing := iLevel.SpawnBeing( iState.ToStorageID( 2, 'beings' ), iState.ToCoord( 3 ), iRespawn );
  end;
  iState.Push( iBeing );
  Result := 1;
end;

function lua_level_respawn( L : Plua_State ) : Integer; cdecl;
var iState : TLuaGameStack;
    iLevel : TLevel;
begin
  iState.Init( L );
  iLevel := iState.ToObject( 1 ) as TLevel;
  iState.Push( iLevel.Respawn( iState.ToCoord( 2 ) ) );
  Result := 1;
end;

function lua_level_drop_item( L : PLua_State ): Integer; cdecl;
var iState : TLuaGameStack;
    iItem : TItem;
    iLevel : TLevel;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  if iState.IsNil(3) then Exit(0);
  try
    if iState.IsTable(2)
      then iItem := iState.ToObject(2) as TItem
      else iItem := TItem.Create( iState.ToStorageID( 2, 'items' ), iLevel.Context );
    iLevel.DropItem( iItem, iState.ToPosition(3), iState.ToBoolean( 4, False ), iState.ToBoolean( 5, False ) );
    iState.Push( iItem );
  except
    on EPlacementException do
    begin
      iItem.Discard;
      iState.PushNil();
    end;
  end;
  Result := 1;
end;

function lua_level_play_sound(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iLevel : TLevel;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  if iState.IsString(3)
    then iLevel.playSound( iState.ToString(2), iState.ToString(3), iState.ToPosition(4) )
    else iLevel.playSound( iState.ToString(2), iState.ToPosition(3), iState.ToInteger(4,0) );
  Result := 0;
end;

function lua_level_nuke(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iLevel : TLevel;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  iLevel.NukeRun;
  Result := 0;
end;


function lua_level_explosion(L: Plua_State): Integer; cdecl;
var iState            : TLuaGameStack;
    iLevel            : TLevel;
    iData             : TExplosionData;
    iTable            : TLuaTable;
    iSource           : TItem;
    iKilledBy         : AnsiString;
    iDelay            : Integer;
    iTableIndex       : Integer;
    iSourceIndex      : Integer;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  if iState.IsNil(2) then Exit(0);

  if iState.IsTable(3) then
  begin
    iDelay       := 0;
    iTableIndex  := 3;
    iSourceIndex := 4;
  end
  else if iState.IsTable(4) then
  begin
    iDelay       := iState.ToInteger(3);
    iTableIndex  := 4;
    iSourceIndex := 5;
  end
  else
  begin
    iState.Error('Malformed level:explosion!');
    Exit(0);
  end;

  iTable := iState.ToTable( iTableIndex );
  iData  := Default( TExplosionData );
  ReadExplosion( iLevel.Context.Lua, iTable, iData );
  iKilledBy := iTable.GetString( 'killed_by', '' );
  iTable.Free;

  iSource := iState.ToObjectOrNil(iSourceIndex) as TItem;
  iLevel.Explosion( iLevel.HookDelay + iDelay, iState.ToPosition(2), iData, iSource, NewDirection(0), 1.0, iKilledBy );
  Result := 0;
end;

// flood_tile( level, coord, fluid ) -> placed
// Places fluid at coord with TLevel.PlaceFluid.
function lua_level_flood_tile( L : Plua_State ) : Integer; cdecl;
var iState : TLuaMapStack;
    iLevel : TLevel;
begin
  iState.Init( L );
  iLevel := iState.Map as TLevel;
  iState.Push( iLevel.PlaceFluid( iState.ToPosition( 2 ), iState.ToCell( 3 ) ) );
  Exit( 1 );
end;

// transform_fluid( level, from_cells, fluid [, area ] ) -> count
// As transform, but each cell of area in from_cells is placed with
// TLevel.PlaceFluid; returns how many were placed.
function lua_level_transform_fluid( L : Plua_State ) : Integer; cdecl;
var iState  : TLuaMapStack;
    iLevel  : TLevel;
    iFrom   : TFlags;
    iFluid  : Byte;
    iArea   : TArea;
    iCoord  : TCoord2D;
    iResult : Integer;
begin
  iState.Init( L );
  iLevel  := iState.Map as TLevel;
  iFrom   := iState.ToCellSet( 2 );
  iFluid  := iState.ToCell( 3 );
  iArea   := iState.ToOptionalArea( 4 );
  iLevel.Area.Clamp( iArea );
  iResult := 0;
  for iCoord in iArea do
    if ( iLevel.GetCell( iCoord ) in iFrom ) and iLevel.PlaceFluid( iCoord, iFluid ) then
      Inc( iResult );
  iState.Push( iResult );
  Exit( 1 );
end;

// Shared state of one flood_step or flood_front_step call: the fluid and the
// cells flooded in this step.
type TFloodStep = object
  Level   : TLevel;
  Fluid   : Byte;
  Count   : Integer;
  procedure Init( aLevel : TLevel; aFluid : Byte );
  function Flooded( const aCoord : TCoord2D ) : Boolean;
  function Flood( const aCoord : TCoord2D ) : Boolean;
private
  FWidth   : Integer;
  FFlooded : array of Boolean;
  function Index( const aCoord : TCoord2D ) : Integer;
end;

const FloodStepX : array[0..3] of Integer = ( -1, 1,  0, 0 );
      FloodStepY : array[0..3] of Integer = (  0, 0, -1, 1 );

procedure TFloodStep.Init( aLevel : TLevel; aFluid : Byte );
begin
  Level   := aLevel;
  Fluid   := aFluid;
  Count   := 0;
  FWidth  := Level.Area.B.X - Level.Area.A.X + 1;
  Initialize( FFlooded );
  SetLength( FFlooded, FWidth * ( Level.Area.B.Y - Level.Area.A.Y + 1 ) );
end;

function TFloodStep.Index( const aCoord : TCoord2D ) : Integer;
begin
  Exit( ( aCoord.Y - Level.Area.A.Y ) * FWidth + ( aCoord.X - Level.Area.A.X ) );
end;

function TFloodStep.Flooded( const aCoord : TCoord2D ) : Boolean;
begin
  Exit( FFlooded[ Index( aCoord ) ] );
end;

// Floods aCoord with TLevel.PlaceFluid; returns False for a CF_CRITICAL
// cell, which is left unchanged.
function TFloodStep.Flood( const aCoord : TCoord2D ) : Boolean;
begin
  if not Level.PlaceFluid( aCoord, Fluid ) then Exit( False );
  FFlooded[ Index( aCoord ) ] := True;
  Inc( Count );
  Exit( True );
end;

// flood_step( level, fluid, blocked_cells [, area ] ) -> count
// One step of fluid spread. Each cell of area that is fluid when the row
// order scan reaches it, and was not flooded in this step, floods its
// orthogonal neighbours inside the map ( left, right, up, down ) that are
// neither fluid nor in blocked_cells. Each is flooded with TLevel.PlaceFluid,
// as level:flood_tile does; a CF_CRITICAL one stays as it is. area defaults
// to the map. Returns the number of flooded cells.
function lua_level_flood_step( L : Plua_State ) : Integer; cdecl;
var iState   : TLuaMapStack;
    iFlood   : TFloodStep;
    iBlocked : TFlags;
    iArea    : TArea;
    iCoord   : TCoord2D;
    iTarget  : TCoord2D;
    iCellID  : Byte;
    iStep    : Integer;
begin
  iState.Init( L );
  iFlood.Init( iState.Map as TLevel, iState.ToCell( 2 ) );
  iBlocked := iState.ToCellSet( 3 );
  iArea    := iState.ToOptionalArea( 4 );
  iFlood.Level.Area.Clamp( iArea );

  for iCoord in iArea do
    if ( iFlood.Level.GetCell( iCoord ) = iFlood.Fluid ) and not iFlood.Flooded( iCoord ) then
      for iStep := 0 to 3 do
      begin
        iTarget := NewCoord2D( iCoord.X + FloodStepX[ iStep ], iCoord.Y + FloodStepY[ iStep ] );
        if not iFlood.Level.isProperCoord( iTarget ) then Continue;
        iCellID := iFlood.Level.GetCell( iTarget );
        if ( iCellID <> iFlood.Fluid ) and not ( iCellID in iBlocked ) then
          iFlood.Flood( iTarget );
      end;

  iState.Push( iFlood.Count );
  Exit( 1 );
end;

// flood_front_step( level, fluid, blocked_cells, area [, dominant ] ) -> count
// One step of a flood that spreads from the fluid cells of area marked with
// LFFLOOD, which keep the mark once flooded. They are taken in row order, as
// the scan reaches them; cells flooded in this step are not taken. Each looks
// at its orthogonal neighbours ( left, right, up, down ):
// - a neighbour outside area, flooded in this step, or in blocked_cells is
//   left alone;
// - a CF_LIQUID neighbour marked LFFLOOD is left alone if it is fluid or
//   belongs to another flood that wins, and flooded if its nid is lower than
//   fluid's or the flood is dominant;
// - any other neighbour ( including unmarked liquid, even fluid itself ) is
//   flooded, as in flood_step, and marked LFFLOOD; a CF_CRITICAL one stays as
//   it is.
// Returns the number of flooded cells.
function lua_level_flood_front_step( L : Plua_State ) : Integer; cdecl;
var iState    : TLuaMapStack;
    iFlood    : TFloodStep;
    iBlocked  : TFlags;
    iArea     : TArea;
    iCoord    : TCoord2D;
    iDominant : Boolean;
    iStep     : Integer;

  // Floods aCoord if it can take the fluid.
  procedure Spread( const aCoord : TCoord2D );
  var iCellID : Byte;
      iLiquid : Boolean;
  begin
    if not iArea.Contains( aCoord ) then Exit;
    if iFlood.Flooded( aCoord ) then Exit;
    iCellID := iFlood.Level.GetCell( aCoord );
    if iCellID in iBlocked then Exit;
    iLiquid := CF_LIQUID in iFlood.Level.FData.Cells[ iCellID ].Flags;
    if iLiquid and iFlood.Level.LightFlag[ aCoord, LFFLOOD ] then
    begin
      if iCellID = iFlood.Fluid then Exit;
      if ( not iDominant ) and ( iFlood.Fluid <= iCellID ) then Exit;
    end;
    if iFlood.Flood( aCoord ) then
      iFlood.Level.LightFlag[ aCoord, LFFLOOD ] := True;
  end;

begin
  iState.Init( L );
  iFlood.Init( iState.Map as TLevel, iState.ToCell( 2 ) );
  iBlocked  := iState.ToCellSet( 3 );
  iArea     := iState.ToArea( 4 );
  iDominant := iState.ToBoolean( 5, False );
  iFlood.Level.Area.Clamp( iArea );

  for iCoord in iArea do
    if ( iFlood.Level.GetCell( iCoord ) = iFlood.Fluid ) and not iFlood.Flooded( iCoord )
       and iFlood.Level.LightFlag[ iCoord, LFFLOOD ] then
      for iStep := 0 to 3 do
        Spread( NewCoord2D( iCoord.X + FloodStepX[ iStep ], iCoord.Y + FloodStepY[ iStep ] ) );

  iState.Push( iFlood.Count );
  Exit( 1 );
end;

function lua_level_animate_cell(L: Plua_State): Integer; cdecl;
var State   : TLuaGameStack;
    iCoord  : TCoord2D;
    iLevel  : TLevel;
    iValue  : Integer;
    iSprite : TSprite;
begin
  State.Init(L);
  iLevel := State.ToObject(1) as TLevel;
  if State.IsNil(2) then Exit(0);
  iCoord := State.ToCoord(2);
  iValue := State.ToInteger(3);
  if iLevel.isVisible( iCoord ) then
  begin
    iSprite := iLevel.GetSpriteTop( iCoord );
    iLevel.Presentation.addCellAnimation( iSprite.Frametime * Abs( iValue ), iLevel.HookDelay, iCoord, iSprite, iValue );
  end;
  Result := 0;
end;

function lua_level_animate_item(L: Plua_State): Integer; cdecl;
var State   : TLuaGameStack;
    iItem   : TItem;
    iLevel  : TLevel;
    iValue  : Integer;
begin
  State.Init(L);
  iLevel := State.ToObject(1) as TLevel;
  if State.IsNil(2) then Exit(0);
  iItem  := State.ToObject(2) as TItem;
  iValue := State.ToInteger(3);
  if iLevel.isVisible( iItem.Position ) then
    iLevel.Presentation.addItemAnimation( iItem.Sprite.Frametime * Abs( iValue ), iLevel.HookDelay, iItem, iValue );
  Result := 0;
end;

function lua_level_set_generator_style( L : PLua_State ) : Integer; cdecl;
var iState   : TLuaGameStack;
    iCoord  : TCoord2D;
    iLevel  : TLevel;
    iFloor  : Integer;
    iFStyle : Integer;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  if iState.IsNil(2) then Exit(0);
  iLevel.FStyle := iState.ToInteger(2);
  iFloor  := iLevel.Context.Lua.Defines[iLevel.Context.Lua.Get(['generator','styles',iLevel.FStyle,'floor'])];
  iFStyle := iLevel.Context.Lua.Get(['generator','styles',iLevel.FStyle,'style'], 0);
  for iCoord in iLevel.FArea do
  begin
    iLevel.FMap.Style[iCoord.X,iCoord.Y]  := iFStyle;
    iLevel.FMap.Floor[iCoord.X,iCoord.Y]  := iFloor;
    iLevel.FMap.FStyle[iCoord.X,iCoord.Y] := iFStyle;
  end;
  iLevel.NoteChange;
  Result := 0;
end;

function lua_level_set_raw_style(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iCoord  : TCoord2D;
    iArea   : TArea;
    iLevel  : TLevel;
    iValue  : Byte;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  if iState.IsNil(2) then Exit(0);
  iValue := iState.ToInteger(3);
  if iState.IsArea(2) then
  begin
    iArea := iState.ToArea(2);
    for iCoord in iArea do
      iLevel.FMap.Style[iCoord.X,iCoord.Y] := iValue;
  end
  else
  begin
    iCoord := iState.ToCoord(2);
    iLevel.FMap.Style[iCoord.X,iCoord.Y] := iValue;
  end;
  iLevel.NoteChange;
  Result := 0;
end;

function lua_level_get_raw_style(L: Plua_State): Integer; cdecl;
var State   : TLuaGameStack;
    iCoord  : TCoord2D;
    iLevel  : TLevel;
begin
  State.Init(L);
  iLevel := State.ToObject(1) as TLevel;
  if State.IsNil(2) then Exit(0);
  iCoord := State.ToCoord(2);
  State.Push( iLevel.FMap.Style[iCoord.X,iCoord.Y] );
  Result := 1;
end;

function lua_level_fix_rotation(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iLevel : TLevel;
    iCoord : TCoord2D;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  if iState.IsNil(2) then Exit(0);
  iCoord := iState.ToCoord(2);
  iLevel.CalculateRotation( iCoord );
end;

function lua_level_copy_lflags(L: Plua_State): Integer; cdecl;
var iState   : TLuaGameStack;
    iLevel   : TLevel;
    iCF, iCT : TCoord2D;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  if iState.IsNil(2) then Exit(0);
  if iState.IsNil(3) then Exit(0);
  iCF := iState.ToCoord(2);
  iCT := iState.ToCoord(3);
  iLevel.SetLightValue( iCT, iLevel.GetLightValue( iCF ) );
end;

function lua_level_set_raw_deco(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iCoord : TCoord2D;
    iArea  : TArea;
    iLevel : TLevel;
    iValue : Byte;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  if iState.IsNil(2) then Exit(0);
  iValue := iState.ToInteger(3);
  if iState.IsArea(2) then
  begin
    iArea := iState.ToArea(2);
    for iCoord in iArea do
      iLevel.FMap.Deco[iCoord.X,iCoord.Y] := iValue;
  end
  else
  begin
    iCoord := iState.ToCoord(2);
    iLevel.FMap.Deco[iCoord.X,iCoord.Y] := iValue;
  end;
  iLevel.NoteChange;
  Result := 0;
end;

function lua_level_get_raw_deco(L: Plua_State): Integer; cdecl;
var State   : TLuaGameStack;
    iCoord  : TCoord2D;
    iLevel  : TLevel;
begin
  State.Init(L);
  iLevel := State.ToObject(1) as TLevel;
  if State.IsNil(2) then Exit(0);
  iCoord := State.ToCoord(2);
  State.Push( iLevel.FMap.Deco[iCoord.X,iCoord.Y] );
  Result := 1;
end;

function lua_level_add_blood( L : PLua_State ) : Integer; cdecl;
var iState  : TLuaGameStack;
    iLevel  : TLevel;
    iCoord  : TCoord2D;
    iAmount : Integer;
    iRange  : Single;
begin
  iState.Init( L );
  iLevel := iState.ToObject( 1 ) as TLevel;
  iCoord := iState.ToCoord( 2 );
  iAmount := iState.ToInteger( 3 );
  iRange := iState.ToFloat( 4, 1.0 );
  if not iLevel.isProperCoord( iCoord ) then Exit( 0 );
  iLevel.LightFlag[ iCoord, LFBLOOD ] := True;
  iLevel.BloodDecal( iCoord, NewDirection( 0 ), iAmount, iRange, iLevel.HookDelay );
  Result := 0;
end;

function lua_level_damage_tile(L: Plua_State): Integer; cdecl;
var State : TLuaGameStack;
    Level : TLevel;
begin
  State.Init(L);
  Level := State.ToObject(1) as TLevel;
  Level.DamageTile( State.ToCoord(2), State.ToInteger(3), TDamageType( State.ToInteger(4,Byte(Damage_Bullet)) ), Level.HookDelay );
  Exit( 0 );
end;

function lua_level_push_item(L: Plua_State): Integer; cdecl;
var State : TLuaGameStack;
    Level : TLevel;
begin
  State.Init(L);
  Level := State.ToObject(1) as TLevel;
  Level.PushItem( State.ToObject(2) as TBeing, State.ToObject(3) as TItem, State.ToCoord(4), State.ToCoord(5) );
  Exit( 0 );
end;

function lua_level_get_enemies_left(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iLevel : TLevel;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  iState.Push( LongInt( iLevel.EnemiesLeft( iState.ToBoolean(2, False) ) ) );
  Exit( 1 );
end;

function lua_level_is_passable_ext(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iLevel : TLevel;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  iState.Push( iLevel.isPassableExt( iState.ToCoord(2), iState.ToInteger(3, CF_BLOCKMOVE) ) );
  Exit( 1 );
end;

function lua_level_add_perk(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iLevel : TLevel;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  if iLevel = nil then Exit( 0 );
  iLevel.FPerks.Add( iState.ToStorageID( 2, 'perks' ), iState.ToInteger(3,-1) );
  Result := 0;
end;

function lua_level_get_perk_time(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iLevel : TLevel;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  iState.Push( iLevel.FPerks.getTime( iState.ToStorageID( 2, 'perks' ) ) );
  Result := 1;
end;

function lua_level_remove_perk(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iLevel : TLevel;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  iLevel.FPerks.Remove( iState.ToStorageID( 2, 'perks' ), iState.ToBoolean( 3, False ) );
  Result := 0;
end;

function lua_level_is_perk(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iLevel : TLevel;
begin
  iState.Init(L);
  iLevel := iState.ToObject(1) as TLevel;
  iState.Push( iLevel.FPerks.IsActive( iState.ToStorageID( 2, 'perks' ) ) );
  Result := 1;
end;

const lua_level_lib : array[0..28] of luaL_Reg = (
      ( name : 'drop_item';  func : @lua_level_drop_item),
      ( name : 'drop_being'; func : @lua_level_drop_being),
      ( name : 'respawn';    func : @lua_level_respawn),
      ( name : 'play_sound'; func : @lua_level_play_sound),
      ( name : 'nuke';       func : @lua_level_nuke),
      ( name : 'explosion';  func : @lua_level_explosion),
      ( name : 'flood_tile';   func : @lua_level_flood_tile),
      ( name : 'transform_fluid'; func : @lua_level_transform_fluid),
      ( name : 'flood_step';   func : @lua_level_flood_step),
      ( name : 'flood_front_step'; func : @lua_level_flood_front_step),
      ( name : 'animate_cell'; func : @lua_level_animate_cell),
      ( name : 'animate_item'; func : @lua_level_animate_item),
      ( name : 'set_generator_style';func : @lua_level_set_generator_style),
      ( name : 'set_raw_style';      func : @lua_level_set_raw_style),
      ( name : 'get_raw_style';      func : @lua_level_get_raw_style),
      ( name : 'set_raw_deco';      func : @lua_level_set_raw_deco),
      ( name : 'get_raw_deco';      func : @lua_level_get_raw_deco),
      ( name : 'fix_rotation';      func : @lua_level_fix_rotation),
      ( name : 'copy_lflags';        func : @lua_level_copy_lflags),
      ( name : 'add_blood';          func : @lua_level_add_blood),
      ( name : 'damage_tile';func : @lua_level_damage_tile),
      ( name : 'push_item';  func : @lua_level_push_item),
      ( name : 'get_enemies_left'; func : @lua_level_get_enemies_left),
      ( name : 'is_passable_ext'; func : @lua_level_is_passable_ext),
      ( name : 'add_perk';      func : @lua_level_add_perk),
      ( name : 'get_perk_time'; func : @lua_level_get_perk_time),
      ( name : 'remove_perk';   func : @lua_level_remove_perk),
      ( name : 'is_perk';       func : @lua_level_is_perk),
      ( name : nil;          func : nil; )
);


class procedure TLevel.RegisterLuaAPI( aLua : TLua );
begin
  TLuaMapNode.RegisterLuaAPI( aLua, 'level' );
  aLua.Register( 'level', lua_level_lib );
end;

function TLevel.CellToID ( const aCell : Byte ) : AnsiString;
begin
  Result:= FContext.Lua.Get(['cells',aCell,'id']);
end;


end.
