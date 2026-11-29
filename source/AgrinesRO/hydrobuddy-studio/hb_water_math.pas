unit hb_water_math;
{$mode objfpc}{$H+}{$codepage utf8}
interface
uses Classes, SysUtils;
procedure RunNativeMath(const InputName, OutputName: String);
implementation
uses Math;

function Num(const S: String): Double;
begin
  if not TryStrToFloat(S, Result) then raise Exception.Create('Invalid numeric value');
  if IsNan(Result) or IsInfinite(Result) or (Result < 0) then
    raise Exception.Create('Nonnegative finite numeric value required');
end;

function FiniteText(V: Double): String;
begin
  if IsNan(V) or IsInfinite(V) or (V < 0) then
    raise Exception.Create('Nonnegative finite numeric result required');
  Result := FloatToStrF(V, ffGeneral, 17, 0);
end;

function ConvertWater(const Name, U: String; V, Density: Double; out Element: String): Double;
var M, F: Double; Z: Integer;
begin
  case Name of
    'NO3': begin Element := 'NO3_N'; M := 62.0049; F := 14.0067/62.0049; Z := 1; end;
    'NH4': begin Element := 'NH4_N'; M := 18.0385; F := 14.0067/18.0385; Z := 1; end;
    'SO4': begin Element := 'S'; M := 96.06; F := 32.065/96.06; Z := 2; end;
    'PO4': begin Element := 'P'; M := 94.9714; F := 30.9738/94.9714; Z := 0; end;
    'NO3_N': begin Element := 'NO3_N'; M := 14.0067; F := 1; Z := 1; end;
    'NH4_N': begin Element := 'NH4_N'; M := 14.0067; F := 1; Z := 1; end;
    'NO3-N': begin Element := 'NO3_N'; M := 14.0067; F := 1; Z := 1; end;
    'NH4-N': begin Element := 'NH4_N'; M := 14.0067; F := 1; Z := 1; end;
    'SO4-S': begin Element := 'S'; M := 32.065; F := 1; Z := 2; end;
    'PO4-P': begin Element := 'P'; M := 30.9738; F := 1; Z := 0; end;
    'P': begin Element := 'P'; M := 30.9738; F := 1; Z := 0; end;
    'K': begin Element := 'K'; M := 39.0983; F := 1; Z := 1; end;
    'Ca': begin Element := 'Ca'; M := 40.078; F := 1; Z := 2; end;
    'Mg': begin Element := 'Mg'; M := 24.305; F := 1; Z := 2; end;
    'Na': begin Element := 'Na'; M := 22.98977; F := 1; Z := 1; end;
    'Cl': begin Element := 'Cl'; M := 35.45; F := 1; Z := 1; end;
    'S': begin Element := 'S'; M := 32.065; F := 1; Z := 0; end;
    'Fe': begin Element := 'Fe'; M := 55.845; F := 1; Z := 0; end;
    'Mn': begin Element := 'Mn'; M := 54.938; F := 1; Z := 0; end;
    'Zn': begin Element := 'Zn'; M := 65.38; F := 1; Z := 0; end;
    'Cu': begin Element := 'Cu'; M := 63.546; F := 1; Z := 0; end;
    'B': begin Element := 'B'; M := 10.81; F := 1; Z := 0; end;
    'Mo': begin Element := 'Mo'; M := 95.95; F := 1; Z := 0; end;
    'Si': begin Element := 'Si'; M := 28.085; F := 1; Z := 0; end;
    else raise Exception.Create('Unsupported water analyte: '+Name);
  end;
  case U of
    'mg/L': ;
    'ug/L': V := V/1000;
    'mmol/L': V := V*M;
    'µmol/L', 'μmol/L', 'umol/L': V := V*(M/1000);
    'ppm': begin
      if Density <= 0 then raise Exception.Create('Positive water density required');
      V := V*Density;
    end;
    'meq/L': begin
      if Z = 0 then raise Exception.Create('Ambiguous equivalent basis for '+Name);
      V := V*(M/Z);
    end;
    else raise Exception.Create('Unsupported concentration unit');
  end;
  Result := V*F;
end;

function ECValue(const U: String; V: Double): Double;
begin
  case U of
    'dS/m', 'mS/cm': Result := V;
    'µS/cm', 'μS/cm', 'uS/cm': Result := V*0.001;
    'mS/m': Result := V*0.01;
    else raise Exception.Create('Invalid EC unit');
  end;
end;

function ReferenceLimit20(const Formula: String): Double;
begin
  // Existing NPKTools reference, grams of named salt per litre of water at 20 C.
  case Formula of
    'KNO3': Result := 316;
    'Ca(NO3)2.4H2O': Result := 1290;
    'MgSO4.7H2O': Result := 710;
    'Mg(NO3)2.6H2O': Result := 420;
    'KH2PO4': Result := 226;
    'K2HPO4': Result := 1490;
    'NH4H2PO4': Result := 383;
    'Ca(H2PO4)2.H2O': Result := 18;
    'Na2B4O7.10H2O': Result := 51;
    '(NH4)H2PO4': Result := 383;
    'K2SO4': Result := 111;
    '(NH4)2SO4': Result := 754;
    'NH4NO3': Result := 1920;
    'NH4Cl': Result := 372;
    'KCl': Result := 344;
    'CO(NH2)2': Result := 1080;
    'H3BO3': Result := 49;
    'CuSO4.5H2O': Result := 320;
    'FeSO4.7H2O': Result := 256;
    'ZnSO4.H2O': Result := 350;
    'Na2MoO4.2H2O': Result := 840;
    else Result := 0;
  end;
end;

// Independent fertilizer mass ledger, not an alternative recipe optimizer.
// The composition is the existing native DBF mass percentage and purity basis.
function FertilizerContribution(const Kg, Litres, Purity, MassPercent: Double): Double;
begin
  if Litres <= 0 then raise Exception.Create('Positive volume required');
  if (Purity <= 0) or (Purity > 1) then raise Exception.Create('Invalid native purity');
  if MassPercent > 100 then raise Exception.Create('Invalid elemental mass percentage');
  Result := Kg*1e6/Litres*Purity*MassPercent/100;
end;

function SignedFiniteText(V: Double): String;
begin
  if IsNan(V) or IsInfinite(V) then
    raise Exception.Create('Finite ledger difference required');
  Result := FloatToStrF(V, ffGeneral, 17, 0);
end;

// Stock delivery audit: use measured finished stock volume and injection rate.
// No assumption of measured delivery beyond the supplied inputs.
function StockDelivery(const Fields: TStrings): String;
var
  Volume, StockL, Rate, Injected, Fraction, Delivered, TotalInjected: Double;
  TankCount, MaterialCount, I, J, P, Index: Integer;
  Tank, Material, Details: String;
  Tanks, Names, TankNames: TStringList;
  Masses: array of Double;
begin
  if Fields.Count < 3 then raise Exception.Create('Invalid stock delivery input');
  Volume := Num(Fields[1]);
  if Volume <= 0 then raise Exception.Create('Positive final volume required');
  TankCount := StrToInt(Fields[2]);
  if (TankCount < 1) or (TankCount > 8) then
    raise Exception.Create('Specify one to eight named stocks A through H');
  Tanks := TStringList.Create;
  Names := TStringList.Create;
  TankNames := TStringList.Create;
  try
    Tanks.CaseSensitive := True;
    Names.CaseSensitive := True;
    TankNames.CaseSensitive := True;
    P := 3; TotalInjected := 0; Details := '';
    for I := 1 to TankCount do begin
      if Fields.Count-P < 4 then raise Exception.Create('Incomplete stock tank input');
      Tank := Fields[P];
      if (Length(Tank) <> 1) or (Pos(Tank,'ABCDEFGH') = 0) or
         (Tanks.IndexOf(Tank) >= 0) then raise Exception.Create('Invalid stock tank identity');
      Tanks.Add(Tank);
      StockL := Num(Fields[P+1]); Rate := Num(Fields[P+2]);
      MaterialCount := StrToInt(Fields[P+3]); Inc(P,4);
      if (MaterialCount < 0) or (MaterialCount > (Fields.Count-P) div 2) then
        raise Exception.Create('Invalid stock material count');
      if StockL <= 0 then raise Exception.Create('Positive finished stock volume required');
      Injected := Rate*Volume/1000;
      if Injected > StockL+1e-9 then raise Exception.Create('Injection exceeds prepared stock: '+Tank);
      TotalInjected := TotalInjected+Injected;
      Fraction := Injected/StockL;
      Details := Details+#9+Tank+#9+FiniteText(Injected)+#9+IntToStr(MaterialCount);
      TankNames.Clear;
      for J := 1 to MaterialCount do begin
        Material := Fields[P];
        if (Material = '') or (TankNames.IndexOf(Material) >= 0) then
          raise Exception.Create('Invalid stock material identity');
        TankNames.Add(Material);
        Delivered := Num(Fields[P+1])*Fraction;
        Details := Details+#9+Material+#9+FiniteText(Delivered);
        Index := Names.IndexOf(Material);
        if Index < 0 then begin
          Index := Names.Add(Material);
          SetLength(Masses,Names.Count);
          Masses[Index] := 0;
        end;
        Masses[Index] := Masses[Index]+Delivered;
        Inc(P,2);
      end;
    end;
    if P <> Fields.Count then raise Exception.Create('Unexpected stock delivery input');
    if TotalInjected > Volume+1e-9 then raise Exception.Create('Total injection exceeds final volume');
    Result := FiniteText(TotalInjected)+Details+#9+IntToStr(Names.Count);
    for I := 0 to Names.Count-1 do
      Result := Result+#9+Names[I]+#9+FiniteText(Masses[I]);
  finally
    TankNames.Free; Names.Free; Tanks.Free;
  end;
end;

// Preserve the existing bounded search: original order, then one exclusion,
// then two exclusions. Inventory-zero materials never enter the solver.
function InventoryBundles(const Fields: TStrings): String;
const CandidateLimit = 12;
var N, I, J, K, Count, ActiveCount: Integer;
    Active: array of Integer;
    Body: String;
    procedure AddBundle(A, B: Integer);
    var L, Size: Integer;
    begin
      if Count >= CandidateLimit then Exit;
      Size := ActiveCount;
      if A >= 0 then Dec(Size);
      if B >= 0 then Dec(Size);
      if Size <= 0 then Exit;
      Inc(Count);
      Body := Body+#9+IntToStr(Size);
      for L := 0 to ActiveCount-1 do
        if (L <> A) and (L <> B) then
          Body := Body+#9+IntToStr(Active[L]);
    end;
begin
  if Fields.Count < 2 then raise Exception.Create('Invalid inventory input');
  N := StrToInt(Fields[1]);
  if (N < 1) or (Fields.Count-2 <> N) then
    raise Exception.Create('Invalid inventory count');
  SetLength(Active,N);
  ActiveCount := 0; Count := 0; Body := '';
  for I := 0 to N-1 do
    if Num(Fields[2+I]) > 0 then begin
      Active[ActiveCount] := I; Inc(ActiveCount);
    end;
  AddBundle(-1,-1);
  if ActiveCount > 1 then
    for J := 0 to ActiveCount-1 do begin
      AddBundle(J,-1);
      if Count >= CandidateLimit then Break;
    end;
  if (ActiveCount > 2) and (Count < CandidateLimit) then
    for J := 0 to ActiveCount-2 do begin
      for K := J+1 to ActiveCount-1 do begin
        AddBundle(J,K);
        if Count >= CandidateLimit then Break;
      end;
      if Count >= CandidateLimit then Break;
    end;
  Result := IntToStr(CandidateLimit)+#9+IntToStr(Count)+Body;
end;

// Exact binary-to-microkg ties-to-even quantization for positive Double
// masses below 2^33 kg. Above that the binary ULP already exceeds 1e-6.
// Avoid rounding a rounded product at decimal halfway points.
function InventoryMassKey(V: Double): String;
var Bits, Mantissa, LowProduct, HighProduct, Carry, Q: QWord;
    Limb: array[0..2] of QWord;
    E, Shift, B: Integer;
    Lower: Boolean;
    function BitAt(Index: Integer): Boolean;
    begin
      if (Index < 0) or (Index >= 96) then Exit(False);
      Result := ((Limb[Index div 32] shr (Index mod 32)) and 1) <> 0;
    end;
begin
  if V >= 8589934592.0 then Exit('L'+FiniteText(V));
  Move(V,Bits,SizeOf(Bits));
  E := (Bits shr 52) and $7FF;
  Mantissa := Bits and QWord($000FFFFFFFFFFFFF);
  if E > 0 then Mantissa := Mantissa or QWord($0010000000000000)
  else E := 1;
  // 1,000,000 = 15,625 * 2^6; the exact product is at most 67 bits.
  LowProduct := (Mantissa and QWord($FFFFFFFF))*15625;
  HighProduct := (Mantissa shr 32)*15625;
  Limb[0] := LowProduct and QWord($FFFFFFFF);
  Carry := (LowProduct shr 32)+(HighProduct and QWord($FFFFFFFF));
  Limb[1] := Carry and QWord($FFFFFFFF);
  Limb[2] := (HighProduct shr 32)+(Carry shr 32);
  Shift := 1069-E;
  Q := 0;
  if Shift < 96 then
    for B := 95 downto Shift do begin
      Q := Q shl 1;
      if BitAt(B) then Q := Q or 1;
    end;
  if BitAt(Shift-1) then begin
    Lower := False;
    for B := 0 to Shift-2 do
      if BitAt(B) then begin Lower := True; Break; end;
    if Lower or ((Q and 1) <> 0) then Inc(Q);
  end;
  Result := 'Q'+UIntToStr(Q);
end;

// Check actual native solver output against supplied inventory and bounds.
// All decisions and duplicate mass quantization belong to this worker.
function InventoryCheck(const Fields: TStrings): String;
var N, M, I, P, SeenCount, VCount: Integer;
    Id, Signature, Violations: String;
    Kg, Available, Lo, Hi, Actual: Double;
    Insufficient, Duplicate: Boolean;
begin
  if Fields.Count < 4 then raise Exception.Create('Invalid candidate check input');
  N := StrToInt(Fields[1]); M := StrToInt(Fields[2]); SeenCount := StrToInt(Fields[3]);
  if (N < 1) or (M < 0) or (SeenCount < 0) or
     (N > (Fields.Count-4) div 3) or (M > (Fields.Count-4) div 4) or
     (SeenCount > Fields.Count-4) or (Fields.Count <> 4+3*N+4*M+SeenCount) then
    raise Exception.Create('Invalid candidate check count');
  P := 4; Insufficient := False; Signature := 'S';
  for I := 1 to N do begin
    Id := Fields[P]; Kg := Num(Fields[P+1]); Available := Num(Fields[P+2]);
    if Id = '' then raise Exception.Create('Missing candidate material identity');
    if Kg > Available+1e-9 then Insufficient := True;
    if Kg > 0 then Signature := Signature+IntToStr(Length(Id))+':'+Id+':'+InventoryMassKey(Kg)+';';
    Inc(P,3);
  end;
  VCount := 0; Violations := '';
  for I := 1 to M do begin
    Id := Fields[P]; Actual := Num(Fields[P+1]); Lo := Num(Fields[P+2]); Hi := Num(Fields[P+3]);
    if Lo > Hi then raise Exception.Create('Invalid element limits: '+Id);
    if (Actual < Lo) or (Actual > Hi) then begin
      Inc(VCount);
      Violations := Violations+#9+Id+#9+FiniteText(Actual)+#9+FiniteText(Lo)+#9+FiniteText(Hi);
    end;
    Inc(P,4);
  end;
  Duplicate := False;
  for I := 0 to SeenCount-1 do
    if Fields[P+I] = Signature then Duplicate := True;
  if Insufficient then Result := 'STOCK'
  else if VCount > 0 then Result := 'LIMITS'+#9+IntToStr(VCount)+Violations
  else if Duplicate then Result := 'DUPLICATE'
  else Result := 'ACCEPT'+#9+Signature;
end;

// Rank only candidates already accepted by the inventory and nutrient limits.
// Preserve the previous cost-first, absolute deviation second, stable tie order.
function InventoryRank(const Fields: TStrings): String;
var N, Limit, I, J, K, P, Count, MaterialCount, ElementCount, Tmp: Integer;
    Mass, Price, Product, Deviation: Double;
    Costs, Errors: array[0..11] of Double;
    Order: array[0..11] of Integer;
begin
  if Fields.Count < 3 then raise Exception.Create('Invalid ranking input');
  N := StrToInt(Fields[1]); Limit := StrToInt(Fields[2]);
  if (N < 0) or (N > 12) or (Limit < 1) or (Limit > 3) then
    raise Exception.Create('Invalid ranking count');
  P := 3;
  for I := 0 to N-1 do begin
    if Fields.Count-P < 2 then raise Exception.Create('Incomplete ranking candidate');
    MaterialCount := StrToInt(Fields[P]);
    ElementCount := StrToInt(Fields[P+1]); Inc(P,2);
    if (MaterialCount < 1) or (MaterialCount > 200) or
       (ElementCount < 0) or (ElementCount > 16) or
       (MaterialCount > (Fields.Count-P) div 2) or
       (ElementCount > Fields.Count-P-2*MaterialCount) then
      raise Exception.Create('Invalid ranking candidate count');
    Costs[I] := 0; Errors[I] := 0; Order[I] := I;
    for J := 1 to MaterialCount do begin
      Mass := Num(Fields[P]); Price := Num(Fields[P+1]); Inc(P,2);
      Product := Mass*Price;
      Costs[I] := Costs[I]+Product;
    end;
    for J := 1 to ElementCount do begin
      if not TryStrToFloat(Fields[P],Deviation) then
        raise Exception.Create('Invalid nutrient deviation');
      if IsNan(Deviation) or IsInfinite(Deviation) then
        raise Exception.Create('Finite nutrient deviation required');
      Errors[I] := Errors[I]+Abs(Deviation);
      Inc(P);
    end;
    if IsNan(Costs[I]) or IsInfinite(Costs[I]) or
       IsNan(Errors[I]) or IsInfinite(Errors[I]) then
      raise Exception.Create('Finite ranking score required');
  end;
  if P <> Fields.Count then raise Exception.Create('Unexpected ranking data');
  // Stable insertion sort: exact ties retain the original candidate order.
  for I := 1 to N-1 do begin
    Tmp := Order[I]; J := I-1;
    while J >= 0 do begin
      K := Order[J];
      if not ((Costs[Tmp] < Costs[K]) or
         ((Costs[Tmp] = Costs[K]) and (Errors[Tmp] < Errors[K]))) then Break;
      Order[J+1] := K; Dec(J);
    end;
    Order[J+1] := Tmp;
  end;
  Count := N; if Count > Limit then Count := Limit;
  Result := IntToStr(Count);
  for I := 0 to Count-1 do begin
    K := Order[I];
    Result := Result+#9+IntToStr(K)+#9+FiniteText(Costs[K]);
  end;
end;

// Single-salt screening and composition incompatibility, not equilibrium chemistry.
function ScreenTank(const Fields: TStrings): String;
var WaterL, WorkingL, Load, MinimumWater, Pct: Double;
    N, I, P: Integer;
    HasCa, HasP, HasS, Complete, Exceeded: Boolean;
    Status, Kind, Dilution: String;
begin
  if Fields.Count < 4 then raise Exception.Create('Invalid tank screen input');
  WaterL := Num(Fields[1]); WorkingL := 0;
  if WaterL <= 0 then raise Exception.Create('Positive water volume required');
  if Fields[2] <> '-' then begin
    WorkingL := Num(Fields[2]);
    if (WorkingL <= 0) or (WaterL >= WorkingL) then
      raise Exception.Create('Concentrate water volume must be smaller than working solution volume');
  end;
  N := StrToInt(Fields[3]);
  if (N < 0) or (N > (Fields.Count-4) div 3) or (Fields.Count <> 4+3*N) then
    raise Exception.Create('Invalid tank screen material count');
  Load := 0; HasCa := False; HasP := False; HasS := False;
  Complete := True; Exceeded := False; P := 4;
  for I := 1 to N do begin
    Status := Fields[P]; Kind := Fields[P+1];
    if Kind = 'Ca' then HasCa := True
    else if Kind = 'P' then HasP := True
    else if Kind = 'S' then HasS := True
    else if Kind = 'PS' then begin HasP := True; HasS := True; end
    else if Kind <> '-' then raise Exception.Create('Invalid compatibility class');
    if (Status = 'unsupported_liquid') or (Status = 'missing_temperature_specific_data') then begin
      Complete := False;
      if Fields[P+2] <> '-' then raise Exception.Create('Unexpected material limit');
    end else if (Status = 'within_single_salt_reference') or (Status = 'exceeds_single_salt_limit') then begin
      Pct := Num(Fields[P+2]);
      Load := Load+Pct/100;
      if Status = 'exceeds_single_salt_limit' then Exceeded := True;
    end else raise Exception.Create('Invalid single-salt screen status');
    Inc(P,3);
  end;
  MinimumWater := WaterL*Load; Dilution := '-';
  if (WorkingL>0) and (MinimumWater>0) then Dilution := FiniteText(WorkingL/MinimumWater);
  if Exceeded or (HasCa and (HasP or HasS)) or (Load>1) then Status := 'requires_correction'
  else if not Complete then Status := 'insufficient_data'
  else Status := 'screening_only_mixture_not_verified';
  Result := FiniteText(100*Load)+#9+FiniteText(MinimumWater)+#9+Dilution+#9+Status+#9+
    IntToStr(Ord(HasCa and HasP))+#9+IntToStr(Ord(HasCa and HasS))+#9+
    IntToStr(Ord(Complete))+#9+IntToStr(Ord(100*Load>100));
end;

function ScreenAll(const Fields: TStrings): String;
var N, M, I, J, P, Count: Integer;
    Expected, Assigned, D, Lowest: Double;
    Risk, Complete, Known: Boolean;
    Flag, Dilution: String;
begin
  if Fields.Count < 3 then raise Exception.Create('Invalid combined tank input');
  N := StrToInt(Fields[1]); M := StrToInt(Fields[2]);
  if (N < 0) or (N > Fields.Count-3) or (M < 1) or (M > 8) then
    raise Exception.Create('Invalid combined tank count');
  P := 3;
  for I := 1 to N do begin
    if Fields.Count-P < 2 then raise Exception.Create('Incomplete recipe mass input');
    Expected := Num(Fields[P]); Count := StrToInt(Fields[P+1]); Inc(P,2);
    if (Count < 0) or (Count > 8) or (Count > Fields.Count-P) then
      raise Exception.Create('Invalid tank mass count');
    Assigned := 0;
    for J := 1 to Count do begin Assigned := Assigned+Num(Fields[P]); Inc(P); end;
    if Abs(Assigned-Expected)>Max(1e-8,1e-8*Max(Assigned,Expected)) then
      raise Exception.Create('Tank masses do not reconcile to final recipe');
  end;
  if Fields.Count-P <> 3*M then raise Exception.Create('Invalid combined screen summary');
  Risk := False; Complete := True; Known := False; Lowest := 0;
  for I := 1 to M do begin
    Flag := Fields[P];
    if (Flag<>'0') and (Flag<>'1') then raise Exception.Create('Invalid tank risk flag');
    Risk := Risk or (Flag='1');
    Flag := Fields[P+1];
    if (Flag<>'0') and (Flag<>'1') then raise Exception.Create('Invalid tank completeness flag');
    Complete := Complete and (Flag='1');
    if Fields[P+2]<>'-' then begin
      D := Num(Fields[P+2]);
      if (not Known) or (D<Lowest) then Lowest := D;
      Known := True;
    end;
    Inc(P,3);
  end;
  Dilution := '-'; if Known then Dilution := FiniteText(Lowest);
  Result := IntToStr(Ord(Risk))+#9+Dilution+#9+IntToStr(Ord(Complete));
end;

procedure RunNativeMath(const InputName, OutputName: String);
var Input, Output, Fields: TStringList; I, J, K, N: Integer;
    Element, Adjusted, Mixed, Price: String; V, D, Share, ShareTotal, Quantity, CostTotal: Double;
    CompleteCost, HasCa, HasP, HasS, Liquid, CompleteScreen, Exceeded, Incompatible: Boolean;
    Limit, KnownLoad, MinimumWater, Working: Double;
    Status, SourceKind, LimitText, PercentText, DilutionText: String;
    Totals: array[0..15] of Double;
    WaterCount, FertilizerCount: Integer;
    WaterTotal, FertilizerTotal, ElementTotal, Difference, Goal: Double;
begin
  DefaultFormatSettings.DecimalSeparator := '.';
  Input := TStringList.Create; Output := TStringList.Create; Fields := TStringList.Create;
  try
    try
      Fields.StrictDelimiter := True; Fields.Delimiter := #9; Fields.QuoteChar := #0;
      Input.LoadFromFile(InputName);
      for I := 0 to Input.Count-1 do begin
        Fields.DelimitedText := Input[I];
        if (Fields.Count = 5) and (Fields[0] = 'CONVERT') then begin
          V := ConvertWater(Fields[1], Fields[2], Num(Fields[3]), Num(Fields[4]), Element);
          Output.Add(Element+#9+FiniteText(V));
        end else if (Fields.Count = 21) and (Fields[0] = 'FERTILIZER_PART') then begin
          // Fields: operation, material identity, kg, final litres, purity,
          // followed by all sixteen elemental mass percentages in engine order.
          if Fields[1] = '' then raise Exception.Create('Missing material identity');
          V := Num(Fields[2]); D := Num(Fields[3]); Share := Num(Fields[4]);
          Mixed := Fields[1];
          for K := 0 to 15 do
            Mixed := Mixed+#9+FiniteText(FertilizerContribution(V,D,Share,Num(Fields[5+K])));
          Output.Add(Mixed);
        end else if (Fields.Count >= 2) and (Fields[0] = 'INVENTORY_BUNDLES') then begin
          Output.Add(InventoryBundles(Fields));
        end else if (Fields.Count >= 4) and (Fields[0] = 'INVENTORY_CHECK') then begin
          Output.Add(InventoryCheck(Fields));
        end else if (Fields.Count >= 3) and (Fields[0] = 'INVENTORY_RANK') then begin
          Output.Add(InventoryRank(Fields));
        end else if (Fields.Count >= 3) and (Fields[0] = 'STOCK_DELIVERY') then begin
          Output.Add(StockDelivery(Fields));
        end else if (Fields.Count >= 6) and (Fields[0] = 'LEDGER_TOTAL') then begin
          // Independent mass balance, not the recipe optimizer.
          // Element, target or '-', model or '-', water count, fertilizer count,
          // then each source contribution in elemental mg/L.
          if Fields[1] = '' then raise Exception.Create('Missing ledger element');
          WaterCount := StrToInt(Fields[4]); FertilizerCount := StrToInt(Fields[5]);
          if (WaterCount < 0) or (FertilizerCount < 0) or
             (WaterCount > Fields.Count-6) or
             (FertilizerCount <> Fields.Count-6-WaterCount) then
            raise Exception.Create('Invalid ledger contribution count');
          WaterTotal := 0; FertilizerTotal := 0;
          for J := 0 to WaterCount-1 do WaterTotal := WaterTotal+Num(Fields[6+J]);
          for J := 0 to FertilizerCount-1 do
            FertilizerTotal := FertilizerTotal+Num(Fields[6+WaterCount+J]);
          ElementTotal := WaterTotal+FertilizerTotal;
          Mixed := Fields[1]+#9+FiniteText(WaterTotal)+#9+
            FiniteText(FertilizerTotal)+#9+FiniteText(ElementTotal);
          if Fields[2] = '-' then Mixed := Mixed+#9+'-'+#9+'-'
          else begin
            Goal := Num(Fields[2]);
            Difference := WaterTotal-Goal;
            if Difference < 0 then Difference := 0;
            Mixed := Mixed+#9+FiniteText(Difference)+#9+SignedFiniteText(ElementTotal-Goal);
          end;
          if Fields[3] = '-' then Mixed := Mixed+#9+'-'+#9+'-'
          else begin
            Difference := ElementTotal-Num(Fields[3]);
            Mixed := Mixed+#9+SignedFiniteText(Difference);
            if Abs(Difference) <= 0.05 then Mixed := Mixed+#9+'1'
            else Mixed := Mixed+#9+'0';
          end;
          Output.Add(Mixed);
        end else if (Fields.Count = 5) and (Fields[0] = 'EC') then begin
          V := ECValue(Fields[1], Num(Fields[2])); Adjusted := '';
          if (Fields[3] <> '') and (Fields[4] <> '') then begin
            D := 1+(Num(Fields[4])/100)*(Num(Fields[3])-25);
            if (D <= 0) or IsNan(D) or IsInfinite(D) then
              raise Exception.Create('Temperature outside the usable range of this EC correction');
            Adjusted := FiniteText(V/D);
          end;
          Output.Add(FiniteText(V)+#9+Adjusted);
        end else if (Fields.Count >= 20) and (Fields[0] = 'WATER_PARTS') then begin
          // Nutrient ledger only: volume fraction times elemental mg/L.
          // Preserve each source separately; no water chemistry or pH model.
          N := StrToInt(Fields[1]);
          if (N < 1) or (N > 32) or (Fields.Count <> 2+18*N) then
            raise Exception.Create('Invalid native water source count');
          ShareTotal := 0; Mixed := '';
          for J := 0 to N-1 do begin
            if Fields[2+18*J] = '' then raise Exception.Create('Missing water source identity');
            Share := Num(Fields[3+18*J]);
            if Share > 1 then raise Exception.Create('Invalid water fraction');
            ShareTotal := ShareTotal+Share;
            if J > 0 then Mixed := Mixed+#9;
            Mixed := Mixed+Fields[2+18*J];
            for K := 0 to 15 do
              Mixed := Mixed+#9+FiniteText(Share*Num(Fields[4+18*J+K]));
          end;
          if Abs(ShareTotal-1)>1e-8 then
            raise Exception.Create('Water fractions must sum to one');
          Output.Add(Mixed);
        end else if (Fields.Count >= 19) and (Fields[0] = 'MIX') then begin
          N := StrToInt(Fields[1]);
          if (N < 1) or (N > 32) or (Fields.Count <> 2+17*N) then
            raise Exception.Create('Invalid native water source count');
          FillChar(Totals, SizeOf(Totals), 0);
          ShareTotal := 0;
          for J := 0 to N-1 do begin
            Share := Num(Fields[2+17*J]);
            if Share > 1 then raise Exception.Create('Invalid water fraction');
            ShareTotal := ShareTotal+Share;
            for K := 0 to 15 do
              Totals[K] := Totals[K]+Share*Num(Fields[3+17*J+K]);
          end;
          if Abs(ShareTotal-1)>1e-8 then
            raise Exception.Create('Water fractions must be in 0..1 and sum to one');
          Mixed := FiniteText(Totals[0]);
          for K := 1 to 15 do Mixed := Mixed+#9+FiniteText(Totals[K]);
          Output.Add(Mixed);
        end else if (Fields.Count >= 6) and (Fields[0] = 'COST') then begin
          V := Num(Fields[1]); N := StrToInt(Fields[2]);
          if (N < 1) or (N > 232) or (Fields.Count <> 3+3*N) then
            raise Exception.Create('Invalid cost line count');
          CompleteCost := True; CostTotal := 0; Mixed := '';
          for J := 0 to N-1 do begin
            Quantity := Num(Fields[4+3*J]);
            if Fields[3+3*J] = 'water' then begin
              if Quantity > 1 then raise Exception.Create('Invalid water fraction');
              Quantity := V*Quantity/1000;
            end else if Fields[3+3*J] <> 'fertilizer' then
              raise Exception.Create('Invalid cost line kind');
            Price := Fields[5+3*J];
            if (Price = '-') and (Quantity > 0) then begin
              CompleteCost := False;
              Mixed := Mixed+'-'+#9;
            end else begin
              D := 0;
              if Price <> '-' then D := Num(Price)*Quantity;
              Mixed := Mixed+FiniteText(D)+#9;
              CostTotal := CostTotal+D;
            end;
          end;
          if CompleteCost then Mixed := Mixed+FiniteText(CostTotal)
          else Mixed := Mixed+'-';
          Output.Add(Mixed);
        end else if (Fields.Count = 11) and (Fields[0] = 'SCREEN') then begin
          V := Num(Fields[1]); D := Num(Fields[2]);
          if D <= 0 then raise Exception.Create('Positive water volume required');
          Quantity := V*1000/D;
          Liquid := Fields[7] = '1';
          HasCa := Num(Fields[8]) > 0;
          HasP := Num(Fields[9]) > 0;
          HasS := Num(Fields[10]) > 0;
          SourceKind := '-';
          if HasCa and not (HasP or HasS) then SourceKind := 'Ca'
          else if not HasCa then begin
            if HasP and HasS then SourceKind := 'PS'
            else if HasP then SourceKind := 'P'
            else if HasS then SourceKind := 'S';
          end;
          Limit := 0; Status := 'missing_temperature_specific_data';
          if Liquid then Status := 'unsupported_liquid'
          else begin
            if Fields[6] <> '-' then Limit := Num(Fields[6])
            else if (Num(Fields[3])=20) and (Num(Fields[4])=1) then
              Limit := ReferenceLimit20(Fields[5]);
            if Limit > 0 then begin
              if Quantity > Limit then Status := 'exceeds_single_salt_limit'
              else Status := 'within_single_salt_reference';
            end;
          end;
          LimitText := '-'; PercentText := '-';
          if Limit > 0 then begin
            LimitText := FiniteText(Limit);
            PercentText := FiniteText(100*Quantity/Limit);
          end;
          Output.Add(FiniteText(Quantity)+#9+LimitText+#9+PercentText+#9+Status+#9+SourceKind);
        end else if (Fields.Count >= 4) and (Fields[0] = 'SCREEN_TANK') then begin
          Output.Add(ScreenTank(Fields));
        end else if (Fields.Count >= 3) and (Fields[0] = 'SCREEN_ALL') then begin
          Output.Add(ScreenAll(Fields));
        end else raise Exception.Create('Invalid native math operation');
      end;
      Output.SaveToFile(OutputName);
    except
      on E: Exception do begin
        Output.Clear;
        Output.Add('ERROR'+#9+StringReplace(E.Message, LineEnding, ' ', [rfReplaceAll]));
        Output.SaveToFile(OutputName);
        Halt(1);
      end;
    end;
  finally Fields.Free; Output.Free; Input.Free; end;
end;
end.
