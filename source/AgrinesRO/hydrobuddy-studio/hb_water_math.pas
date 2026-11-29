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

procedure RunNativeMath(const InputName, OutputName: String);
var Input, Output, Fields: TStringList; I, J, K, N: Integer;
    Element, Adjusted, Mixed, Price: String; V, D, Share, ShareTotal, Quantity, CostTotal: Double;
    CompleteCost: Boolean;
    Totals: array[0..15] of Double;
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
        end else if (Fields.Count = 5) and (Fields[0] = 'EC') then begin
          V := ECValue(Fields[1], Num(Fields[2])); Adjusted := '';
          if (Fields[3] <> '') and (Fields[4] <> '') then begin
            D := 1+(Num(Fields[4])/100)*(Num(Fields[3])-25);
            if (D <= 0) or IsNan(D) or IsInfinite(D) then
              raise Exception.Create('Temperature outside the usable range of this EC correction');
            Adjusted := FiniteText(V/D);
          end;
          Output.Add(FiniteText(V)+#9+Adjusted);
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
