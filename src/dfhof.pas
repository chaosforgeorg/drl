{$INCLUDE drl.inc}
{
 ----------------------------------------------------
Copyright (c) 2002-2025 by Kornel Kisielewicz
----------------------------------------------------
}
unit dfhof;
interface
uses classes, dom,
     vlua, vapp, vnode, vutil, vxml, vxmldata, vstoreinterface,
     dfdata, dfplayer;

const MaxHofEntries = 500;
      MaxID         = 1023;

//     CRC_PRIME_099 = 62189;
     
const PlayerFile = 'player.wad';
      ScoreFile  = 'score.wad';

{ THOF }

type THOF = class
  constructor Create( aLua : TLua; const aPaths : TGamePaths );
  procedure Add( aPlayer : TPlayer; aDifficulty : Integer; aGameWon : Boolean;
    const aChallenge, aLevelAbbr : AnsiString );
  function RankCheck( aStore : TStoreInterface; out aResult : THOFRank ) : Boolean;
  // Achievements the recorded progress has earned: the achievement of every
  // recorded badge, and of every rank up to each recorded rank.
  function GetEarnedAchievements : TAnsiStringArray;
  function GetPagedPlayerReport : TPagedReport;
  function GetPagedScoreReport : TPagedReport;
  procedure Save( aElapsedSeconds : DWord );
  destructor Destroy; override;

  function GetCount( aXPathQuery : string; aContext : TDOMNode = nil ) : DWord;
  function GetChildCount( aXPathQuery : string; aContext : TDOMNode = nil ) : DWord;

  function AddCounted( const aRootID, aLeafID, aElementID : AnsiString; aAmount : DWord = 1 ) : Boolean;
  function GetCounted( const aRootID, aLeafID, aElementID : AnsiString ) : DWord;
  function GetRank( const aRankName : Ansistring ) : Integer;
  // Registers player_data. The HOF and Lua belong to one data generation; no
  // script runs between the owner freeing the HOF and releasing Lua.
  procedure RegisterLuaAPI( aLua : TLua );
private
  FLua        : TLua;
  FScore      : TScoreFile;
  FPlayerInfo : TVXMLDataFile;
  // Holds the last recorded result when it did not qualify for the score
  // table, so the report can still show it; nil otherwise.
  FUnranked   : TXMLDocument;

  procedure SetRank( const aRankName: Ansistring; aValue : Integer );
  // TODO : remove
  function GetBadgeCount( aBadgeLevel : DWord ) : DWord;

  function GetRankReqCount( const aRankArray : AnsiString; aRankLevel : DWord ) : DWord;
  function GetRankReqDescription( const aRankArray : AnsiString; aRankLevel : DWord; aRankReq :DWord ) : AnsiString;
  function IsRankReqCompleted( const aRankArray : AnsiString; aRankLevel : DWord; aRankReq : DWord ) : Boolean;
  function GetRankReqCurrent( const aRankArray : AnsiString; aRankLevel : DWord; aRankReq : DWord ) : DWord;
  function GetRankReqTotal( const aRankArray : AnsiString; aRankLevel : DWord; aRankReq : DWord ) : DWord;

  function CheckRank( const aRankArray : Ansistring; aCurrent : Integer ) : boolean;

  function GetDiffKills( aDiff : AnsiString ) : string;
  function GetDiffScore( aDiff : AnsiString ) : string;
  function GetDiffDeaths( aDiff : AnsiString ) : string;

  function GetChalDesc(Chal : Byte; aDiffLevel : AnsiString; aVictoryType: AnsiString) : string;

  function GetCountStr( aXPathQuery : string; aContext : TDOMNode = nil ) : String;
  function IncreaseXMLCount( aContainer : TDOMElement; const aElementID : string; const aID : string; aAmount : DWord ) : TDOMElement;
  function IncreaseXMLCount( aContainer : TDOMElement; const aElementID : string; aAmount : DWord ) : TDOMElement;

  function GameResultBetter( const ResultOld, ResultNew : String ) : boolean;
  function GameResultAtLeast( const ResultAtLeast, ResultNew : String ) : boolean;
  // Achievements of rank levels 1..aRankLevel of aRankArray.
  function GetRankAchievements( const aRankArray : Ansistring; aRankLevel : Integer ) : TAnsiStringArray;
  procedure HandleAchievements( aStore : TStoreInterface; const aRankArray : Ansistring; aRankLevel : Integer );
end;

implementation

uses math, sysutils, strutils, variants,
     vluatable, vlualibrary, vluagamestack, vdebug, vtig, vrltools,
     drllua;

// Old copies of player.wad and score.wad kept, at most one per day.
const PlayerBackups = 7;
      ScoreBackups  = 7;

function THOF.GetBadgeCount( aBadgeLevel : DWord ): DWord;
var iCount   : DWord;
    iCounter : DWord;
    iBadges  : LongInt;
begin
  if aBadgeLevel = 0 then Exit( 0 );
  iBadges := FLua.Get(['badges','__counter']);
  iCount := 0;
  for iCounter := 1 to iBadges do
  begin
    if (FLua.Get(['badges',iCounter,'level']) = aBadgeLevel) and
       (GetCounted( 'badges', 'badge', FLua.Get(['badges',iCounter,'id']) ) > 0) then
      Inc( iCount );
  end;
  Exit( iCount );
end;

function THOF.GetDiffScore( aDiff : AnsiString ) : string;
var iMax     : string;
    iElement : TDOMElement;
    iWins    : string;
    iPlural  : string;
begin
  iElement := FPlayerInfo.XML.GetElement('player/games/game[@id="'+aDiff+'"]');
  if iElement = nil then Exit('none');
  iMax     := iElement.GetAttribute('max');
  if iMax = '' then Exit('none');
  if Pos( ':', iMax ) > 0 then Exit('reached level '+ExtractDelimited(2, iMax, [':']));

  iWins := GetCountStr( 'win[@id="total"]', iElement );
  if iWins = '1' then iPlural := ''
    else iPlural := 's';

  if iMax = 'sacrifice' then Exit('half won ('+iWins+' win'+iPlural+' total)');
  if iMax = 'win'       then Exit('won ('+iWins+' win'+iPlural+' total)');
  if iMax = 'final'     then Exit('fully won ('+iWins+' win'+iPlural+' total)');
  Exit('Error!');
end;

function THOF.GetDiffDeaths( aDiff : AnsiString ) : string;
var iCount   : DWord;
    iWins    : DWord;
    iElement : TDOMElement;
begin
  iElement := FPlayerInfo.XML.GetElement('player/games/game[@id="'+aDiff+'"]');
  if iElement = nil then Exit('none');
  iCount   := StrToInt(iElement.GetAttribute('count'));
  iWins    := GetCount( 'win[@id="total"]', iElement );
  Exit(IntToStr(iCount - iWins));
end;

function THOF.GetDiffKills( aDiff : AnsiString ) : string;
var iCount : string;
begin
  iCount := GetCountStr('player/kills/killtype[@id="'+aDiff+'"]');
  if iCount = '0'
    then Exit('none')
    else Exit( iCount );
end;

function THOF.GetChalDesc(Chal : Byte; aDiffLevel : AnsiString; aVictoryType: AnsiString) : string;
var iElement   : TDOMElement;
    iMax       : String;
    iSacrifice : DWord;
    iWin       : DWord;
    iFinal     : DWord;
begin
  if Chal = 0
    then iElement := FPlayerInfo.XML.GetElement('player/challenges/challenge[@id="unchallenged"]/game[@id="'+aDiffLevel+'"]')
    else iElement := FPlayerInfo.XML.GetElement('player/challenges/challenge[@id="'+FLua.Get(['chal',Chal,'abbr'])+'"]/game[@id="'+aDiffLevel+'"]');
  if (iElement = nil) then
    begin
      if aVictoryType = 'partial' then Exit('{lnone}')
	  else Exit('');
	end;
  iMax     := iElement.GetAttribute('max');
  if iMax = '' then Exit('{lnone}');
  if (Pos( ':', iMax ) > 0) and (aVictoryType = 'partial') then Exit('{Rlevel '+ExtractDelimited(2, iMax, [':'])+'}');

  iSacrifice := GetCount('win[@id="sacrifice"]', iElement);
  iWin       := GetCount('win[@id="win"]', iElement);
  iFinal     := GetCount('win[@id="final"]', iElement);

  iMax := '';
  // FIXME I have no idea why not having the terminal number causes text to be chewed up.
  case aVictoryType of
    'partial' : if iSacrifice > 0
                  then iMax += '{lPart }{L'+IntToStr(iSacrifice)+'}'
                  else iMax += '{dPart 0}';
    'standard': if iWin > 0
                  then iMax += '{lStnd }{L'+IntToStr(iWin)+'}'
                  else iMax += '{dStnd 0}';
    'full'    : if iFinal > 0
                  then iMax += '{lFull }{L'+IntToStr(iFinal)+'}'
                  else iMax += '{dFull 0}';
    'total'   : iMax += '{yTotl }{L'+IntToStr(iSacrifice+iWin+iFinal)+'}';
  end;
  Exit( iMax );
end;

function THOF.GetCount(aXPathQuery: string; aContext : TDOMNode = nil ): DWord;
begin
  Exit( StrToIntDef( GetCountStr( aXPathQuery, aContext ), 0 ) );
end;

function THOF.GetChildCount(aXPathQuery: string; aContext: TDOMNode): DWord;
var iXMLElement  : TDOMElement;
begin
  if aContext = nil then aContext := FPlayerInfo.XML;
  iXMLElement := FPlayerInfo.XML.GetElement( aXPathQuery, aContext );
  if (iXMLElement = nil) then Exit(0) else Exit( iXMLElement.ChildNodes.Count );
end;

function THOF.GetCountStr(aXPathQuery: string; aContext : TDOMNode = nil ): string;
var iXMLElement  : TDOMElement;
begin
  if aContext = nil then aContext := FPlayerInfo.XML;
  iXMLElement := FPlayerInfo.XML.GetElement( aXPathQuery, aContext );
  if (iXMLElement = nil) then Exit('0');
  GetCountStr := iXMLElement.GetAttribute('count');
  if GetCountStr = '' then Exit('1');
end;

function THOF.GetRank( const aRankName : Ansistring ): Integer;
var iXMLElement  : TDOMElement;
begin
  iXMLElement := FPlayerInfo.XML.GetElement( 'player/ranks/rank[@id="'+aRankName+'"]' );
  if (iXMLElement = nil) then Exit(0) else Exit( StrToInt(iXMLElement.GetAttribute('value') ));
end;

procedure THOF.SetRank( const aRankName: Ansistring; aValue: Integer );
var iXMLElement  : TDOMElement;
    iXMLEntry    : TDOMElement;
begin
  iXMLElement := TDOMElement(FPlayerInfo.XML.DocumentElement.FindNode('ranks'));
  if iXMLElement = nil then
  begin
    iXMLElement := FPlayerInfo.XML.CreateElement('ranks');
    FPlayerInfo.XML.DocumentElement.AppendChild( iXMLElement );
  end;
  iXMLEntry := FPlayerInfo.XML.GetElement( 'rank[@id="'+aRankName+'"]', iXMLElement );
  if iXMLEntry = nil then
  begin
    iXMLEntry := FPlayerInfo.XML.CreateElement('rank');
    iXMLEntry.SetAttribute('id',aRankName);
    iXMLElement.AppendChild( iXMLEntry );
  end;
  iXMLEntry.SetAttribute('value',IntToStr(aValue));
end;

function THOF.AddCounted( const aRootID, aLeafID, aElementID : AnsiString; aAmount : DWord = 1 ): Boolean;
var XMLEntry : TDOMElement;
begin
  AddCounted := GetCounted( aRootID, aLeafID, aElementID ) = 0;
  XMLEntry := IncreaseXMLCount( FPlayerInfo.XML.DocumentElement, aRootID, aAmount );
  IncreaseXMLCount( XMLEntry, aLeafID, aElementID, aAmount );
end;

function THOF.GetCounted( const aRootID, aLeafID, aElementID : AnsiString ): DWord;
begin
  Exit( GetCount( 'player/'+aRootID+'/'+aLeafID+'[@id="'+aElementID+'"]' ) );
end;

function THOF.GetPagedPlayerReport : TPagedReport;
const BadgeLevelName : array[1..6] of string = (' Bronze ',' Silver ','  Gold  ','Platinum','Diamond ','Angelic ');
var
   iPage    : TStringGArray;

   count    : DWord;
   iTotal   : DWord;
   iFound   : DWord;
   cn,cn2,c : LongInt;
   iDiffID  : AnsiString;
   iDiffCnt : DWord;
   iChalCnt : DWord;
   iPages   : DWord;
   iElement : TDOMElement;
   iBadges  : LongInt;
   iID      : AnsiString;
   iString  : AnsiString;
   iDesc    : AnsiString;
   iPair    : TLuaIndexVariant;
   iRank    : Integer;

  function IsNone(l : LongInt) : string;
  begin
    if l = 0 then Exit('{lnone}')
             else Exit('{!'+IntToStr(l)+'}');
  end;

  procedure PushRank( const aRankID : AnsiString; aCurrent : Byte );
  var iReq, i  : DWord;
      iCurrent : DWord;
      iTotal   : DWord;
      iName    : Ansistring;
  begin
    if aCurrent+1 < FLua.Get(['ranks', aRankID,'__counter']) then
    begin
      iName := '{!'+FLua.Get(['ranks', aRankID, aCurrent+2,'name'])+'}';
      iPage.Push('To achieve '+iName+' rank:');
      for iReq := 1 to GetRankReqCount(aRankID,aCurrent+1) do
      begin
        iCurrent := GetRankReqCurrent( aRankID,aCurrent+1,iReq );
        iTotal   := GetRankReqTotal  ( aRankID,aCurrent+1,iReq );
        if iCurrent < iTotal
          then iPage.Push('   * '+GetRankReqDescription( aRankID,aCurrent+1,iReq )+' ({!'+IntToStr(iCurrent)+'}/{!'+IntToStr(iTotal)+'})' )
          else iPage.Push('   {d* '+VTIG_StripTags( GetRankReqDescription( aRankID,aCurrent+1,iReq ) ) + '}' );
      end;
      iTotal := FLua.GetTableSize(['ranks', aRankID, aCurrent+2, 'unlocks' ]);
      if iTotal > 0 then
      begin
        iPage.Push(iName+' rank unlocks:');
        for i := 1 to iTotal do
        begin
          iPage.Push('   * '+ FLua.Get(['ranks', aRankID, aCurrent+2, 'unlocks', i ]) );
        end;
      end;
    end;
    iPage.Push('');
  end;

begin
  Result := TPagedReport.Create( 'Player Info', True );
  iDiffCnt := 0;
  iChalCnt := 0;
  iDiffCnt := FLua.Get([ 'diff', '__counter' ], 0 );
  iChalCnt := FLua.Get( ['chal','__counter'], 0 );

  // ---------------------------------------------------------------------------

  iPage := Result.Add( '' );

  with FLua.GetTable(['ranks']) do
  try
    for iPair in IndexVariants do
    begin
      iID     := iPair.Value;
      iRank   := GetRank( iID );
      iString := FLua.Get([ 'ranks', iID, 'name' ], '' );
      iPage.Push(Padded( iString + ' rank',15)+': {!'+FLua.Get([ 'ranks', iID, iRank+1, 'name' ])+'}' );
    end;
  finally
    Free;
  end;

  iPage.Push('Games won      : {!'+IntToStr(GetCount('player/games/win[@id="total"]'))+
           '  (' +IntToStr(GetCount('player/games/win[@id="sacrifice"]')) + ' partial, ' +
                 IntToStr(GetCount('player/games/win[@id="win"]')) + ' standard, ' +
                 IntToStr(GetCount('player/games/win[@id="final"]')) + ' full)}}' );
  iPage.Push('All kills      : {!'+IntToStr(GetCount('player/kills'))+
            '  ('+IntToStr(GetCount('player/kills/killtype[@id="weapon-melee"]')) + ' melee, '+
                  IntToStr(GetCount('player/kills/killtype[@id="weapon-pistol"]')) + ' pistol)}');
  iPage.Push('Total game time: {!'+DurationString(GetCount('player/time'))+'}');
  iPage.Push('');

  with FLua.GetTable(['ranks']) do
  try
    for iPair in IndexVariants do
    begin
      PushRank( iPair.Value, GetRank( iPair.Value ) );
    end;
  finally
    Free;
  end;

  //Page.Push('');

  if iDiffCnt > 0 then
  begin
    iPage.Push('Difficulty level achievements');
    for cn := 1 to iDiffCnt do
    begin
      iDiffID := FLua.Get([ 'diff', cn, 'id' ]);
      iPage.Push(' '+Padded(FLua.Get([ 'diff', cn, 'name' ]),21)+': {!'+Padded(GetDiffScore(iDiffID),25)+
                  '} Deaths: {!'+Padded(GetDiffDeaths(iDiffID),4)+
                   '} Kills: {!'+Padded(GetDiffKills(iDiffID),6)+'}');
    end;
  end;

  // ---------------------------------------------------------------------------
  iPage := Result.Add( 'Kills',Padded('Monster name',16)+Padded('TOTAL',7)
            +Padded('Easy',6)+Padded('Med',6)+Padded('Hard',6)+Padded('VHard',6)+Padded('NMare',6)
            +Padded('Melee',6)+Padded('Pist',6)+Padded('Shotg',6)+Padded('Chain',6) );

  for cn := 2 to FLua.Get(['beings','__counter']) do
  begin
    iElement := FPlayerInfo.XML.GetElement('player/kills/killbeing[@id="'+FLua.Get(['beings',cn,'id'])+'"]');
    if iElement = nil then Continue;

    iString := Padded(FLua.Get(['beings',cn,'name']),16);
    iString += Padded(IsNone(StrToInt(iElement.GetAttribute('count'))),10);

    for cn2 := 1 to FLua.Get([ 'diff', '__counter' ]) do
      iString += Padded(IsNone(GetCount( 'killtype[@id="'+FLua.Get([ 'diff', cn2, 'id' ])+'"]', iElement)),9);

    iString += Padded(IsNone(GetCount( 'killtype[@id="weapon-melee"]', iElement)),9);
    iString += Padded(IsNone(GetCount( 'killtype[@id="weapon-pistol"]', iElement)),9);
    iString += Padded(IsNone(GetCount( 'killtype[@id="weapon-shotgun"]', iElement)),9);
    iString += Padded(IsNone(GetCount( 'killtype[@id="weapon-chain"]', iElement)),8);

    iPage.Push( iString );
  end;

  // ---------------------------------------------------------------------------
  iPage := Result.Add( 'Victories',Padded('Difficulty',24)
               +Padded('Medium',13)+Padded('Hard',13)+Padded('Very Hard',13)+Padded('Nightmare',13) );

  if iChalCnt > 0 then
  for cn := 1 to (iChalCnt+1)*4 do
  begin
    if (cn mod 4) = 1 then
          begin
            if cn = 1
              then iString := ' '+Padded('Standard Game',24)
              else iString := ' '+Padded(FLua.Get(['chal',Floor(cn div 4),'name']),24);
          end
        else iString := Padded('',25);

    for cn2 := 2 to iDiffCnt do
    begin
      case ( (cn - 1) mod 4 ) + 1 of
        1: iDesc := GetChalDesc(Floor((cn-1) div 4),FLua.Get([ 'diff', cn2, 'id' ]),'partial');
        2: iDesc := GetChalDesc(Floor((cn-1) div 4),FLua.Get([ 'diff', cn2, 'id' ]),'standard');
        3: iDesc := GetChalDesc(Floor((cn-1) div 4),FLua.Get([ 'diff', cn2, 'id' ]),'full');
        4: iDesc := GetChalDesc(Floor((cn-1) div 4),FLua.Get([ 'diff', cn2, 'id' ]),'total');
      end;
      iString += iDesc;
      if cn2 < iDiffCnt
        then iString += StringOfChar(' ', 13-VTIG_Length(iDesc));
    end;
    iPage.Push( iString );
  end;

  // ---------------------------------------------------------------------------
  if FLua.Defined(['medals','__counter']) then
  begin
    iPage := TStringGArray.Create;

    for cn := 1 to FLua.Get(['medals','__counter']) do
    begin
      if FLua.Get(['medals',cn,'hidden']) then Continue;
      Count := GetCounted('medals','medal',FLua.Get(['medals',cn,'id']));
      if Count = 0 then iString := ' {d' else iString := ' {!';
      iString += FLua.Get(['medals',cn,'name']);
      if Count = 0 then iString += ' ({L-})}' else iString += ' ({L'+IntToStr(Count)+'})}';

      iPage.Push( Padded(iString,40)+'{l'+FLua.Get(['medals',cn,'desc'])+'}');
    end;
    iPage.Push('');
    for cn := 1 to FLua.Get(['medals','__counter']) do
    begin
      if not FLua.Get(['medals',cn,'hidden']) then Continue;
      Count := GetCounted('medals','medal',FLua.Get(['medals',cn,'id']));
      if Count = 0 then
      begin
        iPage.Push( '   {d----}');
        Continue;
      end;
      iString := ' {!'+FLua.Get(['medals',cn,'name'])+' ({L'+IntToStr(Count)+'})}';
      iPage.Push( Padded(iString,40)+'{l'+FLua.Get(['medals',cn,'desc'])+'}');
    end;

    cn := 0; cn2 := 0;
    iElement := FPlayerInfo.XML.GetElement('player/medals');
    if iElement <> nil then
    begin
      cn  := StrToInt(iElement.GetAttribute('count'));
      cn2 := iElement.ChildNodes.Count;
    end;

    Result.Add( iPage, 'Medals', 'Total medals received  : {!'+Padded(IntToStr(cn),7)+'}Total different medals  : {!'+IntToStr(cn2)+'}/{!'+IntToStr(FLua.Get(['medals','__counter']))+'}');
  end;

  // ---------------------------------------------------------------------------
  iPage := TStringGArray.Create;

  c := 0;
  cn2 := 0;
  iString := '';

  for cn := 1 to FLua.Get(['items','__counter']) do
  with FLua.getTable(['items',cn]) do
  try
    if getBoolean('is_exotic') then
    begin
      Inc(c);
      Inc(cn2);
      Count := GetCounted('uniques','unique',getString('id'));
      if Count = 0
        then iString += '{d'+getString('name')+' ({L-})}'
        else iString += '{!'+getString('name')+' ({L'+IntToStr(Count)+'})}';
      if cn2 mod 2 = 1
        then iString := ' '+Padded(iString,40)
        else begin iPage.Push(iString); iString := ''; end;
    end;
  finally
    Free;
  end;

  if iString <> '' then begin iPage.Push(iString); iString := ''; end;
  cn2 := 0;
  iPage.Push('');
  for cn := 1 to FLua.Get(['items','__counter']) do
  with FLua.getTable(['items',cn]) do
  try
    if getBoolean('is_unique') then
    begin
      Inc(c);
      Inc(cn2);
      Count := GetCounted('uniques','unique',getString('id'));
      if Count = 0
        then iString += '{d  ----  }'
        else iString += '{!'+getString('name')+' ({L'+IntToStr(Count)+'})}';
      if cn2 mod 2 = 1
        then iString := ' '+Padded(iString,40)
        else begin iPage.Push(iString); iString := ''; end;
    end;
  finally
    Free;
  end;
  if iString <> '' then iPage.Push(iString);

  cn := 0; cn2 := 0;
  iElement := FPlayerInfo.XML.GetElement('player/uniques');
  if iElement <> nil then
  begin
    cn  := StrToInt(iElement.GetAttribute('count'));
    cn2 := iElement.ChildNodes.Count;
  end;
  Result.Add( iPage, 'Items','Total specials found  : {!'+Padded(IntToStr(cn),7)+'}Total different specials  : {!'+IntToStr(cn2)+'}/{!'+IntToStr(c)+'}');

  // ---------------------------------------------------------------------------
  if FLua.Defined(['mod_arrays','__counter']) then
  begin
    iPage := TStringGArray.Create;

    c := 0;
    iString := '';

    for cn2 := 0 to 2 do
    begin
      case cn2 of
        0 : iPage.Push(' {!Basic assemblies}');
        1 : iPage.Push(' {!Advanced assemblies}');
        2 : iPage.Push(' {!Master assemblies}');
      end;
      iPage.Push('');
      for cn := 1 to FLua.Get(['mod_arrays','__counter']) do
      with FLua.GetTable(['mod_arrays',cn]) do
      try
        if getInteger('level') = cn2 then
        begin
          Inc(c);
          Count := GetCount('player/assemblies/assembly[@id="'+getString('id')+'"]');
          if Count = 0
            then
              begin
                 if cn2 = 0
                   then iString += ' {d'+getString('name')+' ({L-})}'
                   else iString += ' {d  -- ? -- ({L-})}'
              end
            else iString += Padded(' {!'+getString('name')+' ({L'+IntToStr(Count)+'})}',40) + '{l' + getString('request_desc')+'}';
          iPage.Push(iString);
          iString := '';
        end;
      finally
        Free;
      end;
      if cn2 <> 2 then iPage.Push('');
    end;

    cn := 0; cn2 := 0;
    iElement := FPlayerInfo.XML.GetElement('player/assemblies');
    if iElement <> nil then
    begin
      cn  := StrToInt(iElement.GetAttribute('count'));
      cn2 := iElement.ChildNodes.Count;
    end;
    Result.Add( iPage, 'Assemblies','Total assembled       : {!'+Padded(IntToStr(cn),7)+'}Total different assemblies: {!'+IntToStr(cn2)+'}/{!'+IntToStr(c)+'}');
  end;

  // ---------------------------------------------------------------------------

  if FLua.Defined(['badges','__counter']) then
  begin
    iBadges := FLua.Get(['badges','__counter']);
    iPages  := 5;
    if (GetBadgeCount(6) >= 1) or (GetBadgeCount(5) >= 1) then iPages := 6;
    for cn2 := 1 to iPages do
    begin
      iPage := TStringGArray.Create;
      iTotal := 0;
      iFound := 0;
      for cn := 1 to iBadges do
      with FLua.GetTable(['badges',cn]) do
      try
        if getInteger('level') = cn2 then
        begin
          iTotal += 1;
          if GetCounted( 'badges', 'badge', getString('id') ) > 0 then
          begin
            iFound += 1;
            iString := ' {!'+getString('name');
          end
          else
            iString := ' {d'+getString('name');
          iPage.Push( Padded(iString,31) + '}{l -- ' + getString('desc') + '}' );
        end;
      finally
        Free;
      end;

      Result.Add(iPage, 'Badges - '+BadgeLevelName[cn2], Padded('Total '+Trim(BadgeLevelName[cn2])+' badges received',36)+' : {!'+IntToStr(iFound)+'}/{!'+IntToStr(iTotal)+'}');

    end;
  end;

  // ---------------------------------------------------------------------------
  iBadges := FLua.Get(['awards','__counter'],0);
  if iBadges > 0 then
  begin
    iPage := Result.Add('Custom Awards');
    for cn := 1 to iBadges do
    begin
      if cn > 1 then iPage.Push('');
      iFound  := FLua.GetTableSize(['awards',cn,'levels']);
      iDiffID := FLua.Get(['awards',cn,'id']);
      iTotal  := 0;
      for cn2 := iFound downto 1 do
      begin
        if GetCounted( 'awards', 'award', iDiffID + '_' + IntToStr(cn2) ) > 0 then
        begin
          iTotal := cn2;
          Break;
        end;
      end;

      if iTotal > 0
        then iString := Padded(' {!'+FLua.Get(['awards',cn,'name'])+' ('+FLua.Get(['awards',cn,'levels',iTotal,'name'])+')}',38)
        else iString := Padded(' {d'+FLua.Get(['awards',cn,'name'])+' (none yet)}',38);
      iPage.Push( Padded(iString,38)+ ' {dModule: {l'+FLua.Get(['awards',cn,'mname'])+'}}');
      if iTotal >= iFound
        then iPage.Push('   {dMaximum award level reached. Award received for: {l'+FLua.Get(['awards',cn,'levels',iTotal,'name'] )+'}}')
        else iPage.Push('   {dTo achieve {L'+FLua.Get(['awards',cn,'levels',iTotal+1,'name'])+'} level you need to: {l'+FLua.Get(['awards',cn,'levels',iTotal+1,'desc'] )+'}');
    end;
  end;
end;

function THOF.GetPagedScoreReport : TPagedReport;
var iChals     : TIntHashMap;
    iCCount    : DWord;
    iPages     : array[0..99] of TStringGArray;
    iCount     : DWord;
    iAmount    : DWord;
    iHeader    : AnsiString;

  procedure Push( aIndex : DWord; aString : AnsiString );
  begin
    if iPages[ aIndex ] = nil then iPages[ aIndex ] := TStringGArray.Create;
    iPages[ aIndex ].Push( aString );
  end;

  procedure AddEntry( aElement : TScoreEntry; aHighlight, aUnranked : Boolean );
  var iChal      : Ansistring;
      iChalIdx   : DWord;
      iDiff      : DWord;
      iScore     : DWord;
      iLevel     : DWord;
      iDlev      : AnsiString;
      iString    : AnsiString;
      iName      : AnsiString;
      iKill      : AnsiString;
      iColor     : AnsiString;
      iKlassChar : Char;

    procedure PushLines( aIndex : DWord );
    begin
      // Page 0 is the only unfiltered page; the limit applies to it alone.
      if aUnranked then
        if aIndex = 0
          then Push( aIndex, '{d  (not in top '+IntToStr( MaxHOFEntries )+')}' )
          else Push( aIndex, '{d  (not in unfiltered top '+IntToStr( MaxHOFEntries )+')}' );
      Push( aIndex, iString );
    end;

  begin
    iDiff    := StrToInt( aElement.GetAttribute('difficulty') );
    // Recorded with a custom difficulty that is not loaded now.
    if not FLua.Defined( ['diff',iDiff] ) then Exit;
    iChal    := aElement.GetAttribute('challenge');
    iChalIDX := 0;
    if iChal <> '' then
    begin
      iChalIDX := iChals.Get( iChal, 0 );
      if iChalIDX = 0 then Exit;
    end;

    iScore := math.Max( StrToInt( aElement.GetAttribute('score') ), 0 );
    iLevel := StrToInt( aElement.GetAttribute('level') );
    iDLev  := aElement.GetAttribute('depth');
    iName  := aElement.GetAttribute('name');
    iKill  := aElement.GetAttribute('killed');

    if aHighlight then
      iColor := '{L'
    else
      iColor := '{!';

    iString := FLua.Get(['diff',iDiff,'code']) + ' ';
    iString += iColor + Padded(IntToStr(iScore),8);
    iString += Padded(iName,17) + ' ';

    iKlassChar := 'C';
    // A custom class may not be loaded now.
    if aElement.hasAttribute('klass') then iKlassChar := FLua.Get(['klasses',AnsiString(aElement.GetAttribute('klass')),'char'], '?');

    iString += iKlassChar + '{L'+Padded(IntToStr(iLevel),3)+'}';
    iString += Padded(iKill,34);
    if iDLev.Length > 0 then
    begin
      if iDLev[1] in ['1'..'9'] then
        iString += 'L{L'+Padded(iDLev,4)+'}'
      else
        iString += Padded(iDLev,5);

    end;
//    if iChal <> '' then iString += iChal;
    iString += '}';

    if iChalIDX = 0 then
    begin
      PushLines( 0 );
      // Pages 1-9 are difficulties, higher ones are challenges.
      if iDiff in [1..9] then
        PushLines( iDiff );
    end
    else PushLines( iChalIDX + 10 );
  end;

begin
  FillChar( iPages, Sizeof( iPages ), 0 );
  iChals := TIntHashMap.Create;
  if FLua.Defined(['chal','__counter']) then
  begin
    iCCount := FLua.Get(['chal','__counter']);
    for iCount := 1 to iCCount do
      iChals[ FLua.Get(['chal',iCount,'abbr']) ] := iCount;
  end;

  iAmount := FScore.Entries;
  for iCount := 1 to iAmount do
    AddEntry( FScore[ iCount ], iCount = FScore.LastEntry, False );
  if FUnranked <> nil then
    AddEntry( TScoreEntry( FUnranked.DocumentElement ), True, True );

  iHeader := '';
  Result := TPagedReport.Create( 'Hall of fame', True );
  if iPages[0] <> nil
    then Result.Add( iPages[0], '', iHeader )
    else Result.Add( '', iHeader );
  for iCount := 1 to 9 do
    if iPages[iCount] <> nil then
      Result.Add( iPages[iCount], FLua.Get(['diff',iCount,'code']), iHeader );
  for iCount := 10 to 99 do
    if iPages[iCount] <> nil then
      Result.Add( iPages[iCount], FLua.Get(['chal',iCount - 10,'abbr']), iHeader );
  FreeAndNil( iChals );
end;

constructor THOF.Create( aLua : TLua; const aPaths : TGamePaths );
var iScorePath : Ansistring;
begin
  inherited Create;
  FLua := aLua;
  iScorePath := aPaths.ScorePath;
  if iScorePath = '' then iScorePath := aPaths.ModuleUserPath;
  FScore := TScoreFile.Create( iScorePath + ScoreFile, MaxHOFEntries );
  FScore.SetCRC( '344ef'+{ModuleID+}'3321', '738af'+{ModuleID+}'92-5' );
  FScore.SetBackup( iScorePath+'backup'+PathDelim, ScoreBackups );
  FScore.Lock;
  try
    FScore.Load;
  finally
    FScore.Unlock;
  end;

  FPlayerInfo := TVXMLDataFile.Create( aPaths.ModuleUserPath + PlayerFile, 'player' );
  FPlayerInfo.SetCRC( '344ef'+{ModuleID+}'3321', '738af'+{ModuleID+}'92-5' );
  FPlayerInfo.SetBackup(  aPaths.ModuleUserPath + 'backup'+PathDelim, PlayerBackups );
  FPlayerInfo.Load;

end;

function THOF.GameResultBetter( const ResultOld, ResultNew : String ) : boolean;
  function NameToVal( const Str : String ) : DWord;
  begin
    if Length(Str) = 0 then Exit(0);
    if Pos(':',Str) <> 0 then Exit( StrToInt(ExtractDelimited( 2, Str, [':'] ) ) );
    if Str = 'sacrifice' then Exit( 10000 );
    if Str = 'win'       then Exit( 20000 );
    if Str = 'final'     then Exit( 30000 );
    Exit(0);
  end;
begin
  if ResultOld = ResultNew then Exit(False);
  Exit( NameToVal( ResultOld ) < NameToVal( ResultNew ) );
end;

function THOF.GameResultAtLeast(const ResultAtLeast, ResultNew : String): boolean;
  function NameToVal( const Str : String ) : DWord;
  begin
    if Length(Str) = 0 then Exit(0);
    if Pos(':',Str) <> 0 then Exit( StrToInt(ExtractDelimited( 2, Str, [':'] ) ) );
    if Str = 'sacrifice' then Exit( 10000 );
    if Str = 'win'       then Exit( 20000 );
    if Str = 'final'     then Exit( 30000 );
    Exit(0);
  end;
begin
  if ResultAtLeast = ResultNew then Exit(True);
  Exit( NameToVal( ResultNew ) >= NameToVal( ResultAtLeast ) );
end;

function THOF.IncreaseXMLCount( aContainer : TDOMElement; const aElementID : string; const aID : string; aAmount : DWord ) : TDOMElement;
var iXMLElement  : TDOMElement;
begin
  if aAmount = 0 then Exit( nil );
  iXMLElement := FPlayerInfo.XML.GetElement(aElementID + '[@id="'+aID+'"]', aContainer);
  if iXMLElement = nil then
  begin
    iXMLElement := aContainer.OwnerDocument.CreateElement( aElementID );
    iXMLElement.SetAttribute( 'id', aID );
    iXMLElement.SetAttribute( 'count', IntToStr( aAmount ) );
    aContainer.AppendChild( iXMLElement );
  end
  else
    iXMLElement.SetAttribute('count', IntToStr(StrToIntDef(iXMLElement.GetAttribute('count'),0) + LongInt(aAmount)));
  Exit( iXMLElement );
end;

function THOF.IncreaseXMLCount( aContainer : TDOMElement; const aElementID : string; aAmount : DWord ) : TDOMElement;
var iXMLElement  : TDOMElement;
    iCurrent     : LongInt;
begin
  iXMLElement := TDOMElement(aContainer.FindNode(aElementID));
  if iXMLElement = nil then
  begin
    iXMLElement := aContainer.OwnerDocument.CreateElement(aElementID);
    iXMLElement.SetAttribute('count','0');
    aContainer.AppendChild( iXMLElement );
  end;
  iCurrent     := StrToIntDef(iXMLElement.GetAttribute('count'),0);
  iXMLElement.SetAttribute('count',IntToStr(iCurrent + LongInt(aAmount)));

  Exit( iXMLElement );
end;

procedure THOF.Add( aPlayer : TPlayer; aDifficulty : Integer; aGameWon : Boolean;
    const aChallenge, aLevelAbbr : AnsiString );
var iXMLElement     : TDOMElement;
    iXMLSubElement  : TDOMElement;
    iXMLEntry       : TDOMElement;
    iScoreEntry     : TScoreEntry;
    iDescription    : String;
    iGameResultID   : AnsiString;
    iString         : String;
    iGameResult     : String;
    iKills          : DWord;
    iChalAbbr       : String;
    iChalInc        : Integer;
    iDiffID         : String;
    iWeaponGroup    : AnsiString;
    iKillsEntry     : TKillTableIterator.TPairType;
    iKillTypesEntry : TKillTableEntryIterator.TPairType;

  function WeaponGroup( const aID : AnsiString ) : AnsiString;
  begin
    if aID = 'other' then Exit('other');
    if aID = 'melee' then Exit('weapon-melee');
    if FLua.Defined( ['items',aID,'group'] ) then
        Exit( 'weapon-'+FLua.Get( ['items',aID,'group'] ) )
    else
        Exit( 'other' );
  end;

begin
  iGameResultID := FLua.ProtectedCall([TDRLLua( FLua ).CoreModuleID,'GetResultId'],[]);
  iDiffID       := FLua.Get([ 'diff', aDifficulty, 'id' ]);
  iChalInc      := 0;
  iChalAbbr     := 'unchallenged';
  if aChallenge <> '' then
  begin
    iChalAbbr := FLua.Get(['chal',aChallenge,'abbr']);
    iChalInc := 1;
  end;

  iXMLEntry := IncreaseXMLCount( FPlayerInfo.XML.DocumentElement, 'deaths', 1 );
  IncreaseXMLCount( iXMLEntry, 'death', iChalAbbr, 1 );
  IncreaseXMLCount( iXMLEntry, 'death', iGameResultID, 1 );
  if (aPlayer.KilledBy <> '') and (aPlayer.KilledBy <> aPlayer.ID) then
    IncreaseXMLCount( iXMLEntry, 'death', aPlayer.KilledBy, 1 );

  // KILLS

  iXMLEntry := IncreaseXMLCount( FPlayerInfo.XML.DocumentElement, 'kills', aPlayer.FKills.Count );

  for iKillsEntry in aPlayer.FKills do
  begin
    iKills := iKillsEntry.Value.Count;
    if iKills = 0 then Continue;

    iXMLElement := IncreaseXMLCount( iXMLEntry, 'killbeing', iKillsEntry.Key, iKills );
    IncreaseXMLCount( iXMLElement, 'killtype', iDiffID, iKills );

    for iKillTypesEntry in iKillsEntry.Value do
    begin
      iWeaponGroup := WeaponGroup(iKillTypesEntry.Key);
      IncreaseXMLCount( iXMLElement, 'killtype', iWeaponGroup, iKillTypesEntry.Value );
      IncreaseXMLCount( iXMLEntry, 'killtype', iWeaponGroup, iKillTypesEntry.Value );
      if (iKillTypesEntry.Key <> 'melee') and (iKillTypesEntry.Key <> 'other') then
        IncreaseXMLCount( iXMLEntry, 'killtype', iKillTypesEntry.Key, iKillTypesEntry.Value );
    end;
  end;

  IncreaseXMLCount( iXMLEntry, 'killtype', iDiffID, aPlayer.FKills.Count );
  IncreaseXMLCount( iXMLEntry, 'killtype', iChalAbbr, aPlayer.FKills.Count );

  // GAMES
  iGameResult := FLua.ProtectedCall([TDRLLua( FLua ).CoreModuleID,'GetShortResultId'],[iGameResultID,aPlayer.Level_Index]);
  iXMLEntry := IncreaseXMLCount( FPlayerInfo.XML.DocumentElement, 'games', 1 );
  if aGameWon then
  begin
    IncreaseXMLCount( iXMLEntry, 'win', iGameResult, 1 );
    IncreaseXMLCount( iXMLEntry, 'win', 'total', 1 );
  end;
  iXMLElement := IncreaseXMLCount( iXMLEntry, 'game', iDiffID, 1 );
  iString := iXMLElement.GetAttribute('max');
  if GameResultBetter( iString, iGameResult ) then iXMLElement.SetAttribute('max',iGameResult);
  if aGameWon then
  begin
    IncreaseXMLCount( iXMLElement, 'win', iGameResult, 1 );
    IncreaseXMLCount( iXMLElement, 'win', 'total', 1 );
  end;

  // CHALLENGES
  iXMLEntry := IncreaseXMLCount( FPlayerInfo.XML.DocumentElement, 'challenges', iChalInc );
  iXMLElement := IncreaseXMLCount( iXMLEntry, 'challenge', iChalAbbr, 1 );
  iString := iXMLElement.GetAttribute('max');
  if GameResultBetter( iGameResult, iString ) then iXMLElement.SetAttribute('max',iGameResult);
  if aGameWon then
  begin
    IncreaseXMLCount( iXMLElement, 'win', iGameResult, 1 );
    IncreaseXMLCount( iXMLElement, 'win', 'total', 1 );
  end;
  iXMLSubElement := IncreaseXMLCount( iXMLElement, 'game', iDiffID, 1 );
  iString := iXMLSubElement.GetAttribute('max');
  if GameResultBetter( iString, iGameResult ) then iXMLSubElement.SetAttribute('max',iGameResult);
  if aGameWon then
  begin
    IncreaseXMLCount( iXMLSubElement, 'win', iGameResult, 1 );
    IncreaseXMLCount( iXMLSubElement, 'win', 'total', 1 );
  end;

  iDescription := FLua.ProtectedCall([TDRLLua( FLua ).CoreModuleID,'GetResultDescription'],[iGameResultID,true]);

  FreeAndNil( FUnranked );
  FScore.Lock;
  try
    FScore.Load;
    iScoreEntry := FScore.Add( aPlayer.Score );
    if iScoreEntry = nil then
    begin
      FUnranked   := TXMLDocument.Create;
      iScoreEntry := FUnranked.CreateElement('entry');
      FUnranked.AppendChild( iScoreEntry );
      iScoreEntry.SetAttribute('score', IntToStr(aPlayer.Score) );
    end;
    iScoreEntry.SetAttribute('name', aPlayer.Name );
    iScoreEntry.SetAttribute('level', IntToStr(aPlayer.ExpLevel) );
    if aLevelAbbr <> ''
      then iScoreEntry.SetAttribute('depth', aLevelAbbr )
      else iScoreEntry.SetAttribute('depth', IntToStr(aPlayer.Level_Index) );
    iScoreEntry.SetAttribute('klass', FLua.Get(['klasses',aPlayer.Klass,'id']) );
    iScoreEntry.SetAttribute('killed', iDescription );
    iScoreEntry.SetAttribute('difficulty', IntToStr(aDifficulty) );
    if aChallenge <> '' then
      iScoreEntry.SetAttribute('challenge', FLua.Get(['chal',aChallenge,'abbr']) );
    if FUnranked = nil then FScore.Save;
  finally
    FScore.Unlock;
  end;
end;

function THOF.RankCheck( aStore : TStoreInterface; out aResult : THOFRank ) : Boolean;
var iSize   : Integer;
    iValues : array of Integer;
    i       : Integer;
    iPair   : TLuaIndexVariant;
begin
  iSize := FLua.GetTableSize( 'ranks' );

  Initialize( aResult );
  Initialize( iValues );
  SetLength( aResult.Data, iSize );
  SetLength( iValues, iSize );

  i := 0;
  with FLua.GetTable(['ranks']) do
  try
    for iPair in IndexVariants do
    begin
      aResult.Data[i].ID    := iPair.Value;
      iValues[i]            := GetRank( aResult.Data[i].ID );
      aResult.Data[i].Value := iValues[i];
      Inc( i );
    end;
  finally
    Free;
  end;

  try
    for i := 0 to iSize-1 do
      while CheckRank(aResult.Data[i].ID,iValues[i]) do
        Inc(iValues[i]);
  except
    on e : EDOMError do
      Log( e.Message );
  end;

  RankCheck := False;
  for i := 0 to iSize-1 do
  begin
    if iValues[i] = aResult.Data[i].Value
      then aResult.Data[i].Value := 0
      else begin
        aResult.Data[i].Value := iValues[i];
        if aStore.IsInitialized then
          HandleAchievements( aStore, aResult.Data[i].ID, iValues[i] );
        RankCheck := True;
      end;
    SetRank(aResult.Data[i].ID,iValues[i]);
  end;
end;

destructor THOF.Destroy;
begin
  FreeAndNil( FUnranked );
  FreeAndNil( FScore );
  FreeAndNil( FPlayerInfo );
  inherited Destroy;
end;

procedure THOF.Save( aElapsedSeconds : DWord );
begin
  IncreaseXMLCount( FPlayerInfo.XML.DocumentElement, 'time', aElapsedSeconds );
  FPlayerInfo.Save;
end;

function THOF.GetRankReqCount(const aRankArray: AnsiString; aRankLevel: DWord ): DWord;
begin
  Exit( FLua.GetTableSize( [ 'ranks', aRankArray, aRankLevel+1, 'reqs' ] ) );
end;

function THOF.GetRankReqDescription(const aRankArray: AnsiString; aRankLevel: DWord; aRankReq: DWord): AnsiString;
var iAmount : DWord;
    iParam  : Variant;
    iParam2 : Variant;
    iReq    : AnsiString;
begin
  with FLua.GetTable( [ 'ranks', aRankArray, aRankLevel+1, 'reqs', aRankReq ] ) do
  try
    iParam  := GetField( 'param' );
    if not IsNil( 'param2' ) then
      iParam2 := GetField( 'param2' );
    iAmount := GetInteger( 'amount', 1 );
    iReq    := GetString( 'req' );
  finally
    Free;
  end;
  Exit( FLua.ProtectedCall( ['requirements', iReq, 'description'], [iAmount, iParam, iParam2] ) );
end;

function THOF.IsRankReqCompleted(const aRankArray: AnsiString; aRankLevel: DWord; aRankReq: DWord): Boolean;
var iAmount : DWord;
    iParam  : Variant;
    iParam2 : Variant;
    iReq    : AnsiString;
begin
  with FLua.GetTable( [ 'ranks', aRankArray, aRankLevel+1, 'reqs', aRankReq ] ) do
  try
    iParam  := GetField( 'param' );
    if not IsNil( 'param2' ) then
      iParam2 := GetField( 'param2' );
    iAmount := GetInteger( 'amount', 1 );
    iReq    := GetString( 'req' );
  finally
    Free;
  end;
  Exit( FLua.ProtectedCall( ['requirements', iReq, 'progress'], [iParam,iParam2] ) >= iAmount );
end;

function THOF.GetRankReqCurrent(const aRankArray: AnsiString; aRankLevel: DWord; aRankReq: DWord): DWord;
var iParam  : Variant;
    iParam2 : Variant;
    iReq    : AnsiString;
begin
  with FLua.GetTable( [ 'ranks', aRankArray, aRankLevel+1, 'reqs', aRankReq ] ) do
  try
    iParam  := GetField( 'param' );
    if not IsNil( 'param2' ) then
      iParam2 := GetField( 'param2' );
    iReq    := GetString( 'req' );
  finally
    Free;
  end;
  Exit( FLua.ProtectedCall( ['requirements', iReq, 'progress'], [iParam,iParam2] ) );
end;

function THOF.GetRankReqTotal(const aRankArray: AnsiString; aRankLevel: DWord; aRankReq: DWord): DWord;
begin
  Exit( FLua.Get( [ 'ranks', aRankArray, aRankLevel+1, 'reqs', aRankReq, 'amount' ], 1 ) );
end;

function THOF.CheckRank( const aRankArray : Ansistring; aCurrent : Integer ) : boolean;
var iCount : DWord;
begin
  if aCurrent+1 >= FLua.Get(['ranks', aRankArray, '__counter'],0) then Exit( False );
  iCount := GetRankReqCount( aRankArray, aCurrent+1 );
  if iCount = 0 then Exit( True );
  for iCount := 1 to iCount do
    if not IsRankReqCompleted( aRankArray, aCurrent+1, iCount ) then Exit( False );
  Exit( True );
end;

function THOF.GetRankAchievements( const aRankArray : Ansistring; aRankLevel : Integer ) : TAnsiStringArray;
var iCount : Integer;
    iAch   : AnsiString;
    i      : Integer;
begin
  // Player data may record a rank beyond the current table.
  iCount := FLua.Get( ['ranks', aRankArray, '__counter'], 0 );
  aRankLevel := Min( aRankLevel, iCount - 1 );
  Result := nil;
  SetLength( Result, Max( aRankLevel, 0 ) );
  iCount := 0;
  for i := 1 to aRankLevel do
  begin
    iAch := FLua.Get( [ 'ranks', aRankArray, i+1, 'achievement' ], '' );
    if iAch = '' then Continue;
    Result[iCount] := iAch;
    Inc( iCount );
  end;
  SetLength( Result, iCount );
end;

procedure THOF.HandleAchievements( aStore : TStoreInterface; const aRankArray : Ansistring; aRankLevel : Integer );
var iAch : AnsiString;
begin
  for iAch in GetRankAchievements( aRankArray, aRankLevel ) do
    if aStore.SetAchievement( iAch ) then
      Log( LOGINFO, iAch+' awarded!');
end;

function THOF.GetEarnedAchievements : TAnsiStringArray;
var iCount   : Integer;
    iBadges  : Integer;
    iPair    : TLuaIndexVariant;
    iAch     : AnsiString;
    i        : Integer;

  procedure Push( const aID : AnsiString );
  begin
    if iCount = Length( Result ) then
      SetLength( Result, Max( 16, 2 * iCount ) );
    Result[iCount] := aID;
    Inc( iCount );
  end;

begin
  Result := nil;
  iCount := 0;

  // Badge levels are independent; each badge is checked by its own record.
  iBadges := FLua.Get( ['badges','__counter'], 0 );
  for i := 1 to iBadges do
    with FLua.GetTable( ['badges', i] ) do
    try
      iAch := GetString( 'achievement', '' );
      if ( iAch <> '' ) and ( GetCounted( 'badges', 'badge', GetString( 'id' ) ) > 0 ) then
        Push( iAch );
    finally
      Free;
    end;

  // A rank requires all lower ranks, so the recorded rank earns the
  // achievements of every level up to it.
  with FLua.GetTable( ['ranks'] ) do
  try
    for iPair in IndexVariants do
      for iAch in GetRankAchievements( iPair.Value, GetRank( iPair.Value ) ) do
        Push( iAch );
  finally
    Free;
  end;

  SetLength( Result, iCount );
end;

function LuaHOF( L : PLua_State ) : THOF; inline;
begin
  Exit( THOF( lua_touserdata( L, lua_upvalueindex( 1 ) ) ) );
end;

function lua_player_data_count( L : PLua_State ) : Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init( L );
  iState.Push( LongInt(LuaHOF( L ).GetCount( iState.ToString( 1 ) )) );
  Result := 1;
end;

function lua_player_data_child_count( L : PLua_State ) : Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init( L );
  iState.Push( LongInt(LuaHOF( L ).GetChildCount( iState.ToString( 1 ) )) );
  Result := 1;
end;

function lua_player_data_get_counted( L : PLua_State ) : Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init( L );
  iState.Push( LongInt(LuaHOF( L ).GetCounted( iState.ToString( 1 ), iState.ToString( 2 ), iState.ToString( 3 ) ) ) );
  Result := 1;
end;

function lua_player_data_add_counted( L : PLua_State ) : Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init( L );
  iState.Push( Boolean(LuaHOF( L ).AddCounted( iState.ToString( 1 ), iState.ToString( 2 ), iState.ToString( 3 ), iState.ToInteger( 4,1 ) ) ) );
  Result := 1;
end;

function lua_player_data_get_rank( L : PLua_State ) : Integer; cdecl;
var iState : TLuaGameStack;
begin
  iState.Init( L );
  iState.Push( LuaHOF( L ).GetRank( iState.ToString( 1 ) ) );
  Result := 1;
end;

const lua_player_data_lib : array[0..5] of luaL_Reg = (
    ( name : 'count';       func : @lua_player_data_count),
    ( name : 'child_count'; func : @lua_player_data_child_count),
    ( name : 'get_counted'; func : @lua_player_data_get_counted),
    ( name : 'add_counted'; func : @lua_player_data_add_counted),
    ( name : 'get_rank';    func : @lua_player_data_get_rank),
    ( name : nil;           func : nil; )
);

procedure THOF.RegisterLuaAPI( aLua : TLua );
begin
  lua_pushlightuserdata( aLua.Raw, Self );
  aLua.Register( 'player_data', lua_player_data_lib, 1 );
end;

end.
