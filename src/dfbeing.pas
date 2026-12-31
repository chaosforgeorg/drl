{$INCLUDE drl.inc}
{
----------------------------------------------------
DFBEING.PAS -- Creature control and data in DRL
Copyright (c) 2002-2025 by Kornel Kisielewicz
----------------------------------------------------
}
unit dfbeing;
interface
uses classes, sysutils,
     vluagamestack, vluatable, vnode, vpath, vmath, vutil, vrltools, vvision, vlua, vrandom,
     drlperk, dfdata, dfthing, dfitem, drlinventory, drlcommand;

type TMoveResult = ( MoveOk, MoveBlock, MoveDoor, MoveBeing );

type TBeingTimes = record
  Reload : Byte;
  Fire   : Byte;
  Move   : Byte;
  Use    : Byte;
  Wear   : Byte;
end;

type

{ TBeing }

TBeing = class(TThing,IPathQuery)
    constructor Create( aNID : Byte; aContext : TNodeContext; aGameRNG : TRNG ); overload;
    constructor Create( const aNID : AnsiString; aContext : TNodeContext; aGameRNG : TRNG ); overload;
    constructor CreateFromStream( aStream : TStream; aContext : TNodeContext; aPerkDefinitions : TPerkDefinitions ); override;
    procedure WriteToStream( Stream: TStream ); override;
    procedure Initialize;
    function GetName( known : boolean ) : string;
    procedure Tick( aTime : LongInt ); override;
    procedure Action; virtual;
    procedure HandlePostMove; virtual;
    procedure HandlePostDisplace;
    function HandleCommand( aCommand : TCommand ) : Boolean; virtual;
    function  TryMove( aWhere : TCoord2D ) : TMoveResult;
    function  MoveTowards( aWhere : TCoord2D; aVisualMultiplier : Single = 1.0 ) : TMoveResult;
    procedure Reload( aAmmoItem : TItem; aSingle : Boolean; aWeapon : TItem = nil ); 
    function Resurrect( aRange : Integer ) : TBeing;
    procedure Kill( aBloodAmount : DWord; aOverkill : Boolean; aKiller : TBeing; aWeapon : TItem; aDelay : Integer; aAnnounce : Boolean ); virtual;
    function Attack( aWhere : TCoord2D; aMoveOnKill : Boolean; aWeapon : TItem = nil ) : Boolean; overload;
    function Attack( aTarget : TBeing; aSecond : Boolean = False; aWeapon : TItem = nil ) : Boolean; overload;
    function meleeWeaponSlot : TEqSlot;
    function getTotalResistance( const aResistance : AnsiString; aTarget : TBodyTarget ) : Integer;
    procedure ApplyDamage( aDamage : LongInt; aTarget : TBodyTarget; aDamageType : TDamageType; aSource : TItem; aDelay : Integer ); virtual;
    function calculateToHit( aBeing : TBeing ) : Integer;
    function isEyeContact( aBeing : TBeing ) : Boolean;
    function SendMissile( aTarget : TCoord2D; aItem : TItem; aAltFire : Boolean; aSequence : DWord; aShotCount : Integer ) : Boolean;
    function  isActive : boolean;
    function  WoundStatus : string;
    function  IsPlayer : Boolean;
    function GetVisionMap : TVision; virtual;
    function GetBonus( aHook : Byte; const aParams : array of Const ) : Integer; override;
    function GetBonusMul( aHook : Byte; const aParams : array of Const ) : Single; override;
    procedure BloodFloor;
    // aDelay is the presentation delay of the push on the current action's
    // timeline; the move and what it causes are shown from then.
    procedure Knockback( aDir : TDirection; aStrength : Single; aDelay : Integer );
    destructor Destroy; override;
    function rollMeleeDamage( aWeapon : TItem = nil; aTarget : TBeing = nil ) : Integer;
    function getMoveCost : LongInt;
    function getFireCost( aAltFire : Boolean; aIsMelee : Boolean; aWeaponOverride : TItem = nil ) : LongInt;
    function getReloadCost( aItem : TItem ) : LongInt;
    function getUseCost( aItem : TItem ) : LongInt;
    function getWearCost( aItem : TItem ) : LongInt;
    function getDodgeMod : LongInt;
    function getKnockMod : LongInt;
    function getToHit( aItem : TItem; aAltFire : Boolean; aIsMelee : Boolean ) : Integer;
    function isAutoHit( aItem : TItem; aIsMelee : Boolean ) : Boolean;
    function getToDam( aItem : TItem; aAltFire : Boolean; aIsMelee : Boolean ) : Integer;
    function canDualWield : boolean;
    function canDualWieldMelee : boolean;
    function canPackReload : Boolean;
    function getStrayChance( aDefender : TBeing; aWeapon : TItem ) : Byte;
    function Preposition( Creature : AnsiString ) : string;
    // True once Kill has started, the being was discarded or its HP is depleted.
    function Dying : Boolean;
    procedure Remove( Node : TNode ); override;
    function GetVisualOverlay : TThing;

    // Actions
    // All actions return True/False depending on success.
    // On success they do eat up action cost!
    function ActionSwapWeapon : boolean;
    function ActionQuickWeapon( const aWeaponID : Ansistring ) : Boolean;
    function ActionDrop( aItem : TItem; aUnload : Boolean ) : boolean;
    function ActionWear( aItem : TItem ) : boolean;
    function ActionSwap( aItem : TItem; aSlot : TEqSlot ) : boolean;
    function ActionTakeOff( aSlot : TEqSlot ) : boolean;
    function ActionReload : Boolean;
    function ActionDualReload : Boolean;
    function ActionAltReload : Boolean;
    function ActionFire( aTarget : TCoord2D; aWeapon : TItem; aAltFire : Boolean = False; aDelay : Integer = 0; aForceSingle : Boolean = False ) : Boolean;
    function ActionPickup( aApplyCost : Boolean = True ) : Boolean;
    function ActionUse( aItem : TItem; aTarget : TCoord2D ) : Boolean;
    function ActionUnLoad( aItem : TItem; aDisassembleID : AnsiString = '' ) : Boolean;
    function ActionMove( aTarget : TCoord2D; aVisualMultiplier : Single = 1.0; aMoveCost : Integer = -1 ) : Boolean;
    function ActionWait : Boolean;
    function ActionSwapPosition( aTarget : TCoord2D ) : Boolean;
    function ActionActive : boolean;
    function ActionAction( aTarget : TCoord2D ) : Boolean;

    // Always returns False.
    //
    // aText (Formatted with aParams is emoted if Being is player.
    function Fail( const aText : AnsiString; const aParams : array of Const ) : Boolean;

    // Always returns True.
    //
    // aText (Formatted with aParams is emoted if Being is player.
    function Success( const aText : AnsiString; const aParams : array of Const; aCost : DWord = 0 ) : Boolean;

    // Always returns True.
    //
    // aPlayerText (Formatted with aParams is emoted if Being is player, aBeingText (same format) otherwise.
    function Success( const aPlayerText, aBeingText : AnsiString; const aParams : array of Const; aCost : DWord = 0 ) : Boolean;

    procedure Emote( const aPlayerText, aBeingText : AnsiString; const aParams : array of Const );

    function MoveCost( const Start, Stop : TCoord2D ) : Single;
    function CostEstimate( const Start, Stop : TCoord2D ) : Single;
    function passableCoord( const aCoord : TCoord2D ) : boolean;
    function VisualTime( aActionCost : Word = 1000; aBaseTime : Word = 100 ) : Word;

    class procedure RegisterLuaAPI( aLua : TLua );

  protected
    procedure LuaLoad( aTable : TLuaTable; aGameRNG : TRNG ); reintroduce;
    // private
    procedure PlayEquipSound( aItem : TItem );
    procedure PlayMeleeSound( aWeapon : TItem );
    procedure AnnounceDeath;
    function FireRanged( aTarget : TCoord2D; aGun : TItem; aAlt : Boolean = False; aDelay : Integer = 0 ) : Boolean;
    function getAmmoItem( Weapon : TItem ) : TItem;
    procedure HandleShotgunFire( aTarget : TCoord2D; aShotGun : TItem; aAltFire : Boolean; aShots : DWord );
    procedure HandleSpreadShots( aTarget : TCoord2D; aGun : TItem; aAltFire : Boolean );
    procedure HandleShots( aTarget : TCoord2D; aGun : TItem; aShots : DWord; aAltFire : Boolean; aDelay : Integer );
  protected
    FHPNom         : Word;
    FHPMax         : Word;
    FHPDecayMax    : Word;

    FTimes         : TBeingTimes;
    FLastCommand   : TCommand;

    FVisionRadius  : Byte;
    FSpeedCount    : LongInt;
    FAccuracy      : Integer;
    FStrength      : Integer;
    FSpriteMod     : Integer;
    FTargetSize    : Integer;
    FSpeed         : Byte;
    FExpValue      : Word;

    FMeleeAttack   : Boolean;
    FSilentAction  : Boolean;
    FTargetPos     : TCoord2D;
    FInv           : TInventory;
    FMovePos       : TCoord2D;
    FLastPos       : TCoord2D;
    FBloodBoots    : Byte;
    FPath          : TPathFinder;
    FPathHazards   : TFlags;
    FPathClear     : TFlags;
    FKnockBacked   : Boolean;
    FDying         : Boolean;

    FOverlayFrom   : QWord;
    FOverlayUntil  : QWord;
  public
    property Inv       : TInventory  read FInv       write FInv;
    property TargetPos : TCoord2D    read FTargetPos;
    property LastPos   : TCoord2D    read FLastPos   write FLastPos;
    property LastMove  : TCoord2D    read FMovePos   write FMovePos;

    property KnockBacked  : Boolean read FKnockBacked  write FKnockBacked;
    property SilentAction : Boolean read FSilentAction write FSilentAction;
    property MeleeAttack  : Boolean read FMeleeAttack;
    // Death accepted after the veto hooks; Dying also covers discard and
    // depleted HP while the hooks decide.
    property Killed       : Boolean read FDying;

    // Whether the pain sprite shows at presentation time aTime.
    function InPain( aTime : QWord ) : Boolean;
  published

    property can_dual_wield       : Boolean read canDualWield;
    property can_dual_wield_melee : Boolean read canDualWieldMelee;
    property last_command : Byte       read FLastCommand.Command;
    property HPMax        : Word       read FHPMax        write FHPMax;
    property HPNom        : Word       read FHPNom        write FHPNom;

    property Vision       : Byte       read FVisionRadius write FVisionRadius;
    property SCount       : LongInt    read FSpeedCount   write FSpeedCount;

    property Accuracy     : Integer    read FAccuracy      write FAccuracy;
    property Strength     : Integer    read FStrength      write FStrength;
    property SpriteMod    : Integer    read FSpriteMod     write FSpriteMod;
    property TargetSize   : Integer    read FTargetSize    write FTargetSize;

    property Speed        : Byte       read FSpeed         write FSpeed;
    property ExpValue     : Word       read FExpValue      write FExpValue;

    property HPDecayMax   : Word       read FHPDecayMax    write FHPDecayMax;

    property ReloadTime   : Byte       read FTimes.Reload  write FTimes.Reload;
    property FireTime     : Byte       read FTimes.Fire    write FTimes.Fire;
    property MoveTime     : Byte       read FTimes.Move    write FTimes.Move;
    property UseTime      : Byte       read FTimes.Use     write FTimes.Use;
    property WearTime     : Byte       read FTimes.Wear    write FTimes.Wear;
  end;


implementation

uses math,
     vlualibrary, vluaentitynode, vdebug, vluatools, vcolor, vvector,
     dfplayer, dflevel, dfmap, drlhooks, drllua, drlgamedata, drlpresentation;


function TBeing.getStrayChance( aDefender : TBeing; aWeapon : TItem ) : Byte;
var iMiss   : Integer;
    iPlayer : TPlayer;
begin
  if IsPlayer        then Exit(0);
  if aDefender = nil then Exit(0);
  if aWeapon   = nil then Exit(0);

  iMiss := aWeapon.MissBase +
          aWeapon.MissDist *
          Distance( FPosition, aDefender.FPosition );

  if aDefender.IsPlayer then
  begin
    iPlayer := TPlayer( aDefender );
    if iPlayer.Flags[ BF_MASTERDODGE ] and ( not iPlayer.MasterDodge ) then
    begin
      iPlayer.MasterDodge := True;
      Exit(100);
    end;
  end;

  iMiss += aDefender.getDodgeMod;
  Exit( Clamp( iMiss, 0, 95 ) );
end;

constructor TBeing.Create( aNID : Byte; aContext : TNodeContext; aGameRNG : TRNG );
var iTable : TLuaTable;
begin
  inherited Create( aContext.Lua.Get( ['beings', aNID, 'id'] ), aContext );
  FEntityID := ENTITY_BEING;
  iTable := FContext.Lua.GetTable( ['beings', aNID] );
  LuaLoad( iTable, aGameRNG );
  FreeAndNil( iTable );
end;

constructor TBeing.Create( const aNID : AnsiString; aContext : TNodeContext; aGameRNG : TRNG );
var iTable : TLuaTable;
begin
  inherited Create( aNID, aContext );
  FEntityID := ENTITY_BEING;
  iTable := FContext.Lua.GetTable(['beings', aNID]);
  LuaLoad( iTable, aGameRNG );
  FreeAndNil( iTable );
end;

constructor TBeing.CreateFromStream( aStream : TStream; aContext : TNodeContext; aPerkDefinitions : TPerkDefinitions );
var iSlot   : TEqSlot;
    iAmount : Byte;
    i       : Byte;
begin
  inherited CreateFromStream( aStream, aContext, aPerkDefinitions );

  Initialize;

  FHPMax      := aStream.ReadWord();
  FHPNom      := aStream.ReadWord();
  FHPDecayMax := aStream.ReadWord();

  aStream.Read( FTimes,       SizeOf( FTimes ) );
  // Only the command kind is kept; the rest refers to objects of this session.
  FLastCommand := TCommand.Create( aStream.ReadByte() );
  aStream.Read( FAccuracy,    SizeOf( FAccuracy ) );
  aStream.Read( FStrength,    SizeOf( FStrength ) );
  aStream.Read( FSpriteMod,   SizeOf( FSpriteMod ) );
  aStream.Read( FTargetSize,  SizeOf( FTargetSize ) );

  FVisionRadius := aStream.ReadByte();
  FSpeedCount   := aStream.ReadWord();
  FSpeed        := aStream.ReadByte();
  FExpValue     := aStream.ReadWord();

  iAmount := aStream.ReadByte;
  for i := 1 to iAmount do
    Add( TItem.CreateFromStream( aStream, FContext, aPerkDefinitions ) );
  for iSlot in TEqSlot do
    if aStream.ReadByte <> 0 then
      FInv.RawSetSlot( iSlot, TItem.CreateFromStream( aStream, FContext, aPerkDefinitions ) );
end;

procedure TBeing.WriteToStream ( Stream : TStream ) ;
var Item : TItem;
    Slot : TEqSlot;
begin
  inherited WriteToStream ( Stream ) ;

  Stream.WriteWord( FHPMax );
  Stream.WriteWord( FHPNom );
  Stream.WriteWord( FHPDecayMax );

  Stream.Write( FTimes,       SizeOf( FTimes ) );
  Stream.WriteByte( FLastCommand.Command );
  Stream.Write( FAccuracy,    SizeOf( FAccuracy ) );
  Stream.Write( FStrength,    SizeOf( FStrength ) );
  Stream.Write( FSpriteMod,   SizeOf( FSpriteMod ) );
  Stream.Write( FTargetSize,  SizeOf( FTargetSize ) );

  Stream.WriteByte( FVisionRadius );
  Stream.WriteWord( FSpeedCount );
  Stream.WriteByte( FSpeed );
  Stream.WriteWord( FExpValue );

  Stream.WriteByte( FInv.Size );
  for Item in FInv do
    if not FInv.Equipped( Item ) then
      Item.WriteToStream( Stream );
  for slot in TEqSlot do
    if FInv.Slot[ slot ] = nil
      then Stream.WriteByte(0)
      else
      begin
        Stream.WriteByte(1);
        FInv.Slot[ slot ].WriteToStream(Stream);
      end;
end;

procedure TBeing.Initialize;
begin
  FInv := TInventory.Create( Self );
  FPath := nil;

  FTargetPos.Create(1,1);
  FLastPos.Create(1,1);
  FMovePos.Create(1,1);
  FLastCommand.Command := 0;

  FBloodBoots   := 0;
  FSpriteMod    := 0;
  FTargetSize   := 0;

  FSilentAction := False;
  FKnockBacked  := False;
  FMeleeAttack  := False;
  FDying        := False;

  FOverlayFrom  := 0;
  FOverlayUntil := 0;
end;

function TBeing.InPain( aTime : QWord ) : Boolean;
begin
  Exit( ( aTime >= FOverlayFrom ) and ( aTime < FOverlayUntil ) );
end;

procedure TBeing.LuaLoad( aTable : TLuaTable; aGameRNG : TRNG );
begin
  inherited LuaLoad( aTable );
  Initialize;

  FTimes.Move       := aTable.getInteger('movetime',100);
  FTimes.Fire       := aTable.getInteger('firetime',100);
  FTimes.Reload     := aTable.getInteger('reloadtime',100);
  FTimes.Use        := aTable.getInteger('usetime',100);
  FTimes.Wear       := aTable.getInteger('weartime',100);
  FExpValue         := aTable.getInteger('xp');

  FSpeed      := aTable.getInteger('speed');
  FAccuracy   := aTable.getInteger('accuracy');
  FStrength   := aTable.getInteger('strength');
  FTargetSize := aTable.getInteger('targetsize',0);

  FVisionRadius := TGameData.FromState( FContext.Lua.Raw ).Rules.VisionBase + aTable.getInteger('vision');

  FHPMax := FHP;
  FHPNom := FHP;
  FSpeedCount := 900 + aGameRNG.RLongInt( 90 );

  FHPDecayMax   := 100;

  if not isPlayer then CallHook( Hook_OnCreate, [] );
end;

function TBeing.getAmmoItem ( Weapon : TItem ) : TItem;
var iGroundAmmo : TItem;
    iLevel      : TLevel;
begin
  if Weapon = nil then Exit( nil );
  iGroundAmmo := nil;
  if isPlayer then
  begin
    iLevel := TLevel(Parent);
    iGroundAmmo := iLevel.Item[ Position ];
    if iGroundAmmo <> nil then
    begin
      if ( iGroundAmmo.IType <> ITEMTYPE_AMMO ) or ( iGroundAmmo.NID <> Weapon.AmmoID )
        then iGroundAmmo := nil
        else if iLevel.Player.EnemiesInVision < 1 then
          Exit( iGroundAmmo );
    end;
  end;
  if ( Weapon = FInv.Slot[ efWeapon ] ) and canPackReload then Exit( FInv.Slot[ efWeapon2 ] );
  if iGroundAmmo <> nil then Exit( iGroundAmmo );
  Exit( FInv.SeekStack( Weapon.AmmoID ) );
end;

procedure TBeing.HandleShotgunFire( aTarget : TCoord2D; aShotGun : TItem; aAltFire : Boolean; aShots : DWord );
var iDual      : Boolean;
    iCount     : DWord;
    iDamageMul : Single;
    iDamage    : TDiceRoll;
    iDamageType: TDamageType;
    iBeing     : TBeing;
    iDelay     : DWord;
begin
  Assert( aShotGun <> nil );
  Assert( aShotGun.Flags[ IF_SHOTGUN ] );
  iBeing   := TLevel(Parent).Being[ aTarget ];

  iDual := aShotGun.Flags[ IF_DUALSHOTGUN ];
  if iDual then aShotgun.PlaySound( 'fire', FPosition );

  iDamage.Init( aShotGun.Damage_Dice, aShotGun.Damage_Sides, aShotGun.Damage_Add + getToDam( aShotgun, aAltFire, False ) );
  if BF_MAXDAMAGE in FFlags then iDamage.Init( 0, 0, iDamage.Max );
  iDamageMul := GetBonusMul( Hook_getDamageMul, [ aShotgun, False, aAltFire, iBeing ] )
              * aShotgun.GetBonusMul( Hook_getDamageMul, [ False, aAltFire, iBeing ] );

  if isPlayer then
    TLevel( Parent ).Presentation.addScreenShakeAnimation( 200+aShots*100, 0, Clampf( iDamage.max / 10, 2.0, 10.0 ), NewDirection( FPosition, aTarget ) );
  for iCount := 1 to aShots do
  begin
    // Separate blasts are presented 150ms apart.
    iDelay := 0;
    if (not iDual) and (aShotGun.Shots > 1) then iDelay := ( iCount - 1 ) * 150;
    if not iDual then aShotGun.PlaySound( 'fire', FPosition, iDelay );
    iDamageType := aShotGun.DamageType;
    if (BF_ARMYDEAD in FFlags) and (iDamageType = DAMAGE_SHARPNEL) then iDamageType := Damage_IgnoreArmor;
    TLevel(Parent).ShotGun( FPosition, aTarget, iDamage, iDamageMul, iDamageType, aShotgun, iDelay );
    if Dead then Exit;
  end;
end;

procedure TBeing.HandleSpreadShots( aTarget : TCoord2D; aGun : TItem; aAltFire : Boolean );
var iLevel : TLevel;
begin
  iLevel := TLevel(Parent);
  Assert( aGun <> nil );
  if iLevel.Being[ aTarget ] <> nil then aTarget := iLevel.Being[ aTarget ].FLastPos;
  if not SendMissile( iLevel.Area.Clamped(NewCoord2D(aTarget.x+Sgn(aTarget.y-FPosition.y),aTarget.y-Sgn(aTarget.x-FPosition.x))),aGun,aAltFire,0,0 ) then Exit;
  if not SendMissile( iLevel.Area.Clamped(NewCoord2D(aTarget.x-Sgn(aTarget.y-FPosition.y),aTarget.y+Sgn(aTarget.x-FPosition.x))),aGun,aAltFire,0,0 ) then Exit;
  SendMissile( aTarget, aGun,aAltFire,0,0 );
end;

procedure TBeing.HandleShots( aTarget : TCoord2D; aGun : TItem; aShots : DWord; aAltFire : Boolean; aDelay : Integer );
var iLevel        : TLevel;
    iGameRNG      : TRNG;
    iScatter      : DWord;
    iCount        : DWord;
    iSeqBase      : DWord;
    iMissileRange : SmallInt;
    iRay          : TAssistedRay;
    iSteps        : SmallInt;
begin
  iLevel   := TLevel(Parent);
  iGameRNG := iLevel.GameRNG;
  Assert( aGun <> nil );
  iSeqBase := 0;
  if not isPlayer then iSeqBase := 100;
  iSeqBase += aDelay;
  iMissileRange := Max( 30, aGun.Range );

  if aGun.Flags[ IF_SCATTER ] then
  begin
    iSteps := 0;
    iRay.Init(iLevel, FPosition, aTarget, iMissileRange, Vision, GetVisionMap);
    repeat
      iRay.Next;
      if not iLevel.isProperCoord(iRay.Current) then begin aTarget:=iRay.Previous; break;end; {**** Stop at edge of map.}
      Inc(iSteps);
      if iSteps >= iMissileRange then begin aTarget := iRay.Current; break; end; {**** Stop if further than maxrange.}
      if aGun.Flags[ IF_EXACTHIT ] and (iRay.Current = aTarget) then break; {**** Stop at target square for exact missiles.}
      if iRay.Done then
        if iRay.Current = aTarget
          then iRay.Init(iLevel, iRay.Current, iRay.Current + (aTarget - FPosition), iMissileRange, Vision, GetVisionMap) {**** Extend target out in same direction for non-exact missiles.}
          else begin aTarget := iRay.Current; break; end;
    until false;
    iScatter := Max(1,(iSteps div 4)); {**** SCATTER TIME!}
  end;
  for iCount := 1 to aShots do
  begin
    if aGun.Flags[ IF_SCATTER ] then
       begin
            if not SendMissile( iLevel.Area.Clamped(aTarget.RandomShifted( iGameRNG, iScatter )), aGun, aAltFire, iSeqBase+(iCount-1)*aGun.MisDelay*3, iCount-1 ) then Exit;
       end
    else
       begin
            if not SendMissile( aTarget, aGun, aAltFire, iSeqBase+(iCount-1)*aGun.MisDelay*3, iCount-1 ) then Exit;
       end;
    if not iLevel.IsActive then Exit;
  end;
end;

function TBeing.VisualTime( aActionCost : Word = 1000; aBaseTime : Word = 100 ) : Word;
begin
  Result := Ceil( ( 100.0 / FSpeed ) * ( aActionCost / 1000.0 ) * Single( aBaseTime ) );
end;

function TBeing.IsPlayer : Boolean;
begin
  Exit( inheritsFrom( TPlayer ) );
end;

function TBeing.GetVisionMap : TVision;
begin
  Exit( nil );
end;

function TBeing.GetBonus( aHook : Byte; const aParams : array of Const ) : Integer;
begin
  GetBonus := inherited GetBonus( aHook, aParams );
  if FInv <> nil then
    GetBonus += FInv.GetBonus( aHook, aParams );
end;

function TBeing.GetBonusMul( aHook : Byte; const aParams : array of Const ) : Single;
begin
  GetBonusMul := inherited GetBonusMul( aHook, aParams );
  if FInv <> nil then
    GetBonusMul *= FInv.GetBonusMul( aHook, aParams );
end;

function TBeing.isActive: boolean;
begin
  Exit( TLevel(Parent).ActiveBeing = Self );
end;

function TBeing.Preposition( Creature : AnsiString ) : string;
begin
  Case Creature[1] of
    'a','e','i','o','u' : Exit('an ');
  end;
  Exit('a ');
end;

function TBeing.Dying : Boolean;
begin
  Exit( FDying or Dead or ( FHP <= 0 ) );
end;

procedure TBeing.Remove( Node : TNode );
begin
  if FInv <> nil then
    if Node is TItem then
      FInv.ClearSlot( Node as TItem );
  inherited Remove( Node );
end;

function TBeing.GetVisualOverlay : TThing;
var iArmor : TItem;
begin
  iArmor := FInv.Slot[ efTorso ];
  if ( iArmor <> nil ) and iArmor.Flags[ IF_OVERLAY ] then Exit( iArmor );
  Exit( nil );
end;

function TBeing.ActionQuickWeapon( const aWeaponID : Ansistring ) : Boolean;
var iWeapon  : TItem;
    iItem    : TItem;
    iAmmo    : Byte;
begin
  if (not FContext.Lua.Defines.Exists(aWeaponID)) or (FContext.Lua.Defines[aWeaponID] = 0)then Exit( False );

  if Inv.Slot[ efWeapon ] <> nil then
  begin
    if Inv.Slot[ efWeapon ].ID = aWeaponID then Exit( Fail( 'You already have %s in your hands.', [ Inv.Slot[ efWeapon ].GetName(true) ] ) );
    if not Inv.Slot[ efWeapon ].CallHookCheck( Hook_OnUnequipCheck, [ Self, False ] ) then Exit( False );
  end;

  if Inv.Slot[ efWeapon2 ] <> nil then
    if Inv.Slot[ efWeapon2 ].ID = aWeaponID then
      Exit( ActionSwapWeapon );

  iAmmo   := 0;
  iWeapon := nil;
  for iItem in Inv do
    if iItem.isEqWeapon then
      if iItem.ID = aWeaponID then
      if iItem.Ammo >= iAmmo then
      begin
        iWeapon := iItem;
        iAmmo   := iItem.Ammo;
      end;

  if iWeapon = nil then Exit( Fail( 'You don''t have a %s!', [ Ansistring(FContext.Lua.Get([ 'items', aWeaponID, 'name' ])) ] ) );

  Inv.Wear( iWeapon );

  PlayEquipSound( iWeapon );

  if not ( BF_QUICKSWAP in FFlags )
     then Exit( Success( 'You prepare the %s!',[ iWeapon.Name ], getWearCost(iWeapon) ) )
     else Exit( Success( 'You prepare the %s instantly!',[ iWeapon.Name ] ) );
end;

procedure TBeing.PlayEquipSound( aItem : TItem );
begin
  aItem.PlaySound( TLevel( Parent ).Presentation.EquipSound, FPosition );
end;

// A melee weapon without a fire sound of its own falls back to this being's
// melee sound, not to the generic (ranged) fire sound.
procedure TBeing.PlayMeleeSound( aWeapon : TItem );
var iPresentation : IDRLPresentation;
    iSound        : Word;
begin
  iPresentation := TLevel( Parent ).Presentation;
  iSound        := 0;
  if aWeapon <> nil then
    iSound := iPresentation.ResolveSoundID( [ aWeapon.ID+'.fire', aWeapon.SoundID+'.fire' ] );
  if iSound <> 0
    then iPresentation.PlaySound( iSound, FPosition )
    else PlaySound( 'melee' );
end;

// The prototype's death_desc (or death_oov_desc when unseen) formats the name
// with %s; an empty description stays silent.
procedure TBeing.AnnounceDeath;
var iDesc : AnsiString;
begin
  if isVisible
    then iDesc := GetLuaProtoValue( 'death_desc' )
    else iDesc := GetLuaProtoValue( 'death_oov_desc' );
  if iDesc <> '' then
    TLevel( Parent ).Presentation.Msg( Capitalized( Format( iDesc, [ GetName( True ) ] ) ) );
end;

function TBeing.ActionSwapWeapon : boolean;
begin
  if ( Inv.Slot[ efWeapon ] <> nil ) and ( not Inv.Slot[ efWeapon ].CallHookCheck( Hook_OnUnequipCheck, [ Self, True ] ) ) then Exit( False );
  if ( Inv.Slot[ efWeapon2 ] <> nil ) and ( Inv.Slot[ efWeapon2 ].isAmmoPack )   then Exit( False );

  Inv.EqSwap( efWeapon, efWeapon2 );

  if Inv.Slot[ efWeapon ] <> nil then
    PlayEquipSound( Inv.Slot[ efWeapon ] );

  if ( BF_QUICKSWAP in FFlags ) or ( canDualWield )
    then Exit( Success( 'You swap your weapons instantly!',[] ) )
    else Exit( Success( 'You swap your weapons.',[], Round(getWearCost( Inv.Slot[ efWeapon ] ) *0.5) ) );
end;

function TBeing.ActionDrop ( aItem : TItem; aUnload : Boolean ) : boolean;
var iUnique : Boolean;
    iAmmo   : Integer;
    iAmmoID : Integer;
  procedure HandleAmmo;
  var iItem : TItem;
  begin
    if ( iAmmo = 0 ) or ( iAmmoID <= 0 ) then Exit;
    iAmmo := Inv.AddStack(iAmmoID,iAmmo);
    if ( iAmmo > 0 ) then
    try
       iItem := TItem.Create( iAmmoID, FContext );
       iItem.Amount := iAmmo;
       TLevel(Parent).DropItem( iItem, FPosition, False, True )
    except
    on e : EPlacementException do iItem.Free
    end;
  end;
begin
  if aItem = nil then Exit( false );
  if not FInv.Contains( aItem ) then Exit( False );
  iUnique := aItem.Flags[ IF_UNIQUE ] or aItem.Flags[ IF_NODESTROY ];
  iAmmo   := 0;
  iAmmoID := 0;
  if aUnload and aItem.isRanged and aItem.isUnloadable and (not aItem.Flags[ IF_NOUNLOAD ] ) then
  begin
    iAmmo      := aItem.Ammo;
    iAmmoID    := aItem.AmmoID;
    aItem.Ammo := 0;
  end;
try
  if TLevel(Parent).DropItem( aItem, FPosition, False, True ) then
  begin
    FInv.ClearSlot( aItem );
    HandleAmmo;
    Exit( Success( 'You dropped %s.',[aItem.GetName(false)],ActionCostDrop ) )
  end
  else
    begin
      FInv.ClearSlot( aItem );
      HandleAmmo;
      if iUnique then
        Exit( Success( 'You dropped %s.',[aItem.GetName(false)],ActionCostDrop ) )
	  else
        Exit( Success( 'The dropped item melts!',[],ActionCostDrop ) );
    end;
except
  on e : EPlacementException do
  begin
    Fail( 'No room on the floor.', [] );
  end;
end;
  Exit( False );
end;

function TBeing.ActionWear( aItem : TItem ) : boolean;
var iWeapon : Boolean;
begin
  if aItem = nil then Exit( false );
  if not FInv.Contains( aItem ) then Exit( False );
  iWeapon := aItem.isEqWeapon;

  PlayEquipSound( aItem );

  if FInv.DoWear( aItem ) then
  begin
    if not ( iWeapon and Flags[BF_QUICKSWAP] ) then
    begin
      Dec( FSpeedCount, getWearCost( aItem ) );
      Exit( True );
    end;
  end;
  Exit( False );
end;

function TBeing.ActionSwap( aItem : TItem; aSlot : TEqSlot ) : boolean;
var iWeapon : Boolean;
begin
  if aItem = nil then Exit( false );
  if not FInv.Contains( aItem ) then Exit( False );
  iWeapon := aItem.isEqWeapon;

  PlayEquipSound( aItem );

  if FInv.DoWear( aItem, aSlot ) then
  begin
    if not ( iWeapon and Flags[BF_QUICKSWAP] ) then
    begin
      Dec( FSpeedCount, getWearCost( aItem ) );
      Exit( True );
    end;
  end;
  Exit( False );
end;

function TBeing.ActionTakeOff( aSlot : TEqSlot ) : boolean;
var iWeapon : Boolean;
    iItem   : TItem;
begin
  iItem := FInv.Slot[aSlot];
  if (iItem = nil) or ( not iItem.CallHookCheck( Hook_OnUnequipCheck, [ Self, True ] ) ) then
    Exit( False );
  iWeapon := iItem.isEqWeapon;
  FInv.setSlot( aSlot, nil );
  if not ( iWeapon and Flags[BF_QUICKSWAP] ) then
  begin
    Dec( FSpeedCount, getWearCost( iItem ) );
    Exit( True );
  end;
  Exit( False );
end;

function TBeing.ActionReload : Boolean;
var iSCount   : LongInt;
    iWeapon   : TItem;
    iItem     : TItem;
    iIsPack   : Boolean;
    iIsGround : Boolean;
    iAmmoName : AnsiString;
begin
  iSCount := SCount;
  iWeapon := Inv.Slot[ efWeapon ];
  if ( iWeapon = nil ) or ( not iWeapon.isRanged ) then Exit( Fail( 'You have no weapon to reload.',[] ) );
  if not iWeapon.CallHookCheck( Hook_OnPreReload, [ Self ] ) then Exit( iSCount > SCount );
  if ( iWeapon.Flags[ IF_NORELOAD ]) then Exit( Fail( 'The weapon cannot be manually reloaded!', [] ) );
  if ( iWeapon.Flags[ IF_NOAMMO ])   then Exit( Fail( 'The weapon doesn''t need to be reloaded!', [] ) );
  if ( iWeapon.Ammo = iWeapon.AmmoMax ) then Exit( Fail( 'Your %s is already loaded.', [ iWeapon.Name ] ) );

  if iWeapon.Flags[ IF_AUTOAMMO ] then
  begin
    Reload( nil, False );
    Exit( True );
  end;

  iItem := getAmmoItem( iWeapon );

  if iItem = nil then Exit( Fail( 'You have no more ammo for the %s!',[iWeapon.Name] ) );

  iAmmoName := iItem.Name;

  iIsPack     := iItem.isAmmoPack;
  iIsGround := ( iItem.Parent = Self.Parent );

  if not iWeapon.CallHookCheck( Hook_OnReload, [ Self, iItem, iIsPack ] ) then Exit( iSCount > SCount );

  if iSCount = SCount then
  begin
    Reload( iItem, iWeapon.Flags[ IF_SINGLERELOAD ] );
    Emote( 'You '+IIf(iIsPack,'quickly ')+'reload the %s%s.', 'reloads his %s%s.', [iWeapon.Name,Iif(iIsGround,' from the ground')] );
  end;

  if iIsPack and iItem.Dead and IsPlayer then
    TLevel( Parent ).Presentation.Msg( 'Your %s is depleted.', [iAmmoName] );
  
  Exit( True );
end;

function TBeing.ActionDualReload : Boolean;
var SAStore : Boolean;
    iReload : Boolean;
begin
  if not canDualWield then
    Exit( Fail( 'Dualreload not possible.', [] ) );
  SAStore := FSilentAction;
  FSilentAction := True;
  iReload := ActionReload;
  FInv.EqSwap( efWeapon, efWeapon2 );
  if ActionReload then iReload := True;
  FInv.EqSwap( efWeapon, efWeapon2 );
  FSilentAction := SAStore;
  if iReload then
    Exit( Success( 'You dualreload your guns!', 'dualreloads his guns.', [] ) )
  else
    if (FInv.Slot[ efWeapon ].Ammo = FInv.Slot[ efWeapon ].AmmoMax)
    and (FInv.Slot[ efWeapon2 ].Ammo = FInv.Slot[ efWeapon2 ].AmmoMax) then
      Exit( Fail( 'Guns already loaded.', [] ) )
    else
      Exit( Fail( 'Can''t reload. No more ammo?', [] ) )
end;

function TBeing.ActionAltReload : Boolean;
var iWeapon : TItem;
begin
  iWeapon := Inv.Slot[ efWeapon ];
  if ( iWeapon = nil ) or ( not iWeapon.isRanged ) then Exit( Fail( 'You have no weapon to reload.',[] ) );
  if iWeapon.HasHook( Hook_OnAltReload ) then
  begin
    Result := iWeapon.CallHookCheck( Hook_OnAltReload, [Self] );
    if iWeapon.Flags[ IF_DESTROY ] then
    begin
      FInv.setSlot( efWeapon, nil );
      iWeapon.Discard;
    end;
    Exit;
  end;
  // Implicit dual reload for dual-wieldable weapons with no alt-reload
  if canDualWield then
    Exit( ActionDualReload );
  Exit( Fail('This weapon has no special reload mode.', [] ) );
end;

function TBeing.ActionFire ( aTarget : TCoord2D; aWeapon : TItem; aAltFire : Boolean; aDelay : Integer = 0; aForceSingle : Boolean = False ) : Boolean;
var iLevel      : TLevel;
    iLimitRange : Boolean;
    iRange      : Byte;
    iDist       : Byte;
    iAltFire    : Boolean;
    iTarget     : TBeing;
begin
  if (aWeapon = nil) then Exit( False );
  iAltFire    := aAltFire and aWeapon.HasHook( Hook_OnAltFire );

  if iAltFire then 
  begin
    if (not aWeapon.isWeapon) then Exit( False );
    if aWeapon.isMelee then FMeleeAttack := True;
    if not aWeapon.CallHookCheck( Hook_OnAltFire, [Self, LuaCoord( aTarget ) ] ) 
      then Exit( False );

    if aWeapon.isMelee then Exit( True );
  end;  
  
  if (not aWeapon.isRanged) then Exit( False );

  if ( not aWeapon.Flags[ IF_NOAMMO ] ) and ( not aWeapon.isUsable ) then
  begin
    if aWeapon.Ammo = 0 then Exit( False );
    if aWeapon.Ammo < aWeapon.getShotCost( iAltFire ) then Exit( False );
  end;
  
  iRange := aWeapon.Range;
  if iRange = 0 then iRange := self.Vision;
  iLimitRange := (not aWeapon.Flags[ IF_SHOTGUN ]) and aWeapon.Flags[ IF_EXACTHIT ];

  if iLimitRange then
  begin
    iDist := Distance( FPosition, aTarget );
    if iDist > iRange then
    begin
      if iRange = 1 then // Rocket jump hack!
        aTarget := FPosition + NewDirectionSmooth( FPosition, aTarget )
      else
        Exit( False );
    end;
  end;

  FTargetPos := aTarget;
  if not aWeapon.CallHookCheck( Hook_OnFire, [Self, False, aAltFire] ) then Exit( False );
  if not CallHookCheck( Hook_OnFire, [aWeapon, False, aAltFire] ) then Exit( False );

  if aWeapon <> Inv.Slot[ efWeapon ]
    then Dec( FSpeedCount, getFireCost( iAltFire, False, aWeapon ) )
    else Dec( FSpeedCount, getFireCost( iAltFire, False ) );

  iLevel := TLevel(Parent);
  iTarget := iLevel.Being[ aTarget ];

  if ( not FireRanged( aTarget, aWeapon, iAltFire, aDelay )) or iLevel.Player.Dying then Exit( True );
  if ( not aForceSingle ) and canDualWield and ( Inv.Slot[ efWeapon2 ].Flags[ IF_NOAMMO ] or ( Inv.Slot[ efWeapon2 ].Ammo > 0 ) ) then
  begin
    if ( iTarget <> nil ) and ( not iTarget.Dead ) then
      aTarget := iTarget.Position;
    if Inv.Slot[ efWeapon2 ].CallHookCheck( Hook_OnFire, [Self, False, aAltFire] ) then
      if ( not FireRanged( aTarget, Inv.Slot[ efWeapon2 ], iAltFire, aDelay + 100 )) or iLevel.Player.Dying then Exit( True );
  end;

  Exit( True );
end;

function TBeing.ActionPickup( aApplyCost : Boolean = True ) : Boolean;
var iAmount  : byte;
    iItem   : TItem;
    iName   : AnsiString;
    iCount  : Byte;
begin
  iItem := TLevel(Parent).Item[ FPosition ];

  if iItem = nil            then Exit( Fail( 'But there is nothing here!', [] ) );
  if not iItem.isPickupable then Exit( Fail( 'But there is nothing here to pick up!', [] ) );

  if iItem.isPower or iItem.isRelic then
  begin
    if CallHookCheck( Hook_OnPickupCheck, [ iItem ] ) and
       iItem.CallHookCheck( Hook_OnPickupCheck, [ Self ] ) then
    begin
      iItem.PlaySound( 'powerup', FPosition );
      CallHook( Hook_OnPickup, [iItem] );
      iItem.CallHook(Hook_OnPickUp, [Self]);
    end;
    if not iItem.Flags[ IF_NODESTROY ] then
      TLevel(Parent).DestroyItem( FPosition );
    if aApplyCost then
      Dec(FSpeedCount,ActionCostPickUp);
    Exit( True );
  end;

  if BF_IMPATIENT in FFlags then
    if iItem.isUsable then
      begin
        if isPlayer then TLevel( Parent ).Presentation.Msg('No time to waste.');
        if iItem.isPack then Exit( ActionUse( iItem, FPosition ) );
        Exit( Fail( 'You must use that from the ground!', [] ) );
      end;

  if iItem.isStackable then
  begin
    if not CallHookCheck( Hook_OnPickupCheck, [ iItem ] ) then Exit( False );
    if not iItem.CallHookCheck( Hook_OnPickupCheck, [ Self ] ) then Exit( False );
    iAmount := Inv.AddStack(iItem.NID,iItem.Amount);
    if iAmount <> iItem.Amount then
    begin
      iItem.playSound( 'pickup', FPosition );
      CallHook( Hook_OnPickup, [iItem] );
      iItem.CallHook( Hook_OnPickup, [Self] );
      iName := iItem.Name;
      iCount := iItem.Amount-iAmount;
      if iAmount = 0 then
        TLevel(Parent).DestroyItem( FPosition )
      else iItem.Amount := iAmount;
      Exit( Success( 'You found %d of %s.',[iCount,iName],Iif( aApplyCost, ActionCostPickup, 0 ) ) );
    end else Exit( Fail('You don''t have enough room in your backpack.',[]) );
  end;

  if Inv.isFull then Exit( Fail( 'You don''t have enough room in your backpack.', [] ) );

  if not CallHookCheck( Hook_OnPickupCheck, [ iItem ] ) then Exit( False );
  if not iItem.CallHookCheck( Hook_OnPickupCheck, [ Self ] ) then Exit( False );
  iItem.PlaySound('pickup', FPosition );
  if isPlayer then TLevel( Parent ).Presentation.Msg('You picked up %s.',[iItem.GetName(false)]);
  Inv.Add(iItem);
  CallHook( Hook_OnPickup, [iItem] );
  if aApplyCost then
    Dec(FSpeedCount,ActionCostPickUp);
  iItem.CallHook(Hook_OnPickup, [Self]);
  Exit( True );
end;

function TBeing.ActionUse ( aItem : TItem; aTarget : TCoord2D ) : Boolean;
var isOnGround : Boolean;
    isLever    : Boolean;
    isUsable   : Boolean;
    isEquip    : Boolean;
    isPrepared : Boolean;
    isUse      : Boolean;
    isUsedUp   : Boolean;
    isFailed   : Boolean;
    isURanged  : Boolean;
    iSlot      : TEqSlot;
    iUseCost   : Integer;
    iOldItem   : TItem;
    iOldName   : AnsiString;
    iDropOld   : Boolean;
	
begin
  isFailed   := False;
  iDropOld   := False;
  iOldItem   := nil;
  iOldName   := '';
  isOnGround := TLevel(Parent).Item[ FPosition ] = aItem;
  if aItem = nil then Exit( false );
  if (not aItem.isLever) and (not aItem.isUsable) and (not aItem.isAmmoPack) and (not aItem.isWearable) then Exit( False );
  if aItem.isWearable then
  begin
    if not aItem.CallHookCheck( Hook_OnEquipCheck, [ Self ] ) then Exit( False );
    if not CallHookCheck( Hook_OnPickupCheck, [ aItem ] ) then Exit( False );
    if not aItem.CallHookCheck( Hook_OnPickupCheck, [ Self ] ) then Exit( False );
  end
  else
  begin
    if not CallHookCheck( Hook_OnUseCheck, [ aItem ] ) then Exit( False );
    if not aItem.CallHookCheck( Hook_OnUseCheck, [ Self ] ) then Exit( False );
  end;

  isLever   := aItem.isLever;
  isUsable  := aItem.isUsable;
  isEquip   := aItem.isWearable;
  isURanged := aItem.IType = ITEMTYPE_URANGED;

  isUse   := not isEquip;
  if isOnGround then
    begin
      if isLever then
        begin
          Emote( 'You pull the lever...', 'pulls the lever...',[] );
        end
	  else if isUsable then
	    begin
		  Emote( 'You use %s from the ground.', 'uses %s.', [ aItem.GetName(False,True) ] );
		end
	  else if isEquip then
	    begin
		  isPrepared := (aItem.isWeapon and (Inv.Slot[ efWeapon2 ] = nil));
		  if (Inv.Slot[ aItem.eqSlot ] = nil) or isPrepared then
		    begin
			  if (Inv.Slot[ aItem.eqSlot ] = nil) then iSlot := aItem.eqSlot
			  else if isPrepared then
			    begin
			      if ( Inv.Slot[ efWeapon ] <> nil ) and ( not Inv.Slot[ efWeapon ].CallHookCheck( Hook_OnUnequipCheck, [ Self, False ] ) ) then
			      begin
              isFailed := True;
              isPrepared := False;
            end
			      else
			        begin
			          Inv.EqSwap( efWeapon, efWeapon2 );
			          iSlot := efWeapon;
			        end;
			    end;
			  if not isFailed then
			    Emote( 'You equip %s from the ground.', 'equips %s.', [ aItem.GetName(false) ] );
			end
		  else
			begin
			  iSlot := aItem.eqSlot;
			  iOldItem := Inv.Slot[ iSlot ];
			  if not iOldItem.CallHookCheck( Hook_OnUnequipCheck, [ Self, False ] ) then
			    isFailed := True
			  else
			    begin
			      iOldName := iOldItem.GetName(false);
			      iDropOld := Inv.isFull;
			      Emote( 'You swap %s from the ground.', 'swaps %s.', [ aItem.GetName(false) ] );
			    end;
			end;
		end;
	end
  else if not isURanged then
     Emote( 'You use %s.', 'uses %s.', [ aItem.GetName(False, True) ] );
  if isFailed then 
    Exit( False );

  if isEquip then
  begin
    aItem.PlaySound( 'pickup', FPosition );
    Inv.setSlot( iSlot, aItem );
  end;
  // Every lever sounds the same, so the sound never reveals its effect.
  if isLever then
    TLevel( Parent ).playSound( 'lever.use', FPosition )
  else if isUsable and (not isURanged) then
    aItem.PlaySound( 'use', FPosition );
  if isEquip or isUsable then
    begin
      CallHook( Hook_OnPickup, [aItem] );
      aItem.CallHook( Hook_OnPickup,[Self] )
    end;
  if isEquip and (iOldItem <> nil) then
    begin
      if iDropOld then
        begin
          if not TLevel(Parent).DropItem( iOldItem, FPosition, False, True )
            then Emote( 'You drop %s and it is destroyed!', '', [ iOldName ] );
        end
      else
        Emote( 'You put %s in inventory.', '', [ iOldName ] );
    end;
  if isUse then
  begin
    iUseCost := getUseCost( aItem );

    if isURanged then
    begin
      aItem.Flags[ IF_NODESTROY ] := True;
      isUsedUp := ActionFire( aTarget, aItem, False, 0, True );
      if not aItem.Dead then aItem.Flags[ IF_NODESTROY ] := False;
      if isUsedUp
        then Emote( 'You use %s.', 'uses %s.', [ aItem.GetName(False, True) ] )
        else Exit( Fail( 'Out of range!', [] ) );
      aItem.PlaySound( 'use', FPosition );
    end
    else
      isUsedUp := aItem.CallHookCheck( Hook_OnUse,[Self] );
    if isUsedUp and ( not aItem.Dead ) and ( isLever or isUsable ) then
    begin
      if ( not isOnGround ) and ( aItem.Parent = Self ) then
        aItem := FInv.SeekStack( aItem.NID );
      aItem.Amount := aItem.Amount - 1;
      if aItem.Amount < 1 then aItem.Discard;
    end;
  end;

  if isURanged then Exit( isUsedUp );
  
  if isUse then
    Dec(FSpeedCount,iUseCost)
  else
    Dec(FSpeedCount,1000);
  Exit( True );
end;

function TBeing.ActionUnLoad ( aItem : TItem; aDisassembleID : AnsiString = '' ) : Boolean;
var iAmount : Integer;
    iName   : AnsiString;
begin
  if aItem = nil then Exit( False );
  if ( aDisassembleID <> '' ) then
  begin
    iName   := aItem.Name;
    aItem.Discard;
    aItem := TItem.Create( aDisassembleID, FContext );
    PlaySound( 'reload' );
    if not Inv.isFull
       then Inv.Add( aItem )
       else TLevel(Parent).DropItem( aItem, FPosition, False, True );
    Exit( Success( 'You disassemble the %s.',[iName], ActionCostReload ) );
  end;

  if not aItem.isUnloadable then Exit( Fail( 'This item cannot be unloaded!', [] ) );
  if aItem.Flags[ IF_NOUNLOAD ] then Exit( Fail( 'This weapon cannot be unloaded!', []) );
  if aItem.Flags[ IF_NOAMMO ] then Exit( Fail( 'This weapon doesn''t use ammo!', []) );
  if aItem.Ammo = 0 then Exit( Fail( 'The weapon isn''t loaded!', [] ) );

  aItem.PlaySound( 'reload', FPosition );
  iName   := aItem.Name;
  iAmount := FInv.AddStack(aItem.AmmoID,aItem.Ammo);
  if iAmount = 0 then
  begin
    aItem.Ammo := 0;
    if aItem.isAmmoPack then aItem.Discard;
    Exit( Success( 'You fully unload the %s.', [iName], ActionCostReload ) );
  end;
  if aItem.Ammo = iAmount then Exit( Fail( 'You don''t have enough room in your backpack to unload the %s.', [ iName ] ) );
  aItem.Ammo := iAmount;
  Exit( Success( 'You partially unload the %s.', [ iName ], ActionCostReload ) );
end;

function TBeing.ActionMove( aTarget : TCoord2D; aVisualMultiplier : Single = 1.0; aMoveCost : Integer = -1 ) : Boolean;
var iVisualTime : Integer;
    iMoveCost   : Integer;
begin
  iMoveCost := getMoveCost;
  iVisualTime := Ceil( VisualTime( iMoveCost, AnimationSpeedMove ) * aVisualMultiplier );
  if isPlayer then
    TLevel( Parent ).Presentation.addScreenMoveAnimation( iVisualTime, aTarget );
  TLevel( Parent ).Presentation.addMoveAnimation( iVisualTime, 0, Self, Position, aTarget, isPlayer and ( aMoveCost = 0 ) );
  Displace( aTarget );
  if aMoveCost = -1
    then Dec( FSpeedCount, iMoveCost )
    else Dec( FSpeedCount, aMoveCost );
  HandlePostDisplace;
  if not Dead then HandlePostMove;
  Exit( True );
end;

function TBeing.ActionWait : Boolean;
begin
  Dec( FSpeedCount, 1000 );
  Result := True;
end;

function TBeing.ActionSwapPosition( aTarget : TCoord2D ) : Boolean;
var iLevel  : TLevel;
begin
  iLevel  := TLevel(Parent);
  if TryMove( aTarget ) <> MoveBeing then Exit( False );
  if not iLevel.SwapBeings( Position, aTarget ) then Exit( False );
  Dec( FSpeedCount, getMoveCost );
  Exit( True );
end;

function TBeing.ActionActive : Boolean;
begin
  if ( not isPlayer ) then Exit( False );
  if not CallHookCheck( Hook_OnUseActive, [] ) then Exit( False );
  CallHook( Hook_OnActiveUsed, [] );
  Exit( True );
end;

function TBeing.ActionAction( aTarget : TCoord2D ) : Boolean;
var iLevel : TLevel;
    iItem  : TItem;
    iBeing : TBeing;
begin
  iLevel := TLevel(Parent);
  iItem := iLevel.Item[ aTarget ];
  if Assigned( iItem ) and iItem.HasHook( Hook_OnAct ) then
  begin
    iItem.CallHook( Hook_OnAct, [ LuaCoord( aTarget ), Self ] );
    Exit( True );
  end;
  iBeing := iLevel.Being[ aTarget ];
  if Assigned( iBeing ) and iBeing.HasHook( Hook_OnAct ) and iBeing.CallHookCheck( Hook_OnCanAct, [Self] ) then
  begin
    iBeing.CallHook( Hook_OnAct, [ Self ] );
    Exit( True );
  end;
  iLevel.CallHook( aTarget, Self, CellHook_OnAct );
  Exit( True );
end;

function TBeing.Fail ( const aText: AnsiString; const aParams: array of const ): Boolean;
begin
  if FSilentAction then Exit( False );
  if IsPlayer then TLevel( Parent ).Presentation.Msg( aText, aParams );
  Exit( False );
end;

function TBeing.Success ( const aText : AnsiString; const aParams : array of const; aCost : DWord ) : Boolean;
begin
  if aCost <> 0 then Dec( FSpeedCount, aCost );
  if FSilentAction then Exit( True );
  if IsPlayer then TLevel( Parent ).Presentation.Msg( aText, aParams );
  Exit( True );
end;

function TBeing.Success ( const aPlayerText, aBeingText : AnsiString; const aParams : array of const; aCost : DWord ) : Boolean;
begin
  if aCost <> 0 then Dec( FSpeedCount, aCost );
  Emote( aPlayerText, aBeingText, aParams );
  Exit( True );
end;

procedure TBeing.Emote ( const aPlayerText, aBeingText : AnsiString; const aParams : array of const ) ;
begin
  if FSilentAction then Exit;
  if IsPlayer
    then TLevel( Parent ).Presentation.Msg( aPlayerText, aParams )
    else if isVisible then TLevel( Parent ).Presentation.Msg( Capitalized(GetName(true))+' '+aBeingText, aParams );
end;

function TBeing.GetName(known : boolean) : string;
begin
  if BF_UNIQUENAME in FFlags then Exit( Name );
  if known then Exit( 'the ' + Name )
           else Exit( Preposition(Name) + Name );
end;

function  TBeing.WoundStatus : string;
var percent : LongInt;
begin
  percent := Min(Max(Round((FHP / FHPMax) * 100),0),1000);
  case percent of
 -1000..-1  : Exit('dead');
    0 ..10  : Exit('almost dead');
    11..20  : Exit('mortally wounded');
    21..35  : Exit('severely wounded');
    36..50  : Exit('heavily wounded');
    51..70  : Exit('wounded');
    71..80  : Exit('lightly wounded');
    81..90  : Exit('scratched');
    91..99  : Exit('almost unhurt');
    100     : Exit('unhurt');
    101..999: Exit('boosted');
    1000    : Exit('cheated');
  end;
end;


function TBeing.TryMove( aWhere : TCoord2D ) : TMoveResult;
var iLevel     : TLevel;
    iBlockFlag : Byte;
begin
  iLevel := TLevel(Parent);
  if not iLevel.isProperCoord( aWhere )          then Exit( MoveBlock );
  if iLevel.cellFlagSet( aWhere, CF_OPENABLE )   then Exit( MoveDoor  );
  if BF_FLY in FFlags
    then iBlockFlag := EF_NOBLOCKFLY
    else iBlockFlag := EF_NOBLOCK;
  if not iLevel.isEmpty( aWhere, [iBlockFlag] ) then Exit( MoveBlock );
  if ( not Self.isPlayer ) and iLevel.cellFlagSet( aWhere, CF_HAZARD ) and (not (BF_CHARGE in FFlags)) then
  begin
    if not (BF_ENVIROSAFE in FFlags) then Exit( MoveBlock );
  end;
  if iLevel.Being[ aWhere ] <> nil               then Exit( MoveBeing );
  Exit( MoveOk );
end;

function TBeing.MoveTowards( aWhere : TCoord2D; aVisualMultiplier : Single = 1.0 ): TMoveResult;
var iDir        : TDirection;
    iMoveResult : TMoveResult;
    iMoveCost   : Integer;
    iVisualMult : Single;
    iLevel      : TLevel;
begin
  iLevel := TLevel(Parent);
  iDir.CreateSmooth( FPosition, aWhere );
  FMovePos := FPosition + iDir;
  iMoveResult := TryMove( FMovePos );
  if iMoveResult = MoveBlock then
  begin
    iDir.Create( FPosition, aWhere );
    FMovePos := FPosition + iDir;
    iMoveResult := TryMove( FMovePos );
  end;
  if ( iMoveResult = MoveBlock ) and ( iDir.x <> 0 ) then
  begin
    FMovePos.x := FPosition.x + iDir.x;
    FMovePos.y := FPosition.y;
    iMoveResult := TryMove( FMovePos );
  end;
  if ( iMoveResult = MoveBlock ) and ( iDir.y <> 0 ) then
  begin
    FMovePos.x := FPosition.x;
    FMovePos.y := FPosition.y + iDir.y;
    iMoveResult := TryMove( FMovePos );
  end;
  if iMoveResult <> MoveOk then Exit( iMoveResult );

  iMoveCost   := getMoveCost;
  FSpeedCount := FSpeedCount - iMoveCost;
  if iLevel.AnimationVisible( FPosition, Self ) or iLevel.AnimationVisible( LastMove, Self ) then
  begin
    iVisualMult := ( 100.0 / FSpeed ) * ( iMoveCost / 1000.0 ) * aVisualMultiplier;
    iLevel.Presentation.addMoveAnimation( Ceil( iVisualMult * 100 ), 0, Self, Position, LastMove, False );
  end;
  Displace( FMovePos );
  if BF_WALKSOUND in FFlags then
    PlaySound( 'hoof' );
  HandlePostDisplace;
  if not Dead then
    if not IsPlayer then CallHook( Hook_OnPostMove, [] );
  Exit( iMoveResult );
end;

procedure TBeing.Reload( aAmmoItem : TItem; aSingle : Boolean; aWeapon : TItem = nil );
var iAmmo  : Byte;
    iPack  : Boolean;
    iCount : Integer;
    iCost  : Integer;
begin
  if aWeapon = nil then aWeapon := Inv.Slot[efWeapon];
  aWeapon.PlaySound( 'reload', FPosition );
  iCost := getReloadCost( aWeapon );

  if aWeapon.Flags[ IF_AUTOAMMO ] then
  begin
    aWeapon.Ammo := aWeapon.AmmoMax;
    Dec( FSpeedCount, iCost );
    Exit;
  end;

  repeat
    iPack  := aAmmoItem.isAmmoPack;
    iCount := aAmmoItem.Amount;
    if iPack then iCount := aAmmoItem.Ammo;

    if aSingle then iAmmo := Min(iCount,1)
               else iAmmo := Min(iCount,aWeapon.AmmoMax-aWeapon.Ammo);

    iCount := iCount - iAmmo;
    if iPack
      then aAmmoItem.Ammo   := iCount
      else aAmmoItem.Amount := iCount;

    aWeapon.Ammo := aWeapon.Ammo + iAmmo;
    if iCount = 0 then
    begin
      aAmmoItem.Discard;
      aAmmoItem := nil;
      if not iPack then
      begin
        if ( not aSingle ) and ( aWeapon.AmmoMax <> aWeapon.Ammo ) then
        begin
          aAmmoItem := FInv.SeekStack(aWeapon.AmmoID);
          if aAmmoItem <> nil then Continue;
        end;
      end;
    end;

    if iPack then
      Dec(FSpeedCount,iCost div 5)
    else
      Dec(FSpeedCount,iCost);
    Break;
  until aAmmoItem = nil;
end;

function TBeing.FireRanged( aTarget : TCoord2D; aGun : TItem; aAlt : Boolean; aDelay : Integer = 0 ) : Boolean;
var iLevel       : TLevel;
    iShots       : Integer;
    iShotsBonus  : Integer;
    iShotCost    : Integer;
    iShotsCost   : Integer;
    iFreeShot    : Boolean;
    iSecond      : Boolean;
    iTargetBeing : TBeing;
begin
  if not TLevel( Parent ).IsActive then Exit( False );
  if aTarget = FPosition then Exit( False );
  if aGun = nil then Exit( False );

  iShotsBonus := GetBonus( Hook_getShotsBonus, [ aGun, aAlt ] );
  iShots      := Max( aGun.Shots, 1 );
  iShots      += iShotsBonus;
  iSecond      := (aGun = FInv.Slot[ efWeapon2 ]);

  iLevel := TLevel(Parent);
  iFreeShot := False;
  if aGun.Flags[ IF_NOAMMO ] or aGun.isUsable then iFreeShot := true;

  if not iFreeShot then
  begin
    iTargetBeing := nil;
    if iLevel.isProperCoord( aTarget ) then
      iTargetBeing := iLevel.Being[ aTarget ];
    iShotCost       := aGun.getShotCost( aAlt, 1, iTargetBeing );
    iShotsCost      := iShotCost;
    if iShots > 1 then iShotsCost := aGun.getShotCost( aAlt, iShots, iTargetBeing );

    if iShotsCost > aGun.Ammo then
    begin
      if iShotsCost = ( iShots * iShotCost )
        then iShots := Min( aGun.Ammo div iShotCost, iShots )
        else iShots := Min( Floor( aGun.Ammo / ( iShotsCost / Single(iShots) ) ), iShots );
      iShotsCost := aGun.Ammo;
    end;
    if iShots < 1 then Exit( False );

    aGun.Ammo := aGun.Ammo - iShotsCost;
  end;

  if iShots < 1 then Exit;

  if FTargetPos = iLevel.Player.Position then iLevel.Player.MultiMove.Stop;

  if isPlayer then
  begin
    if aGun.Flags[ IF_SHOTGUN ] then
      iLevel.Presentation.addRumbleAnimation( aDelay, $2000, $8000, 100 )
    else
      iLevel.Presentation.addRumbleAnimation( aDelay, $1000, $6000, 50 )
  end;


  if aGun.Flags[ IF_SHOTGUN ] then
    HandleShotgunFire( aTarget, aGun, aAlt, iShots )
  else if aGun.Flags[ IF_SPREAD ] then
    HandleSpreadShots( aTarget, aGun, aAlt )
  else
    HandleShots( aTarget, aGun, iShots, aAlt, aDelay );

  // Follow-up hooks also run when the shots requested a level exit.
  if not ( iLevel.IsActive or ( ( iLevel.RunStatus.State = DSNextLevel )
    and ( not iLevel.RunStatus.GameWon ) and ( not iLevel.Player.Killed ) ) ) then Exit( False );
  if Dead then Exit( False );
  FTargetPos := aTarget;
  if aGun.Dead then aGun := nil;

  if aGun <> nil then aGun.CallHook( Hook_OnFired, [ Self, iSecond, not iLevel.IsActive ] );
  if Dead then Exit( False );
  CallHook( Hook_OnFired, [ aGun, iSecond, not iLevel.IsActive ] );
  if Dead then Exit( False );

  if aGun <> nil then
    if aGun.Flags[ IF_FIREDESTROY ] then
      aGun.Discard;

  Exit( True );
end;

procedure TBeing.Action;
var iLevel : TLevel;
    iLua   : TDRLLua;
begin
  iLevel := TLevel(Parent);
  FMeleeAttack := False;
  iLevel.CallHook( FPosition, Self, CellHook_OnEnter );
  if Dead then Exit;
  LastPos := FPosition;
  CallHook(Hook_OnPreAction,[]);
  if Dead then Exit;
  // The prototype OnAction is the AI, which may end the run; the being's
  // perks act only while the run goes on.
  if Hook_OnAction in FHooks then
  begin
    iLua := TDRLLua( FContext.Lua );
    iLua.ProtectedRunHook( Self, iLua.HookName( Hook_OnAction ), [] );
    if Dead then Exit;
  end;
  if ( FPerks <> nil ) and iLevel.IsActive then FPerks.CallHook( Hook_OnAction, [] );
  if Dead then Exit;
  CallHook(Hook_OnPostAction,[]);
  while FSpeedCount >= 5000 do Dec( FSpeedCount, 1000 );
end;

procedure TBeing.HandlePostMove;
begin
  if FInv.Slot[ efWeapon ] <> nil then
    FInv.Slot[ efWeapon ].CallHook( Hook_OnPostMove, [Self, True ]  );
  if FInv.Slot[ efWeapon2 ] <> nil then
    FInv.Slot[ efWeapon2 ].CallHook( Hook_OnPostMove, [Self, False ]  );
  CallHook( Hook_OnPostMove, [] );
end;

procedure TBeing.HandlePostDisplace;
var iLevel      : TLevel;
begin
  BloodFloor;
  iLevel := TLevel( Parent );
  if iLevel.Item[ FPosition ] <> nil then
    if iLevel.Item[ FPosition ].HasHook( Hook_OnEnter ) then
      iLevel.Item[ FPosition ].CallHook( Hook_OnEnter, [ Self ] );
end;


function TBeing.HandleCommand( aCommand : TCommand ) : Boolean; 
begin
  Result := True;
  case aCommand.Command of
    COMMAND_MOVE         : Result := ActionMove( aCommand.Target );
    COMMAND_USE          : Result := ActionUse( aCommand.Item, aCommand.Target );
    COMMAND_DROP         : Result := ActionDrop( aCommand.Item, aCommand.Alt );
    COMMAND_WEAR         : Result := ActionWear( aCommand.Item );
    COMMAND_TAKEOFF      : Result := ActionTakeOff( aCommand.Slot );
    COMMAND_SWAP         : Result := ActionSwap( aCommand.Item, aCommand.Slot );
    COMMAND_WAIT         : Result := ActionWait;
    COMMAND_ACTION       : Result := ActionAction( aCommand.Target );
    COMMAND_ENTER        : TLevel( Parent ).CallHook( Position, CellHook_OnExit );
    COMMAND_MELEE        : Attack( aCommand.Target, aCommand.Alt );
    COMMAND_RELOAD       : Result := ActionReload;
    COMMAND_ALTRELOAD    : Result := ActionAltReload;
    COMMAND_FIRE         : Result := ActionFire( aCommand.Target, aCommand.Item );
    COMMAND_ALTFIRE      : Result := ActionFire( aCommand.Target, aCommand.Item, True );
    COMMAND_PICKUP       : Result := ActionPickup;
    COMMAND_UNLOAD       : Result := ActionUnLoad( aCommand.Item, aCommand.ID );
    COMMAND_SWAPWEAPON   : Result := ActionSwapWeapon;
    COMMAND_ACTIVE       : Result := ActionActive;
    COMMAND_SWAPPOSITION : Result := ActionSwapPosition( aCommand.Target );
  else Exit( False );
  end;
  if Result then FLastCommand := aCommand;
end;

procedure TBeing.Tick( aTime : LongInt );
begin
  if Dying then Exit;
  FInv.Tick( aTime );
  if Dying then Exit;

  if ( FHP * 100 ) > Integer( FHPMax * FHPDecayMax ) then
    if FHP > 1 then
      if ( aTime mod 50 = 0 ) then
        Dec( FHP );
  FSpeedCount := Min( FSpeedCount + FSpeed, 10000 );
  CallHook( Hook_OnTick, [ aTime ] );
  inherited Tick( aTime );
end;

function TBeing.Resurrect( aRange : Integer ) : TBeing;
var iRange  : Integer;
    iCoord  : TCoord2D;
    iLevel  : TLevel;
begin
  if aRange <= 0 then Exit( nil );
  iLevel := TLevel(Parent);
  for iRange := 1 to aRange do
    for iCoord in NewArea( FPosition, aRange ).Clamped( iLevel.Area.Shrinked ) do
      if iLevel.cellFlagSet( iCoord, CF_RAISABLE ) then
        if iLevel.isEmpty(iCoord,[EF_NOBEINGS,EF_NOBLOCK]) then
          if iLevel.isEyeContact( Self, iCoord ) then
            Exit( iLevel.Respawn( iCoord ) );
  Exit( nil );
end;


procedure TBeing.Kill( aBloodAmount : DWord; aOverkill : Boolean; aKiller : TBeing; aWeapon : TItem; aDelay : Integer; aAnnounce : Boolean );
var iItem      : TItem;
    iCorpse    : Word;
    iBlood     : Byte;
    iDir       : TDirection;
    iLevel     : TLevel;
    iMeleeKill : Boolean;
    iHookDelay : Integer;
begin
  if FDying or Dead then Exit;
  iLevel := TLevel(Parent);
  iHookDelay := iLevel.HookDelay;
  iLevel.HookDelay := aDelay;
  if not CallHookCheck( Hook_OnDieCheck, [ aOverkill ] ) then
  begin
    iLevel.HookDelay := iHookDelay;
    HP := Max(1,HP);
    Exit;
  end;
  FDying := True;
  if ( aKiller <> nil ) and aKiller.Dead then aKiller := nil;
  if aAnnounce then AnnounceDeath;

  if ( not ( BF_FRIENDLY in FFlags ) ) and ( not ( BF_ILLUSION in FFlags ) ) and ( not ( BF_NOKILL in FFlags ) ) then
    iLevel.Player.RegisterKill( FID, aKiller, aWeapon, not Flags[ BF_RESPAWN ] );

  if (aKiller <> nil) and (aWeapon <> nil) then
    aWeapon.CallHook(Hook_OnKill, [ aKiller, Self ]);

  if ( aKiller <> nil ) and aKiller.Dead then aKiller := nil;

  iMeleeKill := False;
  if (aKiller <> nil) then
  begin
    iMeleeKill := aKiller.MeleeAttack;
    aKiller.CallHook( Hook_OnKill, [ Self, aWeapon, iMeleeKill ] );
  end;

  if iLevel.RunStatus.Undecided then
    iLevel.CallHook( Hook_OnKill,[ Self, aKiller, aWeapon, iMeleeKill, aOverkill ] );

  if not aOverkill and not ( CF_BLOCKMOVE in iLevel.Data.Cells[ iLevel.Floor[ FPosition ] ].Flags ) then
  try
    if Flags[ BF_UNLOADONKILL ] and Assigned( FInv.Slot[ efWeapon ] ) then
    begin
      iItem := FInv.Slot[ efWeapon ];
      if ( not iItem.Flags[IF_NODROP] ) and ( not iItem.Flags[IF_NOUNLOAD] )
        and iItem.isUnloadable and ( iItem.Ammo > 0 ) then
        iItem.Ammo := FInv.AddStack(iItem.AmmoID,iItem.Ammo);
    end;

    for iItem in FInv do
      if not iItem.Flags[IF_NODROP] then
        iLevel.DropItem( iItem, FPosition, False, True );
  except
    on e : EPlacementException do ;
  end;

  iDir.code := 5;

  if ( aKiller <> nil ) and ( not aKiller.Dead ) then
    iDir.CreateSmooth( aKiller.FPosition, FPosition );

  iBlood := aBloodAmount;
  if aOverkill then iBlood *= 3;
  if not ( BF_NOBLEED in FFlags ) then
    iLevel.Blood( FPosition, iDir, iBlood, not IsPlayer, aDelay, aOverkill );

  CallHook( Hook_OnDie, [ aOverkill, iMeleeKill ] );

  if not aOverkill then
  begin
    iCorpse := GetLuaProtoValue('corpse');
    if iCorpse <> 0 then iLevel.DropCorpse( FPosition, iCorpse );
  end;

  if aOverkill then
    playSound( 'gib', aDelay + iLevel.Presentation.VisualRNG.RLongInt( 400 ) )
  else
    playSound( 'die', aDelay + iLevel.Presentation.VisualRNG.RLongInt( 400 ) );

  iLevel.Presentation.addKillAnimation( 400, aDelay, Self );

  if not (BF_NOEXP in FFlags) then iLevel.Player.AddExp(FExpValue);

  // The removal is presented with the death, not when it was decided.
  iLevel.Kill( Self );
  iLevel.HookDelay := iHookDelay;
end;

function TBeing.rollMeleeDamage( aWeapon : TItem = nil; aTarget : TBeing = nil ) : Integer;
var iLevel   : TLevel;
    iGameRNG : TRNG;
    iDamage  : Integer;
begin
  iLevel   := TLevel(Parent);
  iGameRNG := iLevel.GameRNG;
  if ( aWeapon <> nil ) and ( not aWeapon.isMelee ) then aWeapon := nil;
  iDamage := getToDam( aWeapon, False, True );
  if aWeapon <> nil then
  begin
    if BF_MAXDAMAGE in FFlags then
      iDamage += aWeapon.maxDamage
    else
      iDamage += aWeapon.rollDamage( iGameRNG );
  end
  else
  begin
    if BF_MAXDAMAGE in FFlags then
      iDamage += Max( (FStrength + 1) * 3, 1 )
    else
      iDamage += Max( iGameRNG.Dice( FStrength + 1, 3 ), 1 );
  end;

  if aWeapon <> nil 
    then iDamage := Floor( iDamage * GetBonusMul( Hook_getDamageMul, [ aWeapon, True, False, aTarget ] ) * aWeapon.GetBonusMul( Hook_getDamageMul, [ True, False, aTarget ] ) )
    else iDamage := Floor( iDamage * GetBonusMul( Hook_getDamageMul, [ aWeapon, True, False, aTarget ] ) );
  if iDamage < 0 then iDamage := 0;
  rollMeleeDamage := iDamage;
end;

function TBeing.Attack( aWhere : TCoord2D; aMoveOnKill : Boolean; aWeapon : TItem = nil ) : Boolean;
var iSlot       : TEqSlot;
    iWeapon     : TItem;
    iAttackCost : DWord;
    iLevel      : TLevel;
    iPosition   : TCoord2D;
begin
  Result := False;
  FMeleeAttack := True;
  iSlot     := efTorso;
  iWeapon   := nil;
  iLevel    := TLevel(Parent);
  iPosition := Position;
  if iLevel.Being[ aWhere ] <> nil then
    Result := Attack( iLevel.Being[ aWhere ], False, aWeapon )
  else
  begin
    iSlot := meleeWeaponSlot;
    if iSlot in [ efWeapon, efWeapon2 ] then
	  iWeapon := Inv.Slot[ iSlot ];
    PlayMeleeSound( iWeapon );

    // Attack cost
    iAttackCost := getFireCost( False, True );

    if iLevel.AnimationVisible( Position, Self ) then
    begin
      iLevel.Presentation.addBumpAnimation( VisualTime( iAttackCost, AnimationSpeedAttack ), 0, Self, iPosition, aWhere, 0.5 );
      // Melee FX animation - weapon sprite takes priority, fallback to attacker's melsprite
      if ( iWeapon <> nil ) and ( iWeapon.MelSprite.SpriteID[0] > 0 ) then
        iLevel.Presentation.addFXAnimation( VisualTime( iAttackCost, iWeapon.MelSprite.Frames * iWeapon.MelSprite.Frametime ), 0, aWhere, iWeapon.MelSprite )
      else if FMelSprite.SpriteID[0] > 0 then
        iLevel.Presentation.addFXAnimation( VisualTime( iAttackCost, FMelSprite.Frames * FMelSprite.Frametime ), 0, aWhere, FMelSprite );
    end;

    if not ( BF_ILLUSION in FFlags ) then
      Result := iLevel.DamageTile( aWhere, rollMeleeDamage( iWeapon ), Damage_Melee, 0 );
    Dec( FSpeedCount, iAttackCost )
  end;
  if not Dead then
  begin
    FMeleeAttack := False;
    if Result and aMoveOnKill and ( iPosition = Position ) and ( TryMove( aWhere ) = MoveOk ) then
      ActionMove( aWhere, 1.0, 0 );
  end;
end;

function TBeing.Attack( aTarget : TBeing; aSecond : Boolean = False; aWeapon : TItem = nil ) : Boolean;
var iGameRNG      : TRNG;
    iName         : string;
    iDefenderName : string;
    iResult       : string;
    iLevel        : TLevel;
    iDamage       : Integer;
    iWeaponSlot   : TEqSlot;
    iDamageType   : TDamageType;
    iToHit        : Integer;
    iDualAttack   : Boolean;
    iAttackCost   : DWord;
    iMissed       : Boolean;
begin
  Result := False;
  if BF_NOMELEE in FFlags then Exit;
  if aTarget = nil then Exit;
  iLevel       := TLevel(Parent);
  iGameRNG     := iLevel.GameRNG;
  FMeleeAttack := True;
  iDualAttack  := False;
  iMissed      := False;
  iDamageType  := Damage_Melee;

  if aWeapon <> nil then
    iDualAttack := False
  else
    iDualAttack := canDualWieldMelee;

  if aWeapon = nil then
  begin
    iWeaponSlot := meleeWeaponSlot;
    if aSecond then iWeaponSlot := efWeapon2;
    if iWeaponSlot in [ efWeapon, efWeapon2 ] then
      aWeapon := Inv.Slot[ iWeaponSlot ]
    else
      aWeapon := nil;
    if ( aWeapon <> nil ) and ( not aWeapon.isMelee ) then aWeapon := nil;
  end;
  
  PlayMeleeSound( aWeapon );
  if aWeapon <> nil then
    iDamageType := aWeapon.DamageType;

  // Attack cost
  iAttackCost := getFireCost( False, True );

  if iLevel.AnimationVisible( FPosition, Self ) then
  begin
    // Bump animation only on first attack
    if not aSecond then
      iLevel.Presentation.addBumpAnimation( VisualTime( iAttackCost, AnimationSpeedAttack ), 0, Self, Position, aTarget.Position, 0.5 );
    // Melee FX animation - weapon sprite takes priority, fallback to attacker's melsprite
    if ( aWeapon <> nil ) and ( aWeapon.MelSprite.SpriteID[0] > 0 ) then
      iLevel.Presentation.addFXAnimation( VisualTime( iAttackCost, aWeapon.MelSprite.Frames * aWeapon.MelSprite.Frametime ) div Iif( aSecond, 2, 1 ), Iif( aSecond, VisualTime( iAttackCost, aWeapon.MelSprite.Frames * aWeapon.MelSprite.Frametime ) div 2, 0 ), aTarget.Position, aWeapon.MelSprite )
    else if FMelSprite.SpriteID[0] > 0 then
      iLevel.Presentation.addFXAnimation( VisualTime( iAttackCost, FMelSprite.Frames * FMelSprite.Frametime ) div Iif( aSecond, 2, 1 ), Iif( aSecond, VisualTime( iAttackCost, FMelSprite.Frames * FMelSprite.Frametime ) div 2, 0 ), aTarget.Position, FMelSprite );
  end;

  if iDualAttack or aSecond
    then Dec( FSpeedCount, iAttackCost div 2 )
    else Dec( FSpeedCount, iAttackCost );

  // Get names
  iName         := GetName( true );
  iDefenderName := aTarget.GetName( true );
  if IsPlayer         then iName         := 'you';
  if aTarget.IsPlayer then iDefenderName := 'you';

  // Last kill
  iToHit := getToHit( aWeapon, False, True ) - aTarget.GetBonus( Hook_getDefenceBonus, [True] );

  if (aWeapon <> nil) then
    if not aWeapon.CallHookCheck( Hook_OnFire, [Self, True, False] ) then Exit( False );
  if not CallHookCheck( Hook_OnFire, [aWeapon, True, False] ) then Exit( False );

  if not isAutoHit( aWeapon, True ) then
    if Roll( iGameRNG, 12 + iToHit ) < 0 then
    begin
      if IsPlayer then iResult := ' miss ' else iResult := ' misses ';
      if isVisible then iLevel.Presentation.Msg( Capitalized(iName) + iResult + iDefenderName + '.' );
      iMissed := True;
    end;

  if not iMissed then
  begin
    if ( aWeapon <> nil ) then iLevel.Presentation.addSoundAnimation( Iif( aSecond, 100, 30 ), aTarget.Position, iLevel.Presentation.ResolveSoundID(['flesh_blade_hit']) );
    // Damage roll
    iDamage := rollMeleeDamage( aWeapon, aTarget );

    // Shake
    if isPlayer or aTarget.IsPlayer then
      iLevel.Presentation.addScreenShakeAnimation( 150, Iif( aSecond, 50, 0 ), Clampf( iDamage / 4, 3.0, 10.0 ), NewDirection( FPosition, aTarget.FPosition ) );

    // Hit message
    if IsPlayer then iResult := ' hit ' else iResult := ' hits ';
    if isVisible then iLevel.Presentation.Msg( Capitalized(iName) + iResult + iDefenderName + '.' );

    // Apply damage
    if not ( BF_ILLUSION in FFlags ) then
      aTarget.ApplyDamage( iDamage, Target_Torso, iDamageType, aWeapon, 0 );
    if ( not iLevel.IsActive ) or Dead then Exit;
  end;

  if ( aWeapon <> nil ) and aWeapon.Dead then aWeapon := nil;
  if aWeapon <> nil then aWeapon.CallHook( Hook_OnFired, [ Self, aSecond ] );
  if Dead then Exit;
  CallHook( Hook_OnFired, [ aWeapon, aSecond ] );
  if Dead then Exit;

  Result := aTarget.Dead;

  // Dualblade attack
  if iDualAttack and (not aSecond) and (not Result) then
    Result := Attack( aTarget, True );
  FMeleeAttack := False;
end;

function TBeing.meleeWeaponSlot: TEqSlot;
begin
  meleeWeaponSlot := efWeapon;
  if (BF_SWASHBUCKLER in FFlags) and
     ((Inv.Slot[efWeapon] = nil) or (not Inv.Slot[efWeapon].isMelee)) and
     (Inv.Slot[efWeapon2] <> nil) and (Inv.Slot[efWeapon2].isMelee) then
      meleeWeaponSlot := efWeapon2;
  if isPlayer then
  begin
    if (Inv.Slot[meleeWeaponSlot] <> nil) and Inv.Slot[meleeWeaponSlot].isMelee then
    begin
      if not CallHookCheck( Hook_OnUseCheck, [ Inv.Slot[meleeWeaponSlot] ] ) then Exit( efTorso );
    end
    else
    begin
      if not CallHookCheck( Hook_OnUseCheck, [ nil ] ) then Exit( efTorso );
    end;
  end;
end;

function TBeing.getTotalResistance(const aResistance: AnsiString; aTarget: TBodyTarget): Integer;
var iResist : LongInt;
begin
  iResist := GetLuaProperty( ['resist',aResistance], 0 );
  if iResist >= 100 then Exit( 100 );
  if isPlayer and ( aTarget <> Target_Feet ) then iResist := Min( TLevel( Parent ).Data.Rules.ResistCap, iResist );
  getTotalResistance := iResist;
  if aTarget = Target_Internal then Exit;

  iResist := 0;
  if Inv.Slot[ efWeapon ] <> nil then
  begin
    iResist := Inv.Slot[ efWeapon ].GetResistance( aResistance );
    if iResist >= 100 then Exit( 100 );
  end;
  getTotalResistance += iResist;

  iResist := 0;
  case aTarget of
    Target_Torso    : if Inv.Slot[ efTorso ] <> nil then iResist := Inv.Slot[ efTorso ].GetResistance( aResistance );
    Target_Feet     : if Inv.Slot[ efBoots ] <> nil then iResist := Inv.Slot[ efBoots ].GetResistance( aResistance );
  end;
  if iResist >= 100 then Exit( 100 );

  iResist += GetBonus( Hook_getResistBonus, [ aResistance, Integer( aTarget ) ] );

  getTotalResistance += iResist;
  getTotalResistance := Min( TLevel( Parent ).Data.Rules.ResistCap, getTotalResistance );
end;

procedure TBeing.ApplyDamage( aDamage : LongInt; aTarget : TBodyTarget; aDamageType : TDamageType; aSource : TItem; aDelay : Integer );
var iLevel         : TLevel;
    iGameRNG       : TRNG;
    iDirection     : TDirection;
    iArmor         : TItem;
    iActive        : TBeing;
    iSlot          : TEqSlot;
    iArmorDamage   : LongInt;
    iProtection    : LongInt;
    iArmorValue    : Integer;
    iOverKillValue : LongInt;
    iResist        : LongInt;
    iGibMul        : Single;
    iForceOverkill : Boolean;
    iMeleeAttack   : Boolean;
    iOldDurability : LongInt;
    iPainFrom      : QWord;
    iPainUntil     : QWord;
begin
  if ( aDamage < 0 ) or (BF_INV in FFlags) or Dying then Exit;
  // A source destroyed by an earlier callback no longer takes part.
  if ( aSource <> nil ) and aSource.Dead then aSource := nil;

  if aSource <> nil then
  begin
    if ( BF_SELFIMMUNE in FFlags ) and Self.Inv.Equipped( aSource ) then Exit;
    if aSource.Flags[ IF_ILLUSION ] then Exit;
  end;

  iLevel     := TLevel(Parent);
  iGameRNG   := iLevel.GameRNG;
  iActive    := iLevel.ActiveBeing;
  if iActive <> nil then
  begin
    iMeleeAttack := iActive.MeleeAttack;
    if ( aSource <> nil ) and ( iActive.Inv.Equipped( aSource ) or ( aSource.IType = ITEMTYPE_URANGED ) ) then
    begin
      iActive.CallHook( Hook_OnDamage, [ Self, aDamage, aSource, aSource.isMelee ] );
      if FDying or Dead then Exit;
      if not aSource.Dead then
        aSource.CallHook( Hook_OnDamage, [ Self, aDamage, iActive ] );
    end
    else if iMeleeAttack then
      iActive.CallHook( Hook_OnDamage, [ Self, aDamage, aSource, True ] );
  end
  else
  begin
    iMeleeAttack := False;
    if aSource <> nil then iMeleeAttack := aSource.isMelee;
  end;

  if FDying or Dead then Exit;

  CallHook( Hook_OnReceiveDamage, [ aDamage, aSource, iActive ] );

  if FDying or Dead or ( BF_INV in FFlags ) then Exit;

  iResist := 0;
  if aDamageType <> Damage_IgnoreArmor then
  begin
    case aDamageType of
      Damage_Acid        : iResist := getTotalResistance( 'acid', aTarget );
      Damage_Fire        : iResist := getTotalResistance( 'fire', aTarget );
      Damage_Cold        : iResist := getTotalResistance( 'cold', aTarget );
      Damage_Poison      : iResist := getTotalResistance( 'poison', aTarget );
      Damage_Sharpnel    : iResist := getTotalResistance( 'shrapnel', aTarget );
      Damage_Plasma,
      Damage_SPlasma     : iResist := getTotalResistance( 'plasma', aTarget );
      Damage_Bullet      : iResist := getTotalResistance( 'bullet', aTarget );
      Damage_Melee       : iResist := getTotalResistance( 'melee', aTarget );
      Damage_Pierce      : iResist := getTotalResistance( 'pierce', aTarget );
    else iResist := 0;
    end;
    if iResist >= 100 
      then aDamage := 0
      else if iResist <> 0 then
        aDamage := Max( Round( aDamage * ( (100-iResist) / 100 ) ), 1 );
  end;

  if iResist < 100 then
  begin
    if isPlayer then
    begin
      if ( aTarget = Target_Torso ) and ( aDamage > 4 ) then
        PlaySound( 'pain', aDelay )
    end
    else PlaySound( 'hit', aDelay );
  end;

  iArmor := nil;
  iSlot := efWeapon;
  case aTarget of
    Target_Torso    : iSlot := efTorso;
    Target_Feet     : iSlot := efBoots;
  end;
  if iSlot <> efWeapon then iArmor := Inv.Slot[ iSlot ];

  iArmorValue := FArmor;
  if Inv.Slot[ efWeapon ] <> nil then
     iArmorValue += Inv.Slot[ efWeapon ].Armor;

  if iArmor <> nil then
  begin
    iProtection := iArmor.GetProtection;
    iArmorValue += iProtection;

    iArmorDamage := Max( aDamage - iProtection , 1 );
    if (aDamageType = Damage_Acid) and (iResist < 100) then iArmorDamage *= 2;
    if iArmor.Flags[ IF_NODURABILITY ] then iArmorDamage := 0;
    iOldDurability := iArmor.Durability;
    iArmor.Durability := Max( 0, iArmor.Durability - iArmorDamage );

    if iArmorDamage > 0 then iArmor.CallHook( Hook_OnReceiveDamage, [ aDamage, aSource, iActive ] );

    if (iOldDurability > 0) and iArmor.Flags[ IF_SHIELD ] then 
    begin
      CallHook( Hook_OnAttacked, [ iActive, aSource ] );
      Exit;
    end;

    if (iArmor.Durability = 0) and (not iArmor.Flags[ IF_NODESTROY ]) then
    begin
      if IsPlayer then
        if aTarget = Target_Torso then iLevel.Presentation.Msg('Your '+iArmor.Name+' is completely destroyed!')
                                  else iLevel.Presentation.Msg('Your '+iArmor.Name+' are completely destroyed!');
      iArmor.Discard;
    end
    else if IsPlayer and ( iProtection <> iArmor.GetProtection ) then
      if aTarget = Target_Torso then iLevel.Presentation.Msg('Your '+iArmor.Name+' is damaged!')
                                else iLevel.Presentation.Msg('Your '+iArmor.Name+' are damaged!');

  end;
  if iResist >= 100 then Exit;

  if aDamageType = DAMAGE_SHARPNEL then iArmorValue := iArmorValue * 2;
  if aDamageType = DAMAGE_PLASMA   then iArmorValue := iArmorValue div 2;
  if aDamageType = DAMAGE_PIERCE   then iArmorValue := iArmorValue div 2;
  if aDamageType = DAMAGE_SPLASMA  then iArmorValue := iArmorValue div 3;


  if aDamageType <> Damage_IgnoreArmor then
  begin
    if (BF_HARDY in FFlags) and (aDamage <= iArmorValue) and (iGameRNG.RLongInt( 2 ) = 1) then Exit;
    aDamage := Max( 1, aDamage - iArmorValue );
  end;

  // Damage callbacks may have discarded the attacker or the source.
  if ( iActive <> nil ) and iActive.Dead then iActive := nil;
  if ( aSource <> nil ) and aSource.Dead then aSource := nil;
  if aDamage > 2 then
  begin
    if iActive <> nil then
      iDirection.Create( iActive.FPosition, FPosition )
    else iDirection.code := 5;
    if not ( BF_NOBLEED in FFlags ) then
      iLevel.Blood( FPosition, iDirection, aDamage div 7, not IsPlayer, aDelay );
  end;

  case aDamageType of
    Damage_Fire    : iOverKillValue := FHPMax + FHPMax div 2;
    Damage_Acid    : iOverKillValue := FHPMax * 2;
    Damage_Plasma  : iOverKillValue := FHPMax * 2;
    Damage_Pierce  : iOverKillValue := FHPMax * 2;
    Damage_SPlasma : iOverKillValue := FHPMax;
  else
    iOverKillValue := FHPMax * 4;
  end;

  iGibMul := 1.0;
  if iActive <> nil then
    iGibMul := iActive.GetBonusMul( Hook_getGibMul, [ aSource, Byte(aDamageType), iMeleeAttack ] );
  if aSource <> nil then
    iGibMul := iGibMul * aSource.GetBonusMul( Hook_getGibMul, [ iActive, Byte(aDamageType), iMeleeAttack ] );
  iForceOverkill := iGibMul >= 10.0;
  if (not iForceOverkill) and (iGibMul > 1.0) then
    iOverKillValue := Max( 1, Round( iOverKillValue / iGibMul ) );

  if IsPlayer then
  begin
    TPlayer( Self ).Statistics.OnDamage( Self, aDamage );
    if ( aTarget = Target_Feet )
      then iLevel.Presentation.PulseBlood( 1.0 )
      else
      begin
        if aDamage > (FHPMax div 5) then
          iLevel.Presentation.PulseBlood( Clampf( 4.0 * ( aDamage / FHPMax ), 0.5, 2.0 ) );
      end;
  end;

  FHP := Max( FHP - aDamage, 0 );
  if FHP <= 0
    then Kill( Min( aDamage div 2, 15), (aDamage >= iOverKillValue) or iForceOverkill, iActive, aSource, aDelay, True )
    else begin
      CallHook( Hook_OnAttacked, [ iActive, aSource ] );
      // A window overlapping or touching the current one extends it.
      iLevel.Presentation.PainWindow( aDelay, iPainFrom, iPainUntil );
      if FOverlayUntil < iPainFrom
        then FOverlayFrom := iPainFrom
        else FOverlayFrom := Min( FOverlayFrom, iPainFrom );
      FOverlayUntil := Max( FOverlayUntil, iPainUntil );
      // Survivors report HP damage after resolution, with no continuation.
      CallHook( Hook_OnDamageReceived, [ aDamage, aSource, iActive, Byte( aDamageType ) ] );
    end;
end;

function TBeing.isEyeContact( aBeing : TBeing ) : Boolean;
begin
  if aBeing = nil then Exit( False );
  if IsPlayer then Exit( aBeing.isVisible );
  if Distance( FPosition, aBeing.Position ) > Vision then Exit( False );
  Exit( TLevel(Parent).isEyeContact( Self, aBeing ) );
end;

function TBeing.calculateToHit( aBeing : TBeing ) : Integer;
var iWeapon : TItem;
    iToHit  : Integer;
begin
  if aBeing = nil then Exit( 0 );
  iWeapon := FInv.Slot[ efWeapon ];
  if (iWeapon = nil) or (iWeapon.isMelee) then
  begin
    if Distance( FPosition, aBeing.Position ) > 1 then Exit( 0 );
    if isAutoHit( iWeapon, True ) then Exit( 100 );
    iToHit := getToHit( iWeapon, False, True ) - aBeing.GetBonus( Hook_getDefenceBonus, [True] );
    Exit( toHitToChance( 12 + iToHit ) );
  end;

  if iWeapon.Flags[ IF_SHOTGUN ]
   or iWeapon.Flags[ IF_INSTANTHIT ]
   or iWeapon.Flags[ IF_EXACTHIT ]
   or iWeapon.Flags[ IF_AUTOHIT ]
   or ( BF_AUTOHIT in FFlags ) then Exit( 100 );

  iToHit := getToHit( iWeapon, False, False );
  iToHit -= aBeing.GetBonus( Hook_getDefenceBonus, [False] );
  if not iWeapon.Flags[ IF_FARHIT ] then
    iToHit -= Distance( FPosition, aBeing.Position ) div 3;

  Result := toHitToChance( 10 + iToHit );

  if ( ( not isEyeContact( aBeing ) ) or ( BF_BLINDFIRE in FFlags ) ) and ( not iWeapon.Flags[ IF_UNSEENHIT ] ) then
    Result := Result div 2;
end;

function TBeing.SendMissile( aTarget : TCoord2D; aItem : TItem; aAltFire : Boolean; aSequence : DWord; aShotCount : Integer ) : Boolean;
var iGameRNG    : TRNG;
    iDirection  : TDirection;
    iMisslePath : TAssistedRay;
    iOldCoord   : TCoord2D;
    iTarget     : TCoord2D;
    iSource     : TCoord2D;
    iCoord      : TCoord2D;
    iColor      : Byte;
    iBaseToHit  : Integer;
    iToHit      : Integer;
    iDamage     : Integer;
    iBeing      : TBeing;
    iAimedBeing : TBeing;
    iMaxRange   : Byte;
    iRoll       : TDiceRoll;
    iRadius     : Byte;
    iIsHit      : Boolean;
    iRunDamage  : Boolean;
    iDodged     : Boolean;
    iFireDesc   : Ansistring;
    iSprite     : TSprite;
    iDuration   : DWord;
    iMarkSeq    : DWord;
    iSteps      : DWord;
    iDelay      : DWord;
    iSound      : DWord;
    iHit        : Boolean;
    iLevel      : TLevel;
    iHookDelay  : Integer;
    iStart      : TCoord2D;
    iDamageMod  : Integer;
    iDamageMul  : Single;
    iMaxDamage  : Boolean;
    iCover      : TLuaEntityNode;
    iCoverValue : Integer;
    iExplosion  : TExplosionData;
    iWall       : TCoord2D;
    iWallHit    : Boolean;
    iWallDamage : Integer;
    iDirectHit  : Boolean;

  // Delay at which the missile reaches the current cell of its path, as its
  // animation shows it. Rays and instant hits arrive when fired.
  function ImpactDelay : Integer;
  begin
    if aItem.Flags[ IF_RAYGUN ] then Exit( aSequence );
    Exit( aSequence + ( iSource - iMisslePath.Current ).LargerLength * iDelay );
  end;

begin
  if not TLevel( Parent ).IsActive then Exit( False );
  if aItem = nil then Exit( False );
  if not aItem.isWeapon then Exit( False );
  if FHP <= 0 then Exit( False );

  iLevel     := TLevel(Parent);
  iGameRNG   := iLevel.GameRNG;
  iDodged    := False;
  iWallHit   := False;
  iDirectHit := False;
  iBeing := nil;
  if iLevel.isProperCoord( aTarget ) then
    iBeing := iLevel.Being[ aTarget ];
  iAimedBeing := iBeing;
  if iBeing <> nil then
    if iGameRNG.RLongInt( 100 ) <= getStrayChance( iBeing, aItem ) then
    begin
      if iBeing.FLastPos.X = 1 then iBeing.FLastPos := iBeing.FPosition;
      aTarget := iBeing.FLastPos;
      iDodged := iBeing.IsPlayer;
    end;
      
  case aItem.MisColor of
    MULTIYELLOW : case iLevel.Presentation.VisualRNG.RLongInt( 3 ) of 0 : iColor := LightGreen; 1 : iColor := White;  2 : iColor := Yellow; end;
    MULTIBLUE   : case iLevel.Presentation.VisualRNG.RLongInt( 3 ) of 0 : iColor := LightBlue;  1 : iColor := White;  2 : iColor := Blue;   end;
  else
    iColor := aItem.MisColor;
  end;
  iDelay := aItem.MisDelay;

  iMaxRange := Max( 30, aItem.Range );

  iBaseToHit := getToHit( aItem, aAltFire, False );
  if aItem.Flags[ IF_SPREAD ] then iBaseToHit += 10;

  iTarget := aTarget;
  iSource := FPosition;
  
  if aItem.Flags[ IF_INSTANTHIT ] then
      iSource := iTarget;

  iMisslePath.Init( iLevel, iSource, aTarget, iMaxRange, Vision, GetVisionMap );

  iMaxDamage := (BF_MAXDAMAGE in FFlags) 
             or CallHookCan( Hook_OnCanMaxDamage, [ aItem, aAltFire ] )
             or aItem.CallHookCan( Hook_OnCanMaxDamage, [ aAltFire, iBeing ] );
  if iMaxDamage then
    iDamage := aItem.maxDamage
  else
    iDamage := aItem.rollDamage( iGameRNG );

  iDamageMod := getToDam( aItem, aAltFire, False );
  iDamageMul := GetBonusMul( Hook_getDamageMul, [ aItem, False, aAltFire, iBeing ] )
              * aItem.GetBonusMul( Hook_getDamageMul, [ False, aAltFire, iBeing ] );
  iDamage    += iDamageMod;
  iDamage    := Floor( iDamage * iDamageMul );

  iSteps := 0;
  iHit   := aItem.Flags[ IF_EXACTHIT ];
  iIsHit := aItem.Flags[ IF_EXACTHIT ];
  iStart := iMisslePath.Current;

  iRadius := aItem.Radius;
  if ( BF_FIREANGEL in FFlags ) and ( not ( aItem.Hooks[ Hook_OnHitBeing ] ) ) then
    iRadius += 1;

  repeat
    iOldCoord := iMisslePath.Current;
    if not aItem.Flags[ IF_INSTANTHIT ] then
      iMisslePath.Next;
    iCoord := iMisslePath.Current;
    iSteps := Distance (iStart.x, iStart.y, iCoord.x, iCoord.y);

    if ( not aItem.Flags[ IF_INSTANTHIT ] )
      and iMisslePath.Done
      and ( iCoord = iOldCoord ) then Break;

    if not iLevel.isProperCoord( iCoord ) then Break;

    if not iLevel.isShotPassable( iCoord ) then
    begin
      iCoverValue := 10;
      if ( iCoord <> iTarget ) and ( not iLevel.cellFlagSet( iCoord, CF_BLOCKSHOT ) ) then
      begin
        iCoverValue := 0;
        iCover      := iLevel.GetItem( iCoord );
        if ( iCover <> nil ) then
        begin
          if not aItem.Flags[ IF_LOB ] then
          begin
            if iCover.Flags[ IF_LIGHTCOVER ] then iCoverValue := 3;
            if iCover.Flags[ IF_HARDCOVER ]  then iCoverValue := 7;
          end;
          if iCover.Flags[ IF_BLOCKSHOT ] then iCoverValue := 10;
        end;
      end;

      if ( iCoverValue >= 10 ) or ( iGameRNG.RLongInt( 10 ) < iCoverValue ) then
      begin
        if iDodged then iLevel.Presentation.Msg('You dodge!');

        iWall    := iCoord;
        iWallHit := True;
        if aItem.Flags[ IF_DESTRUCTIVE ]
          then iWallDamage := iDamage * 2
          else iWallDamage := iDamage;
        // An explosive missile damages the wall after its explosion, so that
        // the blast cannot pass through a hole the missile itself made.
        if iRadius = 0 then
          iLevel.DamageTile( iWall, iWallDamage, aItem.DamageType, ImpactDelay );

        if iLevel.isVisible( iCoord ) then
          iLevel.Presentation.Msg('Boom!');
        iCoord := iOldCoord;
        iHit   := True;
        Break;
      end;
    end;

    if iLevel.Being[ iCoord ] <> nil then
    begin
      iBeing := iLevel.Being[ iCoord ];
      if iBeing = iAimedBeing then
        iDodged := False;

      iToHit := iBaseToHit;
      if aItem.Flags[ IF_LOB ] and ( iCoord <> iTarget ) then iToHit := -iToHit;
      iToHit -= iBeing.GetBonus( Hook_getDefenceBonus, [False] );

      if aItem.Flags[ IF_FARHIT ]
        then iIsHit := Roll( iGameRNG, 10 + iToHit ) >= 0
        else iIsHit := Roll( iGameRNG, 10 - (distance(FPosition, iCoord ) div 3 ) + iToHit ) >= 0;

      if ( BF_AUTOHIT in FFlags ) or aItem.Flags[ IF_AUTOHIT ] then 
        iIsHit := True;

      if iIsHit and ( ( not isEyeContact( iBeing ) ) or ( BF_BLINDFIRE in FFlags ) ) and ( not aItem.Flags[ IF_UNSEENHIT ] ) then
        iIsHit := (iGameRNG.RLongInt( 10 ) > 4);

      if iIsHit and ( iBeing <> iAimedBeing ) then
        if ( isPlayer and iBeing.Flags[ BF_FRIENDLY ] ) or
          ( Flags[ BF_FRIENDLY ] and iBeing.IsPlayer ) then
           if iGameRNG.RLongInt( 3 ) > 0 then
             iIsHit := False;

      if iIsHit then
      begin
        if iDodged and not ( iLevel.Being[ iCoord ] is TPlayer ) then
          iLevel.Presentation.Msg('You dodge!');
        if iLevel.isVisible( iCoord ) then
            if iBeing.IsPlayer then
            begin
              iFireDesc := FContext.Lua.Get(['items',aItem.NID,'hitdesc'], '');
              if iFireDesc = '' then iFireDesc := 'You are hit!';
              iLevel.Presentation.Msg( Capitalized( iFireDesc ) );
            end
            else iLevel.Presentation.Msg('The missile hits '+iBeing.GetName(true)+'.');

        if iRadius = 0 then
        begin
          if ( not aItem.Flags[ IF_PIERCEHIT ] ) and ( aItem.Knockback > 0 ) then
          begin
            iDirection.CreateSmooth( Self.FPosition, iCoord );
            iBeing.KnockBack( iDirection, iDamage / aItem.Knockback, ImpactDelay );
          end;
          iRunDamage := True;
          if aItem.Hooks[ Hook_OnHitBeing ] then
          begin
            iHookDelay := iLevel.HookDelay;
            iLevel.HookDelay := ImpactDelay;
            iRunDamage := aItem.CallHookCheck(Hook_OnHitBeing,[Self,iBeing]);
            iLevel.HookDelay := iHookDelay;
          end;
          if iRunDamage then
            iBeing.ApplyDamage( iDamage, Target_Torso, aItem.DamageType, aItem, ImpactDelay );
        end;

        if aItem.Dead or Dead then
        begin
          vdebug.Log( LOGWARN, 'Item/Self destroyed during SendMissile!');
          Exit( False );
        end;

        if not aItem.Flags[ IF_PIERCEHIT ] then
        begin
          aTarget    := iCoord;
          iHit       := True;
          iDirectHit := True;
          Break;
        end;
      end;
    end;
    
    if aItem.Flags[ IF_EXACTHIT ] and ( iCoord = iTarget ) then
      Break;

    // the isVisible check is only needed due to possibility of out of vision TIsaacRay
    if isPlayer and iMisslePath.Done and iLevel.isVisible( iCoord ) then Break;

    if ( iSteps >= iMaxRange ) or aItem.Flags[ IF_INSTANTHIT ] then
    begin
      if iDodged then iLevel.Presentation.Msg('You dodge!');
      break;
    end;

    if aItem.Dead then
    begin
      vdebug.Log( LOGWARN, 'Item destroyed during SendMissile!');
      Exit( False );
    end;
  until false;

  if aItem.Dead or Dead then
  begin
    vdebug.Log( LOGWARN, 'Item/Self destroyed during SendMissile!');
    Exit( False );
  end;

  if ( not aItem.Flags[ IF_SERIESSOUND ] ) or ( aShotCount = 0 ) then
  begin
    // A thrown melee weapon has no throw sound unless one is defined; its fire
    // sound is the swing. A natural weapon checks its owner before the weapon's
    // shared sound_id, so per-being entries override the shared ones.
    if aItem.isMelee then
      iSound := iLevel.Presentation.ResolveSoundID([aItem.ID+'.throw',aItem.SoundID+'.throw','throw'])
    else if aItem.IType = ITEMTYPE_NRANGED then
      iSound := iLevel.Presentation.ResolveSoundID([aItem.ID+'.fire',FID+'.fire',aItem.SoundID+'.fire','fire'])
    else
      iSound := iLevel.Presentation.ResolveSoundID([aItem.ID+'.fire',aItem.SoundID+'.fire','fire']);
    if iSound <> 0 then
      iLevel.Presentation.addSoundAnimation( aSequence, iSource, iSound );
  end;

  iSprite := aItem.MisSprite;

  if not aItem.Flags[ IF_INSTANTHIT ] then
  begin
    if aItem.Flags[ IF_RAYGUN ]
      then iDuration := iDelay
      else iDuration := (iSource - iMisslePath.Current).LargerLength * iDelay;
    iMarkSeq := ImpactDelay;
    iLevel.Presentation.addMissileAnimation( iDuration, aSequence,iSource,iMisslePath.Current,iColor,aItem.MisASCII,iDelay,iSprite,aItem.Flags[ IF_RAYGUN ],aItem.MissTrail);
    if iHit then
    begin
      if iLevel.isVisible( iMisslePath.Current ) then
        iLevel.Presentation.addSoundAnimation( iMarkSeq, iMisslePath.Current, iLevel.Presentation.ResolveSoundID([Iif( iIsHit, 'flesh_bullet_hit', 'concrete_bullet_hit' )]) );
      iLevel.Presentation.addMarkAnimation(199, iMarkSeq, iMisslePath.Current, aItem.HitSprite, Iif( iIsHit, LightRed, LightGray ), '*' );
    end;
  end;

  if aItem.Flags[ IF_THROWDROP ] then
  try
    iLevel.DropItem( aItem, iCoord, False, True )
  except
    aItem.Discard;
  end;

  if iRadius <> 0 then
  begin
    iRoll.Init(aItem.Damage_Dice, aItem.Damage_Sides, aItem.Damage_Add + iDamageMod );

    if iMaxDamage then
      iRoll.Init( 0,0, iRoll.Max );

    iExplosion            := aItem.Explosion;
    iExplosion.Range      := iRadius;
    if iLevel.Presentation.ResolveSoundID( [ aItem.ID+'.explode' ] ) > 0 then
      iExplosion.SoundID := aItem.ID
    else if ( aItem.IType = ITEMTYPE_NRANGED ) and ( iLevel.Presentation.ResolveSoundID( [ FID+'.explode' ] ) > 0 ) then
      iExplosion.SoundID := FID
    else
      iExplosion.SoundID := Iif( aItem.SoundID <> '', aItem.SoundID, 'explode' );
    iExplosion.Damage     := iRoll;
    iExplosion.DamageType := aItem.DamageType;
    // Stepped back from a wall, the blast pushes away from it, not into it.
    if iWallHit
      then iDirection.CreateSmooth( iWall, iCoord )
      else iDirection.CreateSmooth( FPosition, iCoord );
    iLevel.Explosion( ImpactDelay, iCoord, iExplosion, aItem, iDirection, iDirectHit, iDamageMul );
    if iWallHit then
      iLevel.DamageTile( iWall, iWallDamage, aItem.DamageType, ImpactDelay );
  end;
  if iDodged then TPlayer( iAimedBeing ).LastTurnDodge := True;
  Exit( not Dead );
end;

procedure TBeing.BloodFloor;
var iLevel : TLevel;
begin
  if BF_FLY in FFlags then Exit;
  iLevel := TLevel( Parent );
  if iLevel.cellFlagSet( FPosition, CF_VBLOODY ) then
  begin
    FBloodBoots := Min( FBloodBoots + 1, 6 );
    Exit;
  end;
  if iLevel.LightFlag[ FPosition, LFBLOOD ] then Exit;
  if FBloodBoots > 0 then Dec( FBloodBoots );
  if FBloodBoots = 0 then Exit;
  iLevel.Blood( FPosition );
  iLevel.Presentation.BloodDecal( FPosition, NewDirection( 0 ), iLevel.Presentation.VisualRNG.RLongInt( 1, 2 ), 0.4, 0 );
end;

procedure TBeing.Knockback( aDir : TDirection; aStrength : Single; aDelay : Integer );
var iKnock     : TCoord2D;
    iLevel     : TLevel;
    iStrength  : Integer;
    iBlockFlag : Byte;
    iHookDelay : Integer;
begin
  if Dead                    then Exit;
  iLevel := TLevel(Parent);
  if aStrength <= 0.0         then Exit;
  if aDir.code = 0            then Exit;
  if BF_KNOCKIMMUNE in FFlags then Exit;

  iKnock     := FPosition + aDir;
  aStrength  *= getKnockMod / 100.0;
  iStrength  := Floor( aStrength ) - GetBonus( Hook_getBodyBonus, [] );
  if iStrength <= 0 then Exit;

  if BF_FLY in FFlags
    then iBlockFlag := EF_NOBLOCKFLY
    else iBlockFlag := EF_NOBLOCK;
  if not iLevel.isEmpty( iKnock, [EF_NOBEINGS,iBlockFlag] ) then Exit;
  iKnock := FPosition;
  while iStrength > 0 do
  begin
    if not iLevel.isEmpty(iKnock + aDir, [EF_NOBEINGS,iBlockFlag] ) then Break;
    iKnock += aDir;
    Dec(iStrength);
  end;

  if iLevel.isEmpty(iKnock,[EF_NOBEINGS,iBlockFlag]) then
  begin
    if isPlayer then
      iLevel.Presentation.addScreenMoveAnimation( 100, iKnock, aDelay );
    if iLevel.AnimationVisible( FPosition, Self ) or iLevel.AnimationVisible( iKnock, Self ) then
      iLevel.Presentation.addMoveAnimation( 100, aDelay, Self, Position, iKnock, True, True );
    if isPlayer then
      iLevel.Presentation.addScreenShakeAnimation( 400, aDelay, Clampf( iStrength * 1.0, 2.0, 10.0 ) );
    iHookDelay := iLevel.HookDelay;
    iLevel.HookDelay := aDelay;
    Displace( iKnock );
    HandlePostDisplace;
    iLevel.HookDelay := iHookDelay;
  end;
end;

function TBeing.getMoveCost: LongInt;
var iModifier  : Single;
    iMoveBonus : Integer;
    iSlot      : TEqSlot;
begin
  iModifier := FTimes.Move/100.0;
  for iSlot in TEqSlot do
    if Inv.Slot[iSlot] <> nil then
      with Inv.Slot[iSlot] do
        if MoveMod <> 0 then
          iModifier *= (100-MoveMod)/100.0;
  iMoveBonus := GetBonus( Hook_getMoveBonus, [] );
  if iMoveBonus <> 0 then iModifier *= (100-iMoveBonus)/100.0;
  if not ( BF_FLY in FFlags ) then
    with TLevel(Parent).Data.Cells[ TLevel(Parent).getCell(FPosition) ] do
      iModifier *= MoveCost;
  getMoveCost := Round( ActionCostMove * iModifier );
end;

function TBeing.getFireCost( aAltFire : Boolean; aIsMelee : Boolean; aWeaponOverride : TItem = nil ) : LongInt;
var iModifier : Single;
    iBonus    : Integer;
    iWeapon   : TItem;
  function getWeaponFireCost( aWeapon : TItem ) : LongInt;
  begin
    if aIsMelee and ( aWeapon <> nil ) and ( not aWeapon.isMelee ) then aWeapon := nil;
    iModifier := 10;
    if aWeapon <> nil then iModifier := aWeapon.UseTime;
    iModifier *= FTimes.Fire/1000.0;
    iBonus    := GetBonus( Hook_getFireCostBonus, [ aWeapon, aIsMelee, aAltFire ] );
    if iBonus <> 0 then iModifier *= Max( (100.0-iBonus)/100, 0.1 );
    if iModifier < 0.1 then iModifier := 0.1;
    iModifier *= GetBonusMul( Hook_getFireCostMul, [ aWeapon, aIsMelee, aAltFire ] );
    if aWeapon <> nil then iModifier *= aWeapon.GetBonusMul( Hook_getFireCostMul, [ aIsMelee, aAltFire ] );
    getWeaponFireCost := Round( ActionCostFire*iModifier );
  end;
begin
  if aWeaponOverride <> nil then Exit( getWeaponFireCost( aWeaponOverride ) );
  iWeapon := Inv.Slot[ efWeapon ];
  if ( iWeapon <> nil ) then
    if ( aIsMelee and canDualWieldMelee ) or ( (not aIsMelee) and canDualWield and (Inv.Slot[ efWeapon2 ].Ammo > 0) ) then
       Exit( ( getWeaponFireCost( iWeapon ) + getWeaponFireCost( Inv.Slot[ efWeapon2 ] ) ) div 2 );
  Exit( getWeaponFireCost( iWeapon ) );
end;

function TBeing.getReloadCost( aItem : TItem ) : LongInt;
var iModifier : Real;
begin
  if (aItem = nil) or (aItem.isMelee) then Exit(1000);
  iModifier := aItem.ReloadTime/10.0;
  iModifier *= FTimes.Reload/100.0;
  iModifier *= GetBonusMul( Hook_getReloadCostMul, [ aItem ] ) * aItem.GetBonusMul( Hook_getReloadCostMul, [] );

  getReloadCost := Round(ActionCostReload*iModifier);
end;

function TBeing.getUseCost( aItem : TItem ) : LongInt;
begin
  getUseCost := 10;
  if aItem <> nil then getUseCost := aItem.UseTime;
  getUseCost := FTimes.Use * getUseCost;
end;

function TBeing.getWearCost( aItem : TItem ) : LongInt;
begin
  getWearCost := 10;
  if aItem <> nil then getWearCost := aItem.SwapTime;
  getWearCost := FTimes.Wear * getWearCost;
end;

function TBeing.getDodgeMod : LongInt;
var iSlot : TEqSlot;
begin
  Result := GetBonus( Hook_getDodgeBonus, [] );
  for iSlot in TEqSlot do
    if Inv.Slot[iSlot] <> nil then
      Result += Inv.Slot[iSlot].DodgeMod;
end;

function TBeing.getKnockMod : LongInt;
var iModifier : Real;
    iSlot     : TEqSlot;
begin
  iModifier := 100;
  for iSlot in TEqSlot do
    if Inv.Slot[iSlot] <> nil then
      with Inv.Slot[iSlot] do
        if KnockMod <> 0 then
          iModifier *= (100 + KnockMod) / 100.0 ;
  getKnockMod := Round(iModifier) ;
end;

function TBeing.canDualWield : boolean;
begin
  if ( Inv.Slot[efWeapon] <> nil ) and ( Inv.Slot[efWeapon2] <> nil ) and ( Inv.Slot[ efWeapon2 ].isWeapon ) then
    Exit( CallHookCan( Hook_OnCanDualWield, [ Inv.Slot[efWeapon], Inv.Slot[efWeapon2] ] ) );
  Exit( False );
end;

function TBeing.canDualWieldMelee: boolean;
begin
  if ( Inv.Slot[efWeapon] <> nil ) and ( Inv.Slot[efWeapon2] <> nil ) and ( Inv.Slot[ efWeapon ].isMelee ) and ( Inv.Slot[ efWeapon2 ].isMelee ) then
    Exit( CallHookCan( Hook_OnCanDualWield, [ Inv.Slot[efWeapon], Inv.Slot[efWeapon2] ] ) );
  Exit( False );
end;

function TBeing.canPackReload : Boolean;
var Weapon, Pack : TItem;
begin
  Weapon := FInv.Slot[ efWeapon ];
  Pack   := FInv.Slot[ efWeapon2 ];
  Exit( ( Weapon <> nil ) and ( Weapon.isRanged )
    and ( Pack <> nil )   and ( Pack.isAmmoPack )
    and ( Pack.AmmoID = Weapon.AmmoID) );
end;

function TBeing.getToHit(aItem : TItem; aAltFire : Boolean; aIsMelee : Boolean) : Integer;
begin
  getToHit := FAccuracy + GetBonus( Hook_getToHitBonus,  [ aItem, aIsMelee, aAltFire ] );
  if aItem <> nil then
  begin
    if ( aItem.isMelee = aIsMelee ) then
    begin
      getToHit += aItem.Acc;
      getToHit += aItem.GetBonus( Hook_getToHitBonus, [ aIsMelee, aAltFire ] );
    end;
  end;
  if not isPlayer then
    getToHit += TLevel(Parent).AccuracyBonus;
end;

function TBeing.isAutoHit( aItem : TItem; aIsMelee : Boolean ) : Boolean;
begin
  if BF_AUTOHIT in FFlags then Exit( True );
  if aIsMelee and ( BF_MELEEAUTOHIT in FFlags ) then Exit( True );
  Exit( ( aItem <> nil ) and ( aItem.isMelee = aIsMelee ) and aItem.Flags[ IF_AUTOHIT ] );
end;

function TBeing.getToDam(aItem : TItem; aAltFire : Boolean; aIsMelee : Boolean) : Integer;
begin
  getToDam := GetBonus( Hook_getDamageBonus, [ aItem, aIsMelee, aAltFire ] );
  if aItem <> nil then getToDam += aItem.GetBonus( Hook_getDamageBonus, [ aIsMelee, aAltFire ] );
end;

destructor TBeing.Destroy;
begin
  FreeAndNil( FInv );
  FreeAndNil( FPath );
  inherited Destroy;
end;

{ IBeingAI }

function TBeing.MoveCost(const Start, Stop: TCoord2D): Single;
var iDiff     : TCoord2D;
    iStopCell : TCell;
    iStopID   : Byte;
  function isHazard( aID : Byte ) : Boolean;
  begin
    if isPlayer and ( CellHook_OnHazardQuery in TLevel(Parent).Data.Cells[ aID ].Hooks ) then
    begin
      if aID in FPathHazards then Exit( True );
      if aID in FPathClear   then Exit( False );
      if TLevel(Parent).CallHook( CellHook_OnHazardQuery, aID, Self )
        then begin Include( FPathHazards, aID ); Exit( True ); end
        else begin Include( FPathClear, aID );   Exit( False ); end
    end
    else Exit( CF_HAZARD in TLevel(Parent).Data.Cells[ aID ].Flags );
  end;

begin
  iDiff := Start - Stop;
  if iDiff.x * iDiff.y = 0
     then MoveCost := 1.0
     else MoveCost := 1.3;

  if TLevel(Parent).Being[ Stop ] <> nil then MoveCost := MoveCost * 5;

  iStopID   := TLevel(Parent).getCell(Stop);
  iStopCell := TLevel(Parent).Data.Cells[ iStopID ];
  if not ( BF_FLY in FFlags ) then MoveCost := MoveCost * iStopCell.MoveCost;
  if BF_ENVIROSAFE in FFlags then Exit;
  if isHazard( iStopID ) then
  begin
    if FHp = FHpMax then Exit( 30 * MoveCost );
    if isHazard( TLevel(Parent).getCell(Start) ) then Exit( 3 * MoveCost );
    Exit( 5 * MoveCost );
  end;
end;

function TBeing.CostEstimate(const Start, Stop: TCoord2D): Single;
begin
  Exit( RealDistance(Start,Stop) )
end;

function TBeing.passableCoord( const aCoord : TCoord2D ): boolean;
var iItem : TItem;
    iBlockFlag : Byte;
begin
  if not TLevel(Parent).isProperCoord( aCoord ) then Exit( False );
  if BF_FLY in FFlags
    then iBlockFlag := CF_BLOCKFLY
    else iBlockFlag := CF_BLOCKMOVE;
  with TLevel(Parent).Data.Cells[ TLevel(Parent).getCell( aCoord ) ] do
  begin
    if (not isPlayer) and (CF_HAZARD in Flags) and (not ((BF_ENVIROSAFE in FFlags) or (BF_CHARGE in FFlags))) then Exit( False );
    iItem := TLevel(Parent).Item[ aCoord ];
    if Assigned( iItem ) and ( iItem.Flags[ IF_BLOCKMOVE ] ) then Exit( False );
    if (not ( iBlockFlag in Flags )) then Exit( True );
    if (BF_OPENDOORS in FFlags) and ( CF_OPENABLE in Flags ) then Exit( True );
  end;
  Exit( False );
end;

function lua_being_kill(L: Plua_State): Integer; cdecl;
var State       : TLuaGameStack;
    Being       : TBeing;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  Being.Kill( 15, State.ToBoolean( 2 ), nil, nil, TLevel( Being.Parent ).HookDelay, False );
  Result := 0;
end;

function lua_being_get_name(L: Plua_State): Integer; cdecl;
var State       : TLuaGameStack;
    Being       : TBeing;
    Res         : AnsiString;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  Res := Being.getName(State.ToBoolean( 2 ));
  if State.ToBoolean( 3 ) then Res := Capitalized(Res);
  State.Push( Res );
  Result := 1;
end;

function lua_being_resurrect( L: Plua_State ): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iState.Push( iBeing.Resurrect( iState.ToInteger(2) ) );
  Result := 1;
end;

function lua_being_apply_damage( L : Plua_State ) : Integer; cdecl;
var iState            : TLuaGameStack;
    iBeing            : TBeing;
    iPlayer           : TPlayer;
    iSource           : TItem;
    iKilledBy         : AnsiString;
    iPreviousKilledBy : AnsiString;
    iPreviousMelee    : Boolean;
begin
  iState.Init( L );
  iBeing := iState.ToObject( 1 ) as TBeing;
  iSource := iState.ToObjectOrNil( 5 ) as TItem;
  iKilledBy := '';
  if iState.IsString( 5 ) then
  begin
    iPlayer := TLevel( iBeing.Parent ).Player;
    if not iPlayer.Dying then
    begin
      iKilledBy := iState.ToString( 5 );
      if iKilledBy <> '' then
      begin
        iPreviousKilledBy := iPlayer.KilledBy;
        iPreviousMelee    := iPlayer.KilledMelee;
        iPlayer.SetKilledBy( iKilledBy, False );
      end;
    end;
  end;
  iBeing.ApplyDamage( iState.ToInteger( 2 ), TBodyTarget( iState.ToInteger( 3 ) ), TDamageType( iState.ToInteger( 4, Byte( Damage_Bullet ) ) ), iSource, TLevel( iBeing.Parent ).HookDelay );
  if ( iKilledBy <> '' ) and ( not iPlayer.Dying ) then
    iPlayer.SetKilledBy( iPreviousKilledBy, iPreviousMelee );
  Result := 0;
end;

function lua_being_get_eq_item(L: Plua_State): Integer; cdecl;
var State   : TLuaGameStack;
    Being   : TBeing;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  State.Push( Being.Inv.Slot[TEqSlot(State.ToInteger( 2 ))] );
  Result := 1;
end;

function lua_being_set_eq_item(L: Plua_State): Integer; cdecl;
var State   : TLuaGameStack;
    Being   : TBeing;
    slot    : TEqSlot;
    Item    : TItem;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  slot  := TEqSlot(State.ToInteger( 2 ));
  Item  := State.ToObjectOrNil(3) as TItem;

  if (Being.Inv.Slot[slot] <> nil) and (Being.Inv.Slot[slot] <> Item) then
    Being.Inv.Slot[slot].Discard;

  if item <> nil then
    if not (Item.IType in ItemEqFilters[slot]) then
      State.Error('Being.seteqitem has wrong item for given slot!'+IntToStr(LongInt(Item.IType))+','+IntToStr(LongInt(Slot)));

  Being.Inv.setSlot(slot,Item);
  Result := 0;
end;

function lua_being_add_inv_item(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
    iItem   : TItem;
    iAmount : Integer;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iItem  := iState.ToObject(2) as TItem;

  if iItem.isStackable then
  begin
    iAmount := iBeing.FInv.AddStack(iItem.NID,iItem.Amount);
    if iAmount <> iItem.Amount then
    begin
      if iAmount = 0
        then iItem.Discard
        else iItem.Amount := iAmount;
      iState.Push( iAmount = 0 );
    end
    else
      iState.Push( False );
    Exit( 1 )
  end;
  if iBeing.FInv.isFull then
    iState.Push( False )
  else
  begin
    iBeing.FInv.Add( iItem );
    iState.Push( True );
  end;
  Result := 1;
end;

function lua_being_get_total_resistance(L: Plua_State): Integer; cdecl;
var State  : TLuaGameStack;
    Being  : TBeing;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  State.Push( Being.getTotalResistance( State.ToString(2), TBodyTarget( State.ToInteger(3, Byte(TARGET_TORSO) ) )) );
  Result := 1;
end;

function lua_being_quick_swap(L: Plua_State): Integer; cdecl;
var State  : TLuaGameStack;
    Being  : TBeing;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  State.Push( Being.ActionSwapWeapon );
  Result := 1;
end;

function lua_being_drop(L: Plua_State): Integer; cdecl;
var State  : TLuaGameStack;
    Being  : TBeing;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  State.Push( Being.ActionDrop( State.ToObjectOrNil( 2 ) as TItem, False ) );
  Result := 1;
end;

function lua_being_attack(L: Plua_State): Integer; cdecl;
var State  : TLuaGameStack;
    Being  : TBeing;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  if State.IsObject(2) then
    Being.Attack( State.ToObject(2) as TBeing, False, State.ToObjectOrNil(3) as TItem )
  else
  begin
    if State.IsNil(2) then Exit(0);
    Being.Attack( State.ToCoord(2), State.ToBoolean(3), State.ToObjectOrNil(4) as TItem );
  end;
  Result := 1;
end;

function lua_being_action_fire(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
    iWeapon : TItem;
    iTarget : TCoord2D;
    iDelay  : Integer;
begin
  iState.Init(L);
  iBeing  := iState.ToObject( 1 ) as TBeing;
  iTarget := iState.ToPosition( 2 );
  iWeapon := iState.ToObject( 3 ) as TItem;
  iDelay  := iState.ToInteger( 4, 0 );
  if ( iBeing = nil ) or ( iWeapon = nil ) then Exit( 0 );
  if iBeing.CallHookCheck( Hook_OnUseCheck, [ iWeapon ] ) and
     iWeapon.CallHookCheck( Hook_OnUseCheck, [ iBeing ] )
    then iState.Push( iBeing.ActionFire( iTarget, iWeapon, False, iDelay, iState.ToBoolean( 5, False ) ) )
    else iState.Push( False );
  Result := 1;
end;

function lua_being_reload(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
    iWeapon : TItem;
    iItem   : TItem;
    iSingle : Boolean;
    iSCount : LongInt;
begin
  iState.Init(L);
  iBeing  := iState.ToObject(1) as TBeing;
  if iBeing <> nil then
  begin
    iWeapon := iState.ToObjectOrNil(2) as TItem;
    if iWeapon = nil then iWeapon := iBeing.Inv.Slot[ efWeapon ];
    if ( iWeapon <> nil ) and ( not iWeapon.Flags[ IF_NORELOAD ] ) then
    begin
      iItem := iState.ToObjectOrNil(3) as TItem;
      if iItem = nil then iItem := iBeing.Inv.SeekStack( iWeapon.AmmoID );
      if (iItem = nil) and iBeing.canPackReload then
        iItem := iBeing.Inv.Slot[ efWeapon2 ];
      if iItem <> nil then
      begin
        iSingle := iState.ToBoolean( 4, iWeapon.Flags[IF_SINGLERELOAD] );
        iSCount := iBeing.SCount;
        iBeing.Reload( iItem, iSingle, iWeapon );
        if not iState.ToBoolean( 5 ) then
          iBeing.SCount := iSCount;
        iState.Push( True );
        Exit( 1 );
      end;
    end;
  end;
  iState.Push( False );
  Result := 1;
end;

function lua_being_action_reload(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iState.Push( iBeing.ActionReload );
  Result := 1;
end;

function lua_being_action_alt_reload(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iState.Push( iBeing.ActionAltReload );
  Result := 1;
end;

function lua_being_action_dual_reload(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iState.Push( iBeing.ActionDualReload );
  Result := 1;
end;

function lua_being_direct_seek(L: Plua_State): Integer; cdecl;
var State  : TLuaGameStack;
    Being  : TBeing;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  if State.IsNil(2) then begin State.Push( Byte(MoveBlock) ); Exit(1); end;
  State.Push( Byte(Being.MoveTowards(State.ToPosition(2), State.ToFloat(3,1.0))) );
  State.PushCoord( Being.LastMove );
  Result := 2;
end;

function lua_being_use(L: Plua_State): Integer; cdecl;
var State  : TLuaGameStack;
    Being  : TBeing;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  State.Push( Being.ActionUse( State.ToObjectOrNil(2) as TItem, State.ToPosition(3,Being.TargetPos) ) );
  Result := 1;
end;

function lua_being_wear(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
    iItem   : TItem;
    iLRes   : Boolean;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iItem  := iState.ToObject(2) as TItem;
  iLRes  := False;
  if iItem <> nil then
  begin
    with iBeing do
    if iItem.isWearable then
    begin
      SCount := SCount - getWearCost( iItem );
      Inv.Wear( iItem );
      iLRes := True;
    end;
  end;
  iState.Push( iLRes );
  Result := 1;
end;

function lua_being_pickup(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iState.Push( iBeing.ActionPickup( iState.ToBoolean(2, false) ) );
  Result := 1;
end;

function lua_being_unload(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iState.Push( iBeing.ActionUnload( iState.ToObject(1) as TItem ) );
  Result := 1;
end;

function lua_being_path_find(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  if iState.IsNil(2) then begin iState.Push( false ); Exit(1); end;

  with iBeing do
  begin
    if FPath = nil then FPath := TPathfinder.Create( iBeing );
    FPathHazards := [];
    FPathClear   := [];
    iState.Push( FPath.Run( iBeing.FPosition, iState.ToPosition(2), iState.ToInteger(3), iState.ToInteger(4) ) );
    if FPath.Found then FPath.Start := FPath.Start.Child;
  end;
  Result := 1;
end;

function lua_being_path_next(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
    iMoveR  : TMoveResult;
    iSuccess: Boolean;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  with iBeing do
  begin
    if (FPath = nil) or (not FPath.Found)
      or (FPath.Start = nil) or (Distance( FPath.Start.Coord, iBeing.Position ) <> 1) then
      begin
        iState.Push( False );
        Exit(1);
      end;

    iMoveR := iBeing.TryMove( FPath.Start.Coord );

    if iMoveR in [ MoveBlock, MoveBeing ] then
    begin
      iState.Push( Byte(iMoveR) );
      iState.PushCoord( iBeing.LastMove );
      Exit(2);
    end;

    if iMoveR = MoveDoor then
    begin
      if BF_OPENDOORS in iBeing.FFlags then
      begin
        iSuccess := Boolean( TLevel(iBeing.Parent).CallHook( FPath.Start.Coord, iBeing, CellHook_OnAct ) );
        if not iSuccess then iMoveR := MoveBlock;
      end;
      iState.Push( Byte(iMoveR) );
      iState.PushCoord( iBeing.LastMove );
      Exit(2);
    end;

    iBeing.MoveTowards(FPath.Start.Coord);
    FPath.Start := FPath.Start.Child;
    iState.Push( Byte(iMoveR) );
    iState.PushCoord( iBeing.LastMove );
  end;
  Result := 2;
end;

function lua_being_inv_items_closure(L: Plua_State): Integer; cdecl;
var State     : TLuaGameStack;
    Parent    : TBeing;
    Next      : TNode;
    Current   : TItem;
    iSequence : QWord;
    Filter    : Byte;
begin
  State.Init( L );
  Parent    := TObject( lua_touserdata( L, lua_upvalueindex(1) ) ) as TBeing;
  Next      := TObject( lua_touserdata( L, lua_upvalueindex(2) ) ) as TNode;
  Filter    := lua_tointeger( L, lua_upvalueindex(3) );
  iSequence := Trunc( lua_tonumber( L, lua_upvalueindex(4) ) );

  repeat
    Current := Parent.NextChild( Next, iSequence ) as TItem;
  until (Current = nil) or
        (((Filter = 0) or (Byte(Current.iType) = Filter)) and
         ( not Parent.Inv.Equipped(Current) ));
  lua_pushnumber( L, iSequence );
  lua_replace( L, lua_upvalueindex(4) );

  lua_pushlightuserdata( L, Next );
  lua_replace( L, lua_upvalueindex(2) );

  State.Push( Current );
  Exit( 1 );
end;

// iterator
function lua_being_inv_items(L: Plua_State): Integer; cdecl;
var State   : TLuaGameStack;
    Being   : TBeing;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  lua_pushlightuserdata( L, Being );
  lua_pushlightuserdata( L, Being.Child );
  if lua_isnumber( L, 2 )
    then lua_pushvalue( L, 2 )
    else lua_pushnumber( L, 0 );
  lua_pushnumber( L, 0 );
  lua_pushcclosure( L, @lua_being_inv_items_closure, 4 );
  Exit( 1 );
end;

function lua_being_inv_count( L : PLua_State ): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
    iNID   : Integer;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iNID   := iState.ToStorageID( 2, 'items' );
  iState.Push( iBeing.Inv.CountAmount( iNID ) );
  Exit( 1 );
end;

function lua_being_inv_remove( L : PLua_State ): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
    iNID    : Integer;
    iAmount : Integer;
begin
  iState.Init(L);
  iBeing  := iState.ToObject(1) as TBeing;
  iNID    := iState.ToStorageID( 2, 'items' );
  iAmount := iState.ToInteger(3, 1);
  iState.Push( iBeing.Inv.RemoveAmount( iNID, iAmount ) );
  Exit( 1 );
end;

function lua_being_inv_size(L: Plua_State): Integer; cdecl;
var State   : TLuaGameStack;
    Being   : TBeing;
begin
  State.Init(L);
  Being := State.ToObject(1) as TBeing;
  State.Push( Being.Inv.Size );
  Exit( 1 );
end;

function lua_being_relocate(L: Plua_State): Integer; cdecl;
var iState  : TLuaGameStack;
    iThing  : TThing;
    iTarget : TCoord2D;
    iLevel  : TLevel;
begin
  iState.Init( L );
  iThing := iState.ToObject( 1 ) as TThing;
  if iState.IsNil( 2 ) then Exit( 0 );
  iTarget := iState.ToCoord( 2 );
  iLevel  := TLevel( iThing.Parent );
  if iThing is TPlayer then
    iLevel.Presentation.addScreenMoveAnimation( Distance( iThing.Position, iTarget ) * 10, iTarget, iLevel.HookDelay );
  // Under a hook delay a being stays at its cell until the delay, then jumps.
  if ( iLevel.HookDelay > 0 ) and ( iThing is TBeing ) and
    ( iLevel.AnimationVisible( iThing.Position, TBeing( iThing ) ) or iLevel.AnimationVisible( iTarget, TBeing( iThing ) ) ) then
    iLevel.Presentation.addMoveAnimation( 1, iLevel.HookDelay, iThing, iThing.Position, iTarget, True, True );
  iThing.Displace( iTarget );
  Result := 0;
end;

function lua_being_set_overlay(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  if iState.IsNil(2) then
  begin
    iBeing.FSprite.OverColor := ColorBlack;
    Exclude( iBeing.FSprite.Flags, SF_OVERLAY );
  end
  else
  begin
    iBeing.FSprite.OverColor := NewColor( iState.ToVec4f(2) );
    Include( iBeing.FSprite.Flags, SF_OVERLAY );
  end;
  Result := 0;
end;

function lua_being_set_coscolor(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  if iState.IsNil(2) then
  begin
    iBeing.FSprite.Color := ColorBlack;
    Exclude( iBeing.FSprite.Flags, SF_COSPLAY );
  end
  else
  begin
    iBeing.FSprite.Color := NewColor( iState.ToVec4f(2) );
    Include( iBeing.FSprite.Flags, SF_COSPLAY );
  end;
  Result := 0;
end;

function lua_being_set_glow(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  if iState.IsNil(2) then
    iBeing.FSprite.GlowColor := ColorBlack
  else
    iBeing.FSprite.GlowColor := NewColor( iState.ToVec4f(2) );
  Result := 0;
end;

function lua_being_set_sprite(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
    iTable : TLuaTable;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  if iBeing = nil then Exit( 0 );

  if iState.IsNumber(2) then
  begin
    iBeing.FSprite.SpriteID[0] := iState.ToInteger(2);
    Exit( 0 );
  end;

  iTable := iState.ToTable(2);
  if iTable = nil then Exit( 0 );
  FillChar( iBeing.FSprite, SizeOf( TSprite ), 0 );
  ReadSprite( iTable, iBeing.FSprite );
  FreeAndNil( iTable );
  Result := 0;
end;

function lua_being_get_auto_target(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
    iAuto  : TAutoTarget;
    iRange : Integer;
    iCount : Integer;
begin
  iState.Init(L);
  iBeing := iState.ToObject( 1 ) as TBeing;
  if iBeing = nil then Exit( 0 );
  iRange := iState.ToInteger( 2, iBeing.Vision );
  iCount := iState.ToInteger( 3, 1 );
  Result := 0;
  iAuto := TAutoTarget.Create( iBeing.Position );
  TLevel(iBeing.Parent).UpdateAutoTarget( iAuto, iBeing, iRange );
  if iAuto.Current <> iBeing.Position then
  begin
    iBeing.FTargetPos := iAuto.Current;
    while iCount > 0 do
    begin
      if iAuto.Current = iBeing.Position then Break;
      iState.PushCoord( iAuto.Current );
      iAuto.Next;
      Inc( Result );
      Dec( iCount );
    end;
  end;
  FreeAndNil( iAuto );
end;

function lua_being_get_tohit(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject( 1 ) as TBeing;
  if iBeing = nil then Exit( 0 );
  iState.Push( iBeing.getToHit( iState.ToObjectOrNil( 3 ) as TItem, False, iState.ToBoolean( 2, False ) ) );
  Result := 1;
end;

function lua_being_get_todam(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject( 1 ) as TBeing;
  if iBeing = nil then Exit( 0 );
  iState.Push( iBeing.getToDam( iState.ToObjectOrNil( 3 ) as TItem, False, iState.ToBoolean( 2, False ) ) );
  Result := 1;
end;

function lua_being_wipe_marker( L: Plua_State ): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
    iLevel : TLevel;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  if iBeing = nil then Exit( 0 );
  iLevel := TLevel( iBeing.Parent );
  if iLevel = nil then Exit( 0 );
  if iState.IsCoord( 2 )
    then iLevel.Markers.Wipe( iBeing.UID, iState.ToCoord(2) )
    else iLevel.Markers.Wipe( iBeing.UID );
  Result := 0;
end;

function lua_being_set_marker( L: Plua_State ): Integer; cdecl;
var iState     : TLuaGameStack;
    iBeing     : TBeing;
    iLevel     : TLevel;
    iTarget    : TBeing;
    iCoord     : TCoord2D;
    iSprite    : TSprite;
    iTable     : TLuaTable;
    iTargetUID : TUID;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  if iBeing = nil then Exit( 0 );
  iLevel := TLevel( iBeing.Parent );
  if iLevel = nil then Exit( 0 );
  iCoord := iState.ToPosition( 2 );
  iTarget := iState.ToObjectOrNil( 4 ) as TBeing;
  iTargetUID := 0;
  if iTarget <> nil then iTargetUID := iTarget.UID;
  if not iState.IsTable( 3 ) then Exit( 0 );
  iSprite := Default( TSprite );
  iTable := iState.ToTable( 3 );
  try
    if ReadSprite( iTable, iSprite )
      then iLevel.Markers.Add( iCoord, iSprite, iBeing.UID, iTargetUID )
      else iState.Error('bad sprite data passed to being:set_marker');
  finally
    FreeAndNil ( iTable );
  end;
end;

function lua_being_animate_bump( L: Plua_State ): Integer; cdecl;
var iState  : TLuaGameStack;
    iBeing  : TBeing;
    iCoord  : TCoord2D;
    iAmount : Single;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  if iBeing = nil then Exit( 0 );
  iCoord  := iState.ToPosition( 2 );
  iAmount := iState.ToFloat( 3, 0.5 );
  with iBeing do
    if TLevel( iBeing.Parent ).AnimationVisible( Position, iBeing ) then
      TLevel( iBeing.Parent ).Presentation.addBumpAnimation( VisualTime( iState.ToInteger( 4, 1000 ) ) , 0, iBeing, Position, iCoord, iAmount );
end;

// Plays the current sprite's death frames, then shows the being again with
// whatever sprite and cell changes were made after this call.
function lua_being_animate_transition( L: Plua_State ): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
    iLevel : TLevel;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  if iBeing = nil then Exit( 0 );
  iLevel := TLevel( iBeing.Parent );
  if iLevel.AnimationVisible( iBeing.Position, iBeing ) then
    iLevel.Presentation.addKillAnimation( iState.ToInteger( 2, 400 ), iLevel.HookDelay, iBeing, KillAnimTransition );
  Result := 0;
end;

function lua_being_send_missile( L: Plua_State ): Integer; cdecl;
var iState     : TLuaGameStack;
    iBeing     : TBeing;
    iTarget    : TCoord2D;
    iItem      : TItem;
    iAltFire   : Boolean;
    iSequence  : DWord;
    iShotCount : Integer;
begin
  iState.Init(L);
  iBeing  := iState.ToObject(1) as TBeing;
  iTarget := iState.ToPosition(2);
  iItem   := iState.ToObject(3) as TItem;
  if (iBeing = nil) or (iItem = nil) then Exit(0);
  iAltFire   := iState.ToBoolean(4, False);
  iSequence  := iState.ToInteger(5, 0);
  iShotCount := iState.ToInteger(6, 0);
  iState.Push(iBeing.SendMissile(iTarget, iItem, iAltFire, iSequence, iShotCount));
  Result := 1;
end;


function lua_being_get_last_position(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iState.PushCoord( iBeing.FLastPos );
  Result := 1;
end;

function lua_being_get_target(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iState.PushCoord( iBeing.FTargetPos );
  Result := 1;
end;

// Only the player has traits.
function lua_being_get_trait(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  if iBeing is TPlayer
    then iState.Push( TPlayer( iBeing ).Traits[ iState.ToStorageID( 2, 'traits' ) ] )
    else iState.Push( 0 );
  Result := 1;
end;

function lua_being_has_trait(L: Plua_State): Integer; cdecl;
var iState : TLuaGameStack;
    iBeing : TBeing;
begin
  iState.Init(L);
  iBeing := iState.ToObject(1) as TBeing;
  iState.Push( ( iBeing is TPlayer ) and ( TPlayer( iBeing ).Traits[ iState.ToStorageID( 2, 'traits' ) ] > 0 ) );
  Result := 1;
end;

const lua_being_lib : array[0..43] of luaL_Reg = (
      ( name : 'kill';          func : @lua_being_kill),
      ( name : 'resurrect';     func : @lua_being_resurrect),
      ( name : 'apply_damage';  func : @lua_being_apply_damage),
      ( name : 'get_name';      func : @lua_being_get_name),
      ( name : 'inv_items';     func : @lua_being_inv_items),
      ( name : 'inv_count';     func : @lua_being_inv_count),
      ( name : 'inv_remove';    func : @lua_being_inv_remove),
      ( name : 'get_eq_item';   func : @lua_being_get_eq_item),
      ( name : 'set_eq_item';   func : @lua_being_set_eq_item),
      ( name : 'add_inv_item';  func : @lua_being_add_inv_item),
      ( name : 'get_total_resistance';func : @lua_being_get_total_resistance),

      ( name : 'quick_swap';    func : @lua_being_quick_swap),
      ( name : 'pickup';        func : @lua_being_pickup),
      ( name : 'unload';        func : @lua_being_unload),
      ( name : 'drop';          func : @lua_being_drop),
      ( name : 'use';           func : @lua_being_use),
      ( name : 'wear';          func : @lua_being_wear),
      ( name : 'attack';        func : @lua_being_attack),
      ( name : 'action_fire';   func : @lua_being_action_fire),
      ( name : 'reload';            func : @lua_being_reload),
      ( name : 'action_reload';     func : @lua_being_action_reload),
      ( name : 'action_alt_reload'; func : @lua_being_action_alt_reload),
      ( name : 'action_dual_reload';func : @lua_being_action_dual_reload),
      ( name : 'direct_seek';   func : @lua_being_direct_seek),
      ( name : 'relocate';      func : @lua_being_relocate),

      ( name : 'path_find';     func : @lua_being_path_find),
      ( name : 'path_next';     func : @lua_being_path_next),

      ( name : 'set_overlay';     func : @lua_being_set_overlay),
      ( name : 'set_coscolor';    func : @lua_being_set_coscolor),
      ( name : 'set_glow';        func : @lua_being_set_glow),
      ( name : 'set_sprite';      func : @lua_being_set_sprite),
      ( name : 'get_auto_target'; func : @lua_being_get_auto_target),
      ( name : 'get_tohit';       func : @lua_being_get_tohit),
      ( name : 'get_todam';       func : @lua_being_get_todam),

      ( name : 'set_marker';   func : @lua_being_set_marker),
      ( name : 'wipe_marker';  func : @lua_being_wipe_marker),

      ( name : 'animate_bump';  func : @lua_being_animate_bump),
      ( name : 'animate_transition'; func : @lua_being_animate_transition),
      ( name : 'send_missile';  func : @lua_being_send_missile),
      ( name : 'get_last_position'; func : @lua_being_get_last_position),
      ( name : 'get_target';         func : @lua_being_get_target),

      ( name : 'get_trait';     func : @lua_being_get_trait),
      ( name : 'has_trait';     func : @lua_being_has_trait),

      ( name : nil;             func : nil; )
);

class procedure TBeing.RegisterLuaAPI( aLua : TLua );
begin
  aLua.Register( 'being', lua_being_lib );
end;

end.
