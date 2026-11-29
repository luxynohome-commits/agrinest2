unit hb_auto_stock;
{$mode objfpc}{$H+}
interface
uses Classes, SysUtils;
procedure AssignAutomaticStock(const DatabaseName, Channels: String;
  const UsedL: array of Double; SaltNames: TStrings;
  const Grams: array of Double; Assignments: TStrings);
implementation
uses Dbf, DB;
procedure AssignAutomaticStock(const DatabaseName, Channels: String;
  const UsedL: array of Double; SaltNames: TStrings;
  const Grams: array of Double; Assignments: TStrings);
var
  Table: TDbf;
  Chemistry, Order: array of Integer;
  TankGroup, TankOrder: array[0..7] of Integer;
  Load: array[0..7] of Double;
  Present: array[1..3] of Boolean;
  I, J, K, N, G, Best, T, Tmp, Count: Integer;
  Candidate, BestLoad: Double;
  Material: String;
begin
  N := SaltNames.Count;
  if (Length(Grams) <> N) or (Length(Channels) < 1) or
    (Length(Channels) > 8) or (Length(UsedL) < Length(Channels)) then
    raise Exception.Create('Invalid native automatic stock inputs');
  SetLength(Chemistry, N);
  SetLength(Order, N);
  FillChar(Present, SizeOf(Present), 0);
  FillChar(TankGroup, SizeOf(TankGroup), 0);
  FillChar(Load, SizeOf(Load), 0);
  Table := TDbf.Create(nil);
  try
    Table.FilePathFull := ExtractFilePath(ExpandFileName(DatabaseName));
    Table.TableName := ExtractFileName(DatabaseName);
    Table.Open;
    for I := 0 to N-1 do begin
      Order[I] := I;
      if Grams[I] = 0 then Continue;
      Material := SaltNames[I];
      Table.First;
      while not Table.EOF do begin
        if Trim(Table.FieldByName('NAME').AsString) = Material then Break;
        Table.Next;
      end;
      if Table.EOF then raise Exception.Create('Missing native material chemistry: '+Material);
      G := 0;
      if Table.FieldByName('CA').AsFloat > 0 then G := G or 2;
      if (Table.FieldByName('P').AsFloat > 0) or
         (Table.FieldByName('S').AsFloat > 0) then G := G or 1;
      Chemistry[I] := G;
      if G <> 0 then Present[G] := True;
    end;
  finally
    Table.Free;
  end;
  Count := 0;
  for G := 1 to 3 do if Present[G] then Inc(Count);
  if Count > Length(Channels) then
    raise Exception.Create('Automatic assignment requires separate active tanks for calcium, phosphate/sulfate, and materials containing both');
  for J := 0 to Length(Channels)-1 do TankOrder[J] := J;
  for J := 0 to Length(Channels)-2 do
    for K := J+1 to Length(Channels)-1 do begin
      I := TankOrder[J]; T := TankOrder[K];
      if (UsedL[T] > UsedL[I]) or ((UsedL[T] = UsedL[I]) and
        (Channels[T+1] < Channels[I+1])) then begin
        TankOrder[J] := T; TankOrder[K] := I;
      end;
    end;
  K := 0;
  for G := 1 to 3 do if Present[G] then begin
    TankGroup[TankOrder[K]] := G;
    Inc(K);
  end;
  for J := 0 to N-2 do
    for K := J+1 to N-1 do begin
      I := Order[J]; T := Order[K];
      if (Grams[T] > Grams[I]) or ((Grams[T] = Grams[I]) and
        (CompareStr(SaltNames[T], SaltNames[I]) < 0)) then begin
        Tmp := Order[J]; Order[J] := Order[K]; Order[K] := Tmp;
      end;
    end;
  Assignments.Clear;
  for K := 0 to N-1 do begin
    I := Order[K];
    if Grams[I] = 0 then Continue;
    G := Chemistry[I]; Best := -1; BestLoad := 0;
    for J := 0 to Length(Channels)-1 do begin
      T := TankGroup[J];
      if (G <> T) and ((((G and 2) <> 0) and ((T and 1) <> 0)) or
         (((G and 1) <> 0) and ((T and 2) <> 0))) then Continue;
      Candidate := Load[J]+Grams[I]/UsedL[J];
      if (Best = -1) or (Candidate < BestLoad) then begin
        Best := J; BestLoad := Candidate;
      end else if Candidate = BestLoad then begin
        if Channels[J+1] < Channels[Best+1] then Best := J;
      end;
    end;
    if Best = -1 then raise Exception.Create('Automatic assignment requires separate active tanks for calcium and phosphate/sulfate');
    Assignments.Add(SaltNames[I]+#9+Channels[Best+1]);
    Load[Best] := BestLoad;
    TankGroup[Best] := TankGroup[Best] or G;
  end;
end;
end.
