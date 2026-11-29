procedure RunCentralJob;
var Input, Output, StockInput, Assignments, SaltNames: TStringList;
    Grams: array of Double;
    Automatic: Boolean;
    I, J, K, TankCount: Integer; V, FinalL, TotalStockL, TotalSaltG, Goal, SourceWater: Double;
    Factor, Capacity, UsedL, TotalG: array[1..8] of Double;
    SaltName, TankName, UnitName, Channels: String;
begin
  try
  DefaultFormatSettings.DecimalSeparator := '.';
  Input := TStringList.Create; Output := TStringList.Create;
  StockInput := TStringList.Create; Assignments := TStringList.Create;
  SaltNames := TStringList.Create; Automatic := False;
  Assignments.NameValueSeparator := #9;
  try
    Input.LoadFromFile('central-input.txt');
    if Input.Count <> 33 then raise Exception.Create('Invalid central input');
    Form1.CheckBox3.Checked := True;
    Form1.RadioButton1.Checked := True;
    Form1.RadioButton4.Checked := True;
    Form1.RadioButton7.Checked := True;
    Form1.RadioButton8.Checked := True;
    Form1.RadioButton10.Checked := True;
    Form1.RadioButton14.Checked := True;
    Form1.ComboBox3.ItemIndex := 0;
    // The central solver must not silently drop sulfur or any other target.
    Form12.ComboBox1.ItemIndex := Form12.ComboBox1.Items.IndexOf('ALL');
    if Form12.ComboBox1.ItemIndex < 0 then raise Exception.Create('All-target solver mode unavailable');
    Form1.Edit18.Text := Input[0];
    Form1.Edit17.Text := '1';
    BuildNativeSelection(Form1.substances_db, Form1.substances_used_db, 'central-materials.txt', 'central-selected.dbf');
    Form1.substances_used_db := 'central-selected.dbf';
    for I := 1 to 16 do begin
      (Form1.FindComponent('Edit'+IntToStr(I)) as TEdit).Text := Input[I];
      (Form6.FindComponent('Edit'+IntToStr(I)) as TEdit).Text := Input[16+I];
    end;
    TankCount := 0; TotalStockL := 0;
    if FileExists('central-stock.txt') then begin
      StockInput.LoadFromFile('central-stock.txt');
      if StockInput.Count < 1 then raise Exception.Create('Missing stock input');
      TankCount := StrToInt(StockInput[0]);
      if (TankCount < 1) or (TankCount > 8) then raise Exception.Create('Invalid tank count');
      if StockInput.Count <= 2+2*TankCount then raise Exception.Create('Missing stock assignments');
      Channels := StockInput[1];
      if Length(Channels) <> TankCount then raise Exception.Create('Invalid channel list');
      for J := 1 to TankCount do begin
        if (Pos(Channels[J], 'ABCDEFGH') = 0) or (Pos(Channels[J], Channels) <> J) then
          raise Exception.Create('Invalid or duplicate active channel');
      end;
      FinalL := StrToFloat(Input[0]);
      if not (FinalL > 0) then raise Exception.Create('Invalid final volume');
      for J := 1 to TankCount do begin
        Factor[J] := StrToFloat(StockInput[2*J]);
        Capacity[J] := StrToFloat(StockInput[2*J+1]);
        if not ((Factor[J] > 1) and (Capacity[J] > 0)) then raise Exception.Create('Invalid stock factor or capacity');
        UsedL[J] := FinalL/Factor[J]; TotalG[J] := 0;
        if UsedL[J] > Capacity[J]+1e-8 then raise Exception.Create('Tank capacity exceeded');
        TotalStockL := TotalStockL+UsedL[J];
      end;
      if TotalStockL > FinalL+1e-8 then raise Exception.Create('Stock volumes exceed final volume');
      Automatic := (StockInput.Count = 3+2*TankCount) and
        (StockInput[2+2*TankCount] = 'AUTO');
      if not Automatic then
        for K := 2+2*TankCount to StockInput.Count-1 do
          Assignments.Add(StockInput[K]);
    end;
    Form1.Button2.Click;
    if Form1.StringGrid1.RowCount <> 17 then raise Exception.Create('Missing native nutrient output');
    if Automatic then begin
      SetLength(Grams, Form1.StringGrid2.RowCount-1);
      for I := 1 to Form1.StringGrid2.RowCount-1 do begin
        if (not TryStrToFloat(Form1.StringGrid2.Cells[2,I], V)) or (V < 0) or
           (Form1.StringGrid2.Cells[3,I] <> 'g') then
          raise Exception.Create('Stock requires nonnegative gram mass');
        SaltNames.Add(Form1.StringGrid2.Cells[0,I]);
        Grams[I-1] := V;
      end;
      AssignAutomaticStock(Form1.substances_db, Channels, UsedL, SaltNames, Grams, Assignments);
    end;
    TotalSaltG := 0;
    for I := 1 to Form1.StringGrid2.RowCount-1 do begin
      if not TryStrToFloat(Form1.StringGrid2.Cells[2,I], V) then raise Exception.Create('Invalid native material quantity');
      SaltName := Form1.StringGrid2.Cells[0,I];
      UnitName := Form1.StringGrid2.Cells[3,I];
      if (UnitName <> 'g') or (V < 0) then raise Exception.Create('Native material requires nonnegative gram mass');
      TotalSaltG := TotalSaltG+V;
      Output.Add('SALT'+#9+SaltName+#9+Form1.StringGrid2.Cells[2,I]+#9+UnitName+#9+FloatToStrF(V/1000,ffGeneral,17,0));
      if (TankCount > 0) and ((not Automatic) or (V > 0)) then begin
        if (UnitName <> 'g') or (V < 0) then raise Exception.Create('Stock requires nonnegative gram mass');
        TankName := Assignments.Values[SaltName];
        J := Pos(TankName,Channels);
        if (Length(TankName) <> 1) or (J < 1) or (J > TankCount) then raise Exception.Create('Invalid salt assignment');
        TotalG[J] := TotalG[J]+V;
        Output.Add('TANK_SALT'+#9+TankName+#9+SaltName+#9+FloatToStr(V)+#9+FloatToStr(V/UsedL[J]));
      end;
    end;
    for I := 1 to 16 do begin
      if not TryStrToFloat(Form1.StringGrid1.Cells[1,I], V) then raise Exception.Create('Invalid native concentration');
      Goal := StrToFloat(Input[I]); SourceWater := StrToFloat(Input[16+I])-Goal;
      if SourceWater < 0 then SourceWater := 0;
      Output.Add('NUTRIENT'+#9+IntToStr(I)+#9+Form1.StringGrid1.Cells[1,I]+#9+
        FloatToStrF(V-Goal,ffGeneral,17,0)+#9+FloatToStrF(SourceWater,ffGeneral,17,0));
    end;
    Output.Add('EC'+#9+Form1.Panel6.Caption);
    Output.Add('TOTAL_SALT_G'+#9+FloatToStrF(TotalSaltG,ffGeneral,17,0));
    if TankCount > 0 then begin
      for J := 1 to TankCount do
        Output.Add('TANK'+#9+Channels[J]+#9+FloatToStr(UsedL[J])+#9+FloatToStr(TotalG[J])+#9+FloatToStr(TotalG[J]/UsedL[J])+#9+FloatToStr(1000/Factor[J]));
      Output.Add('CARRIER'+#9+FloatToStr(FinalL-TotalStockL));
    end;
    Output.SaveToFile('central-output.tsv');
  finally SaltNames.Free; Assignments.Free; StockInput.Free; Input.Free; Output.Free; end;
  except
    on E: Exception do begin
      WriteLn('HB_API_ERROR ', StringReplace(E.Message, LineEnding, ' ', [rfReplaceAll]));
      Halt(1);
    end;
  end;
end;
